import 'package:flutter/services.dart';

/// The song playing, from `com.carlink.app.flutter.NowPlayingBridge` (Kotlin).
class NowPlaying {
  const NowPlaying({
    this.access = true,
    this.title,
    this.artist,
    this.playing = false,
    this.positionMs = 0,
    this.durationMs = 0,
    this.art,
    this.artVersion = 0,
  });

  /// False until the driver allows notification access, which Android needs to share the session.
  final bool access;
  final String? title;
  final String? artist;
  final bool playing;
  final int positionMs;
  final int durationMs;
  final Uint8List? art;
  final int artVersion;

  bool get hasSong => title != null && title!.isNotEmpty;

  /// [map] carries `art` only when the picture changed; otherwise the previous one stays.
  NowPlaying merge(Map<Object?, Object?> map) {
    final version = (map['artVersion'] as int?) ?? artVersion;
    return NowPlaying(
      access: map['access'] as bool? ?? true,
      title: map['title'] as String?,
      artist: map['artist'] as String?,
      playing: map['playing'] as bool? ?? false,
      positionMs: (map['positionMs'] as num?)?.toInt() ?? 0,
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      art: map.containsKey('art') ? map['art'] as Uint8List? : art,
      artVersion: version,
    );
  }
}

class MediaBridge {
  static const _methods = MethodChannel('carlink/media');
  static const _events = EventChannel('carlink/media/state');
  static const _speed = EventChannel('carlink/speed');

  Stream<Map<Object?, Object?>> states() =>
      _events.receiveBroadcastStream().map((e) => e as Map<Object?, Object?>);

  /// Speed in km/h, or null without a GPS fix.
  Stream<int?> speed() =>
      _speed.receiveBroadcastStream().map((e) => (e as Map<Object?, Object?>)['kmh'] as int?);

  Future<void> play() => _methods.invokeMethod('play');
  Future<void> pause() => _methods.invokeMethod('pause');
  Future<void> next() => _methods.invokeMethod('next');
  Future<void> previous() => _methods.invokeMethod('previous');
  Future<void> openAccess() => _methods.invokeMethod('openAccess');
}
