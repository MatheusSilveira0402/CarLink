package com.carlink.app.flutter

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import kotlin.math.roundToInt

/**
 * Fork: the Flutter Home's speed, from the head unit's own GPS, once a second while Home is on
 * screen. `carlink/speed` streams `{kmh}`, with `kmh` null without a fix, a fix older than
 * [STALE_MILLIS] or no location permission (the card shows "--"). Main thread only.
 */
class SpeedBridge(context: Context) {
    private val app = context.applicationContext
    private val locations = app.getSystemService(LocationManager::class.java)
    private val main = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null
    private var lastFixAt = 0L
    private var started = false

    private val listener = object : LocationListener {
        override fun onLocationChanged(location: Location) {
            lastFixAt = SystemClock.elapsedRealtime()
            send(if (location.hasSpeed()) (location.speed * 3.6f).roundToInt() else null)
        }

        @Deprecated("Deprecated in Java")
        override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) = Unit
        override fun onProviderEnabled(provider: String) = Unit
        override fun onProviderDisabled(provider: String) = send(null)
    }

    /** Clears the speed when fixes stop coming (a tunnel, a garage). */
    private val staleCheck = object : Runnable {
        override fun run() {
            if (SystemClock.elapsedRealtime() - lastFixAt > STALE_MILLIS) send(null)
            main.postDelayed(this, STALE_MILLIS)
        }
    }

    fun attach(messenger: BinaryMessenger) {
        EventChannel(messenger, "carlink/speed").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) { sink = events; send(null) }
            override fun onCancel(arguments: Any?) { sink = null }
        })
    }

    fun start() {
        if (started) return
        val granted = ContextCompat.checkSelfPermission(app, Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        if (!granted || locations?.allProviders?.contains(LocationManager.GPS_PROVIDER) != true) return send(null)
        started = true
        runCatching {
            locations.requestLocationUpdates(LocationManager.GPS_PROVIDER, INTERVAL_MILLIS, 0f, listener, Looper.getMainLooper())
        }.onFailure { started = false; return send(null) }
        main.postDelayed(staleCheck, STALE_MILLIS)
    }

    fun stop() {
        if (!started) return
        started = false
        main.removeCallbacks(staleCheck)
        locations?.removeUpdates(listener)
    }

    private fun send(kmh: Int?) {
        sink?.success(mapOf("kmh" to kmh))
    }

    private companion object {
        const val INTERVAL_MILLIS = 1_000L
        const val STALE_MILLIS = 3_000L
    }
}
