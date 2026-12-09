package com.carlink.app.flutter

import android.content.Context
import android.content.Intent
import com.carlink.app.ui.HomeActivity
import com.carlink.core.connection.Connection
import com.carlink.core.detect.PhonesRepository
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

/**
 * The new Home drawn by the Flutter module `carlink_ui` (fork only, work in progress). It talks to
 * the session layer through [SessionBridge]; CarPlay and Android Auto keep their native screens.
 * The Compose Home ([HomeActivity]) stays the launcher entry until this one replaces it.
 */
class FlutterHomeActivity : FlutterActivity() {
    private var bridge: SessionBridge? = null
    private var media: NowPlayingBridge? = null
    private var speed: SpeedBridge? = null

    /** One engine for the whole main process, kept warm so reopening Home costs no Dart start-up. */
    override fun provideFlutterEngine(context: Context): FlutterEngine =
        FlutterEngineCache.getInstance().get(ENGINE_ID) ?: FlutterEngine(context.applicationContext).also { engine ->
            engine.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
            FlutterEngineCache.getInstance().put(ENGINE_ID, engine)
        }

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        bridge?.detach()
        bridge = SessionBridge(
            session = Connection.get(this),
            phones = PhonesRepository(this),
            openClassicHome = {
                startActivity(Intent(this, HomeActivity::class.java).putExtra(HomeActivity.EXTRA_FROM_FLUTTER, true))
            },
        ).also { it.attach(flutterEngine.dartExecutor.binaryMessenger) }
        media?.stop()
        speed?.stop()
        media = NowPlayingBridge(this).also { it.attach(flutterEngine.dartExecutor.binaryMessenger) }
        speed = SpeedBridge(this).also { it.attach(flutterEngine.dartExecutor.binaryMessenger) }
    }

    override fun onStart() {
        super.onStart()
        bridge?.start()
        media?.start()
        speed?.start()
    }

    override fun onStop() {
        bridge?.stop()
        media?.stop()
        speed?.stop()
        super.onStop()
    }

    override fun onDestroy() {
        bridge?.detach()
        bridge = null
        super.onDestroy()
    }

    private companion object {
        const val ENGINE_ID = "carlink_home"
    }
}
