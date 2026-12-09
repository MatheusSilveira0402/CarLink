import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'media_bridge.dart';
import 'session_bridge.dart';
import 'theme.dart';

void main() => runApp(const CarLinkUi());

class CarLinkUi extends StatelessWidget {
  const CarLinkUi({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CarLink',
      theme: carTheme(),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final SessionBridge _bridge = SessionBridge();
  final MediaBridge _media = MediaBridge();
  StreamSubscription<SessionInfo>? _sub;
  StreamSubscription<Map<Object?, Object?>>? _mediaSub;
  StreamSubscription<int?>? _speedSub;
  SessionInfo _session = SessionInfo.idle;
  NowPlaying _nowPlaying = const NowPlaying();
  int? _speed;
  int _dockIndex = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _sub = _bridge.states().listen((s) => setState(() => _session = s));
    _mediaSub = _media.states().listen((m) => setState(() => _nowPlaying = _nowPlaying.merge(m)));
    _speedSub = _media.speed().listen((v) => setState(() => _speed = v));
  }

  @override
  void dispose() {
    _sub?.cancel();
    _mediaSub?.cancel();
    _speedSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CarColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            children: [
              const TopBar(),
              const SizedBox(height: 12),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Dock(
                      selected: _dockIndex,
                      onSelected: (i) {
                        setState(() => _dockIndex = i);
                        if (i == 1) _bridge.primaryAction();
                        if (i == 4) _bridge.openClassicHome();
                      },
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            flex: 11,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: ConnectCard(
                                    session: _session,
                                    onAction: _bridge.primaryAction,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(flex: 10, child: NowPlayingCard(nowPlaying: _nowPlaying, media: _media)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Expanded(flex: 8, child: DriveCard(speedKmh: _speed)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- Top bar ------------------------------------------------------------------------------

const _weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
const _months = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];

class TopBar extends StatefulWidget {
  const TopBar({super.key});

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Redraw once a minute, on the minute: nothing else on Home animates while idle.
    _timer = Timer(Duration(seconds: 60 - _now.second), _tick);
  }

  void _tick() {
    setState(() => _now = DateTime.now());
    _timer = Timer(Duration(seconds: 60 - _now.second), _tick);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hh = _now.hour.toString().padLeft(2, '0');
    final mm = _now.minute.toString().padLeft(2, '0');
    final date = '${_weekdays[_now.weekday - 1]}, ${_now.day.toString().padLeft(2, '0')} ${_months[_now.month - 1]}';
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Text('$hh:$mm', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w600, height: 1)),
          Container(width: 2, height: 32, margin: const EdgeInsets.symmetric(horizontal: 18), color: CarColors.divider),
          Text(date, style: const TextStyle(fontSize: 28, color: CarColors.textSecondary)),
          const Spacer(),
          const Icon(Icons.wifi, size: 30),
          const SizedBox(width: 20),
          const Icon(Icons.bluetooth, size: 30),
        ],
      ),
    );
  }
}

// ---- Dock ---------------------------------------------------------------------------------

class Dock extends StatelessWidget {
  const Dock({super.key, required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _items = [
    (Icons.home_rounded, 'Início'),
    (Icons.phonelink_rounded, 'Conectar'),
    (Icons.music_note_rounded, 'Música'),
    (Icons.call_rounded, 'Telefone'),
    (Icons.apps_rounded, 'Apps'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: cardDecoration(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var i = 0; i < _items.length; i++)
            DockButton(
              icon: _items[i].$1,
              label: _items[i].$2,
              selected: i == selected,
              onTap: () => onSelected(i),
            ),
        ],
      ),
    );
  }
}

class DockButton extends StatelessWidget {
  const DockButton({super.key, required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: selected ? CarColors.accentSoft : CarColors.button,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? CarColors.accent : CarColors.border, width: selected ? 2 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 34, color: selected ? CarColors.accent : CarColors.textPrimary),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: 13, color: selected ? CarColors.accent : CarColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- Cards --------------------------------------------------------------------------------

class ConnectCard extends StatelessWidget {
  const ConnectCard({super.key, required this.session, required this.onAction});

  final SessionInfo session;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final (title, color) = switch (session.status) {
      SessionStatus.connected => ('Conectado', CarColors.ok),
      SessionStatus.connecting => ('Conectando…', CarColors.accent),
      SessionStatus.failed => ('Não conectou', CarColors.warn),
      SessionStatus.blocked => ('Precisa de atenção', CarColors.warn),
      SessionStatus.idle => ('Pronto', CarColors.accent),
    };
    final action = switch (session.status) {
      SessionStatus.connected || SessionStatus.connecting => 'Desconectar',
      SessionStatus.failed || SessionStatus.blocked => 'Tentar de novo',
      SessionStatus.idle => 'Conectar',
    };
    final subtitle = session.phone != null
        ? '${session.engineLabel ?? ''}${session.engineLabel != null ? ' · ' : ''}${session.phone}'
        : 'CarPlay para iPhone, Android Auto para Android';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: cardDecoration(glow: session.status == SessionStatus.connected),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 14, height: 14, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 10),
              const Text('CARLINK', style: TextStyle(fontSize: 16, letterSpacing: 2, color: CarColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 22, color: CarColors.textSecondary)),
          if (session.detail != null) ...[
            const SizedBox(height: 6),
            Text(session.detail!, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 18, color: CarColors.textSecondary)),
          ],
          const Spacer(),
          SizedBox(
            height: 72,
            width: double.infinity,
            child: FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: CarColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                textStyle: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
              ),
              child: Text(action),
            ),
          ),
        ],
      ),
    );
  }
}

class NowPlayingCard extends StatefulWidget {
  const NowPlayingCard({super.key, required this.nowPlaying, required this.media});

  final NowPlaying nowPlaying;
  final MediaBridge media;

  @override
  State<NowPlayingCard> createState() => _NowPlayingCardState();
}

class _NowPlayingCardState extends State<NowPlayingCard> {
  /// Advances the progress bar between updates, once a second and only while playing.
  Timer? _ticker;
  int _extraMs = 0;

  @override
  void didUpdateWidget(NowPlayingCard old) {
    super.didUpdateWidget(old);
    final np = widget.nowPlaying;
    if (np.positionMs != old.nowPlaying.positionMs || np.playing != old.nowPlaying.playing) _extraMs = 0;
    _syncTicker();
  }

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  void _syncTicker() {
    if (widget.nowPlaying.playing && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _extraMs += 1000));
    } else if (!widget.nowPlaying.playing) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  static String _clock(int ms) {
    final s = ms ~/ 1000;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final np = widget.nowPlaying;
    final position = (np.positionMs + _extraMs).clamp(0, np.durationMs > 0 ? np.durationMs : 1 << 31);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('TOCANDO AGORA', style: TextStyle(fontSize: 16, letterSpacing: 2, color: CarColors.textSecondary)),
          const SizedBox(height: 16),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 112,
                  height: 112,
                  child: np.art != null
                      ? Image.memory(np.art!, key: ValueKey(np.artVersion), fit: BoxFit.cover, gaplessPlayback: true,
                          cacheWidth: 224, filterQuality: FilterQuality.low)
                      : const ColoredBox(
                          color: CarColors.button,
                          child: Icon(Icons.music_note_rounded, size: 52, color: CarColors.textSecondary)),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(np.hasSong ? np.title! : 'Nada tocando', maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(
                      np.hasSong ? (np.artist ?? '') : (np.access ? 'Conecte o celular para ver a música' : 'Permita o acesso para ver a música'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 20, color: CarColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          if (!np.access)
            SizedBox(
              height: 64,
              width: double.infinity,
              child: OutlinedButton(
                onPressed: widget.media.openAccess,
                style: OutlinedButton.styleFrom(
                  foregroundColor: CarColors.accent,
                  side: const BorderSide(color: CarColors.accent, width: 2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
                child: const Text('Permitir acesso à música'),
              ),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: np.durationMs > 0 ? position / np.durationMs : 0,
                minHeight: 6,
                backgroundColor: CarColors.button,
                color: CarColors.accent,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(np.durationMs > 0 ? _clock(position) : '', style: const TextStyle(fontSize: 15, color: CarColors.textSecondary)),
                const Spacer(),
                Text(np.durationMs > 0 ? _clock(np.durationMs) : '', style: const TextStyle(fontSize: 15, color: CarColors.textSecondary)),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _MediaButton(icon: Icons.skip_previous_rounded, size: 44, enabled: np.hasSong, onTap: widget.media.previous),
                _MediaButton(
                  icon: np.playing ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded,
                  size: 60,
                  enabled: np.hasSong,
                  onTap: np.playing ? widget.media.pause : widget.media.play,
                ),
                _MediaButton(icon: Icons.skip_next_rounded, size: 44, enabled: np.hasSong, onTap: widget.media.next),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MediaButton extends StatelessWidget {
  const _MediaButton({required this.icon, required this.size, required this.enabled, required this.onTap});

  final IconData icon;
  final double size;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: SizedBox(
        width: 76,
        height: 64,
        child: Icon(icon, size: size, color: enabled ? CarColors.textPrimary : CarColors.textSecondary),
      ),
    );
  }
}

class DriveCard extends StatelessWidget {
  const DriveCard({super.key, required this.speedKmh});

  /// Null without a GPS fix: shown as "--".
  final int? speedKmh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      decoration: cardDecoration(),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(speedKmh?.toString() ?? '--',
                    style: const TextStyle(fontSize: 76, fontWeight: FontWeight.w700, height: 1)),
                const Text('km/h', style: TextStyle(fontSize: 22, color: CarColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: CarColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: CarColors.border),
              ),
              alignment: Alignment.center,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.directions_car_filled_rounded, size: 56, color: CarColors.textSecondary),
                  SizedBox(height: 4),
                  Text('Civic G8 — foto em breve', style: TextStyle(fontSize: 18, color: CarColors.textSecondary)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}