import 'package:flutter/services.dart';

/// What the Kotlin side reports about CarLink's one session (SessionManager.state).
enum SessionStatus { idle, connecting, connected, failed, blocked }

class SessionInfo {
  const SessionInfo({required this.status, this.engineLabel, this.phone, this.detail});

  final SessionStatus status;

  /// "CarPlay" or "Android Auto", when a session names its engine.
  final String? engineLabel;
  final String? phone;
  final String? detail;

  static const idle = SessionInfo(status: SessionStatus.idle);

  factory SessionInfo.fromMap(Map<Object?, Object?> map) => SessionInfo(
        status: SessionStatus.values.firstWhere((s) => s.name == map['status'], orElse: () => SessionStatus.idle),
        engineLabel: map['engine'] as String?,
        phone: map['phone'] as String?,
        detail: map['detail'] as String?,
      );
}

/// The channels to `com.carlink.app.flutter.SessionBridge` (Kotlin). The Flutter UI never
/// talks to the engines: it asks the session layer, like the Compose Home does.
class SessionBridge {
  static const _methods = MethodChannel('carlink/session');
  static const _events = EventChannel('carlink/session/state');

  Stream<SessionInfo> states() =>
      _events.receiveBroadcastStream().map((e) => SessionInfo.fromMap(e as Map<Object?, Object?>));

  /// Connect, disconnect or try again, whichever fits the current state.
  Future<void> primaryAction() => _methods.invokeMethod('primaryAction');

  /// The Compose Home with every setting, until those screens move to Flutter.
  Future<void> openClassicHome() => _methods.invokeMethod('openClassicHome');
}
