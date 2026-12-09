package com.carlink.app.flutter

import android.service.notification.NotificationListenerService

/**
 * Fork: does nothing itself. Android lists other apps' media sessions
 * (MediaSessionManager.getActiveSessions) only to an enabled notification listener, and the
 * Flutter Home's now-playing card reads them: CarPlay's and Android Auto's sessions, and the
 * Bluetooth music of a phone that only plays audio.
 */
class MediaListenerService : NotificationListenerService()
