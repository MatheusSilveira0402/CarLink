package com.carlink.app.flutter

import com.carlink.core.connection.SessionManager
import com.carlink.core.connection.SessionState
import com.carlink.core.core.Engine
import com.carlink.core.core.PhoneKind
import com.carlink.core.detect.PhonesRepository
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * The Flutter Home's only way into CarLink: the session's state as a stream of plain maps
 * (`carlink/session/state`) and one action (`carlink/session`). It calls [SessionManager] exactly
 * as the Compose Home does, so the connection rules stay in one place. Main thread only.
 */
class SessionBridge(
    private val session: SessionManager,
    private val phones: PhonesRepository,
    private val openClassicHome: () -> Unit,
) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var methods: MethodChannel? = null
    private var events: EventChannel? = null
    private var collecting: Job? = null

    fun attach(messenger: BinaryMessenger) {
        methods = MethodChannel(messenger, METHODS).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "primaryAction" -> { primaryAction(); result.success(null) }
                    "openClassicHome" -> { openClassicHome(); result.success(null) }
                    else -> result.notImplemented()
                }
            }
        }
        events = EventChannel(messenger, EVENTS).apply {
            setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                    collecting?.cancel()
                    collecting = scope.launch { session.state.collect { sink.success(toMap(it)) } }
                }

                override fun onCancel(arguments: Any?) {
                    collecting?.cancel()
                    collecting = null
                }
            })
        }
    }

    fun start() = phones.start()

    fun stop() = phones.stop()

    fun detach() {
        methods?.setMethodCallHandler(null)
        events?.setStreamHandler(null)
        methods = null
        events = null
        scope.cancel()
    }

    /**
     * Connect, disconnect or try again. With nothing running it connects the phone the Compose Home
     * would offer first (connected now, else the first one of a known kind); with no such phone it
     * opens the Compose Home, which pairs one.
     */
    private fun primaryAction() {
        when (session.state.value) {
            is SessionState.Active -> session.disconnect()
            is SessionState.Failed, is SessionState.Blocked -> session.retry()
            SessionState.Idle -> {
                val known = phones.phones.value.filter { it.kind != PhoneKind.UNKNOWN }
                val phone = known.firstOrNull { it.connected } ?: known.firstOrNull()
                if (phone == null) openClassicHome() else session.connect(phone.address, phone.kind, phone.name)
            }
        }
    }

    private fun toMap(state: SessionState): Map<String, String?> = when (state) {
        SessionState.Idle -> mapOf("status" to "idle")
        is SessionState.Blocked -> mapOf(
            "status" to "blocked",
            "engine" to label(state.request.engine),
            "phone" to state.request.phoneName,
            "detail" to state.problems.joinToString { it.name },
        )
        is SessionState.Active -> mapOf(
            "status" to if (state.phase == SessionState.Phase.Connected) "connected" else "connecting",
            "engine" to label(state.request.engine),
            "phone" to state.request.phoneName,
        )
        is SessionState.Failed -> mapOf(
            "status" to "failed",
            "engine" to label(state.request.engine),
            "phone" to state.request.phoneName,
            "detail" to state.detail,
        )
    }

    private fun label(engine: Engine) = when (engine) {
        Engine.CARPLAY -> "CarPlay"
        Engine.ANDROID_AUTO -> "Android Auto"
    }

    private companion object {
        const val METHODS = "carlink/session"
        const val EVENTS = "carlink/session/state"
    }
}
