import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:marquee/marquee.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'services/sonora_audio_handler.dart';
import 'services/sonora_controller.dart';
import 'theme/sonora_theme.dart';
import 'widgets/glass_widgets.dart';
import 'widgets/orbit_player_sheet.dart';
import 'widgets/track_row.dart';
import 'widgets/youtube_player_dock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  SonoraAudioHandler handler;
  try {
    handler = await AudioService.init<SonoraAudioHandler>(
      builder: () => SonoraAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.sonora.sonora_android.audio',
        androidNotificationChannelName: 'SONORA Playback',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );
  } catch (_) {
    handler = SonoraAudioHandler();
  }

  runApp(SonoraApp(audioHandler: handler));
}

class SonoraApp extends StatefulWidget {
  final SonoraAudioHandler audioHandler;
  const SonoraApp({super.key, required this.audioHandler});

  @override
  State<SonoraApp> createState() => _SonoraAppState();
}

class _SonoraAppState extends State<SonoraApp> {
  late final SonoraController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SonoraController(widget.audioHandler);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => MaterialApp(
        title: 'SONORA',
        debugShowCheckedModeBanner: false,
        theme: buildSonoraTheme(
          preset: _controller.preset,
          amoledBlack: _controller.amoledBlack,
        ),
        home: SonoraShell(controller: _controller),
      ),
    );
  }
}

class SonoraShell extends StatefulWidget {
  final SonoraController controller;
  const SonoraShell({super.key, required this.controller});

  @override
  State<SonoraShell> createState() => _SonoraShellState();
}

class _SonoraShellState extends State<SonoraShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.onToast = (msg) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xEE181824),
          duration: const Duration(seconds: 2),
        ),
      );
    };
  }

  void _openOrbit({int initialTab = 0}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OrbitPlayerSheet(controller: widget.controller, initialTab: initialTab),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final track = c.currentTrack;
    final preset = c.preset;

    final pages = [
      HomeScreen(
        controller: c,
        onNavigateTab: (idx) => setState(() => _tab = idx),
        onOpenOrbit: _openOrbit,
      ),
      SearchScreen(controller: c),
      LibraryScreen(controller: c),
      SettingsScreen(controller: c, onOpenOrbit: _openOrbit),
    ];

    return Scaffold(
      backgroundColor: c.amoledBlack ? Colors.black : const Color(0xFF06060A),
      body: AuroraAmbientBackdrop(
        accent: preset.accent,
        amoled: c.amoledBlack,
        child: SafeArea(
          child: Column(
            children: [
              // Animated screen switcher (smooth 120-160fps cross-fade + subtle scale)
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: pages.asMap().entries.map((e) {
                    final active = _tab == e.key;
                    return AnimatedOpacity(
                      opacity: active ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: e.value,
                    );
                  }).toList(),
                ),
              ),

              // Official YouTube visible dock (paused automatically when hidden)
              YouTubePlayerDock(controller: c),

              // Floating Frosted-Glass Mini Player Capsule
              if (track != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
                  child: RepaintBoundary(
                    child: GestureDetector(
                      onVerticalDragEnd: (details) {
                        if ((details.primaryVelocity ?? 0) < -180) _openOrbit(initialTab: 0);
                      },
                      onTap: () => _openOrbit(initialTab: 0),
                      child: GlassSurface(
                        radius: 20,
                        blur: 22,
                        opacity: 0.13,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Row(
                                children: [
                                  TrackCover(track: track, size: 44, radius: 11),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          height: 19,
                                          child: track.title.length > 26
                                              ? Marquee(
                                                  text: track.title,
                                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                                  blankSpace: 40,
                                                  velocity: 24,
                                                  pauseAfterRound: const Duration(seconds: 2),
                                                )
                                              : Text(
                                                  track.title,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                                ),
                                        ),
                                        Row(
                                          children: [
                                            EqualizerBars(playing: c.isPlaying, color: preset.accentHover, height: 10),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                '${track.artist} · ${track.sourceLabel}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 11.1, color: SonoraColors.textSand),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  BouncyPressable(
                                    scale: 0.85,
                                    onTap: c.togglePlay,
                                    child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: Icon(
                                        c.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                        color: SonoraColors.textIvory,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                  BouncyPressable(
                                    scale: 0.85,
                                    onTap: c.nextTrack,
                                    child: const Padding(
                                      padding: EdgeInsets.all(6),
                                      child: Icon(Icons.skip_next_rounded, color: SonoraColors.textIvory, size: 25),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder<int>(
                              valueListenable: c.positionMsNotifier,
                              builder: (_, posMs, __) => LinearProgressIndicator(
                                value: (posMs / c.durationMs).clamp(0.0, 1.0),
                                minHeight: 2.4,
                                backgroundColor: Colors.white.withValues(alpha: 0.12),
                                color: preset.accentHover,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // Floating Frosted-Glass 4-Tab Pill Navigation Bar (DNA & Mood removed!)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: RepaintBoundary(
                  child: GlassSurface(
                    radius: 26,
                    blur: 22,
                    opacity: 0.12,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _NavPillItem(icon: Icons.home_rounded, label: 'Home', active: _tab == 0, accent: preset.accentHover, onTap: () => setState(() => _tab = 0)),
                        _NavPillItem(icon: Icons.search_rounded, label: 'Search', active: _tab == 1, accent: preset.accentHover, onTap: () => setState(() => _tab = 1)),
                        _NavPillItem(icon: Icons.library_music_rounded, label: 'Library', active: _tab == 2, accent: preset.accentHover, onTap: () => setState(() => _tab = 2)),
                        _NavPillItem(icon: Icons.tune_rounded, label: 'Settings', active: _tab == 3, accent: preset.accentHover, onTap: () => setState(() => _tab = 3)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BouncyPressable(
      scale: 0.90,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: active ? 16 : 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: active ? Border.all(color: Colors.white.withValues(alpha: 0.24), width: 0.8) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 21, color: active ? accent : SonoraColors.textSand),
            if (active) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: SonoraColors.textIvory),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
