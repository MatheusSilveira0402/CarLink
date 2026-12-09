package com.carlink.app.flutter

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationManagerCompat
import com.carlink.core.engine.AndroidAutoSettings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/**
 * Fork: the Flutter Home's now-playing card. It reads the active media sessions, preferring
 * CarLink's own (CarPlay's from DiPlay, Android Auto's from DiAuto in `:aa`) over other apps'.
 * Reading other apps' sessions needs notification access ([MediaListenerService]); without it the
 * card shows a button that opens that setting. Main thread only.
 *
 * `carlink/media/state` streams `{access, title, artist, playing, positionMs, durationMs, artVersion, art?}`
 * (`art`, PNG bytes, only when it changed); `carlink/media` takes play, pause, next, previous, openAccess.
 */
class NowPlayingBridge(private val context: Context) {
    private val app = context.applicationContext
    private val listener = ComponentName(app, MediaListenerService::class.java)
    private val sessions = app.getSystemService(MediaSessionManager::class.java)
    private var sink: EventChannel.EventSink? = null
    private var controller: MediaController? = null
    private var artVersion = 0
    private var lastArt: Bitmap? = null
    private var started = false

    private val callback = object : MediaController.Callback() {
        override fun onMetadataChanged(metadata: MediaMetadata?) = emit()
        override fun onPlaybackStateChanged(state: PlaybackState?) = emit()
        override fun onSessionDestroyed() = pick()
    }
    private val sessionsChanged = MediaSessionManager.OnActiveSessionsChangedListener { pick() }

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, "carlink/media").setMethodCallHandler { call, result ->
            val controls = controller?.transportControls
            when (call.method) {
                "play" -> controls?.play()
                "pause" -> controls?.pause()
                "next" -> controls?.skipToNext()
                "previous" -> controls?.skipToPrevious()
                "openAccess" -> app.startActivity(
                    Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
        EventChannel(messenger, "carlink/media/state").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                sink = events
                lastArt = null // the new listener has no picture yet
                emit()
            }

            override fun onCancel(arguments: Any?) { sink = null }
        })
    }

    private fun hasAccess() = NotificationManagerCompat.getEnabledListenerPackages(app).contains(app.packageName)

    fun start() {
        if (started) return
        started = true
        enableAndroidAutoMetadata()
        if (hasAccess()) {
            runCatching { sessions.addOnActiveSessionsChangedListener(sessionsChanged, listener) }
                .onFailure { Log.w(TAG, "no session access: ${it.message}") }
        }
        pick()
    }

    fun stop() {
        if (!started) return
        started = false
        runCatching { sessions.removeOnActiveSessionsChangedListener(sessionsChanged) }
        controller?.unregisterCallback(callback)
        controller = null
    }

    /** CarLink's own session first, then one that is playing, then any. */
    private fun pick() {
        val all = if (hasAccess()) runCatching { sessions.getActiveSessions(listener) }.getOrDefault(emptyList()) else emptyList()
        val next = all.firstOrNull { it.packageName == app.packageName }
            ?: all.firstOrNull { it.playbackState?.state == PlaybackState.STATE_PLAYING }
            ?: all.firstOrNull()
        if (next?.sessionToken != controller?.sessionToken) {
            controller?.unregisterCallback(callback)
            controller = next
            next?.registerCallback(callback)
        }
        emit()
    }

    private fun emit() {
        val sink = sink ?: return
        val c = controller
        val meta = c?.metadata
        val state = c?.playbackState
        val map = HashMap<String, Any?>()
        map["access"] = hasAccess()
        map["title"] = meta?.getString(MediaMetadata.METADATA_KEY_TITLE)
        map["artist"] = meta?.getString(MediaMetadata.METADATA_KEY_ARTIST) ?: meta?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
        map["playing"] = state?.state == PlaybackState.STATE_PLAYING
        map["positionMs"] = state?.position ?: 0L
        map["durationMs"] = meta?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L
        val art = meta?.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART) ?: meta?.getBitmap(MediaMetadata.METADATA_KEY_ART)
        if (art !== lastArt) {
            lastArt = art
            artVersion++
            map["art"] = art?.let(::png)
        }
        map["artVersion"] = artVersion
        sink.success(map)
    }

    /** Small enough to cross the channel quickly; the card shows it at about 112 dp. */
    private fun png(bitmap: Bitmap): ByteArray {
        val side = 256
        val scaled = if (bitmap.width > side || bitmap.height > side) Bitmap.createScaledBitmap(bitmap, side, side, true) else bitmap
        return ByteArrayOutputStream().use { out -> scaled.compress(Bitmap.CompressFormat.PNG, 100, out); out.toByteArray() }
    }

    /**
     * DiAuto mirrors Android Auto's now-playing into its media session only with this switch on
     * (off upstream). Set once per install so the card has something to read; the driver can
     * still turn it off later in Android Auto's advanced settings.
     */
    private fun enableAndroidAutoMetadata() {
        val prefs = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.getBoolean(KEY_AA_METADATA_SET, false)) return
        Thread({
            AndroidAutoSettings.write(app, Bundle().apply { putBoolean(AA_SYNC_METADATA, true) })
            prefs.edit().putBoolean(KEY_AA_METADATA_SET, true).apply()
        }, "carlink-aa-metadata").start()
    }

    private companion object {
        const val TAG = "CarLink-NowPlaying"
        const val PREFS = "flutter_home"
        const val KEY_AA_METADATA_SET = "aa_metadata_set"
        /** DiAuto's `Settings.KEY_SYNC_MEDIA_SESSION_AA_METADATA`. */
        const val AA_SYNC_METADATA = "sync-media-session-aa-metadata"
    }
}
