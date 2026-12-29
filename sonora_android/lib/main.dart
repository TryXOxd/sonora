import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:marquee/marquee.dart';
import 'screens/discover_atlas_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'screens/sound_dna_screen.dart';
import 'services/sonora_audio_handler.dart';
import 'services/sonora_controller.dart';
import 'theme/sonora_theme.dart';
import 'widgets/orbit_player_sheet.dart';
import 'widgets/track_row.dart';
import 'widgets/youtube_player_dock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: SonoraColors.bgAbyss,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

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
          backgroundColor: widget.controller.preset.bgSurface,
          duration: const Duration(seconds: 3),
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
    final bg = c.amoledBlack ? Colors.black : preset.bgVoid;
    final navBg = c.amoledBlack ? const Color(0xFF060608) : preset.bgAbyss;
    final progress = (c.positionMs / c.durationMs).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  HomeScreen(
                    controller: c,
                    onNavigateTab: (idx) => setState(() => _tab = idx),
                    onOpenOrbit: _openOrbit,
                  ),
                  SearchScreen(controller: c),
                  DiscoverAtlasScreen(controller: c),
                  LibraryScreen(controller: c),
                  SoundDnaScreen(controller: c, onOpenOrbit: _openOrbit),
                ],
              ),
            ),

            // Official YouTube visible dock (only shown when YouTube track active)
            YouTubePlayerDock(controller: c),

            // Swipe-Up Mini Player Capsule (BlackHole ergonomic signature!)
            if (track != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: GestureDetector(
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) < -180) {
                      _openOrbit(initialTab: 0);
                    }
                  },
                  child: Material(
                    color: preset.bgSurface,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _openOrbit(initialTab: 0),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: SonoraColors.borderStrong),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Row(
                                children: [
                                  TrackCover(track: track, size: 44, radius: 9),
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
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                color: track.isYouTube
                                                    ? SonoraColors.crimsonHover
                                                    : track.isAudius
                                                        ? SonoraColors.intelIris
                                                        : track.isLocal
                                                            ? SonoraColors.amber
                                                            : SonoraColors.teal,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Expanded(
                                              child: Text(
                                                '${track.artist} · ${track.sourceLabel}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 11.2, color: SonoraColors.textMuted),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      c.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                      color: SonoraColors.textIvory,
                                      size: 27,
                                    ),
                                    onPressed: c.togglePlay,
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.skip_next_rounded, color: SonoraColors.textSand, size: 24),
                                    onPressed: c.nextTrack,
                                  ),
                                ],
                              ),
                            ),
                            LinearProgressIndicator(
                              value: progress,
                              minHeight: 2.4,
                              backgroundColor: const Color(0x22F4F0E8),
                              color: preset.accentHover,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: navBg,
          border: const Border(top: BorderSide(color: SonoraColors.borderHairline)),
        ),
        child: NavigationBar(
          backgroundColor: navBg,
          surfaceTintColor: Colors.transparent,
          indicatorColor: preset.soft,
          height: 66,
          selectedIndex: _tab,
          onDestinationSelected: (idx) => setState(() => _tab = idx),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.search_rounded), selectedIcon: Icon(Icons.search_rounded), label: 'Search'),
            NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore_rounded), label: 'Atlas'),
            NavigationDestination(icon: Icon(Icons.library_music_outlined), selectedIcon: Icon(Icons.library_music_rounded), label: 'My Music'),
            NavigationDestination(icon: Icon(Icons.tune_rounded), selectedIcon: Icon(Icons.tune_rounded), label: 'DNA'),
          ],
        ),
      ),
    );
  }
}
