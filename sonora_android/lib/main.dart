import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/discover_atlas_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'screens/sound_dna_screen.dart';
import 'services/sonora_controller.dart';
import 'theme/sonora_theme.dart';
import 'widgets/orbit_player_sheet.dart';
import 'widgets/track_row.dart';
import 'widgets/youtube_player_dock.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: SonoraColors.bgAbyss,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const SonoraApp());
}

class SonoraApp extends StatelessWidget {
  const SonoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SONORA',
      debugShowCheckedModeBanner: false,
      theme: buildSonoraTheme(),
      home: const SonoraShell(),
    );
  }
}

class SonoraShell extends StatefulWidget {
  const SonoraShell({super.key});

  @override
  State<SonoraShell> createState() => _SonoraShellState();
}

class _SonoraShellState extends State<SonoraShell> {
  final SonoraController _controller = SonoraController();
  int _tab = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openOrbit({int initialTab = 0}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OrbitPlayerSheet(controller: _controller, initialTab: initialTab),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final track = _controller.currentTrack;
        final progress = (_controller.positionMs / _controller.durationMs).clamp(0.0, 1.0);

        return Scaffold(
          backgroundColor: SonoraColors.bgVoid,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: IndexedStack(
                    index: _tab,
                    children: [
                      HomeScreen(
                        controller: _controller,
                        onNavigateTab: (idx) => setState(() => _tab = idx),
                        onOpenOrbit: _openOrbit,
                      ),
                      DiscoverAtlasScreen(controller: _controller),
                      SearchScreen(controller: _controller),
                      LibraryScreen(controller: _controller),
                      SoundDnaScreen(controller: _controller),
                    ],
                  ),
                ),

                // Official YouTube visible dock (never hidden while playing)
                YouTubePlayerDock(controller: _controller),

                // Persistent floating Mini Player Capsule
                if (track != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Material(
                      color: SonoraColors.bgSurface,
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
                                    TrackCover(track: track, size: 42, radius: 9),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            track.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                          ),
                                          Row(
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: track.isYouTube ? SonoraColors.crimsonHover : SonoraColors.teal,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Expanded(
                                                child: Text(
                                                  track.artist,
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
                                        _controller.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                        color: SonoraColors.textIvory,
                                        size: 26,
                                      ),
                                      onPressed: _controller.togglePlay,
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.skip_next_rounded, color: SonoraColors.textSand, size: 24),
                                      onPressed: _controller.nextTrack,
                                    ),
                                  ],
                                ),
                              ),
                              LinearProgressIndicator(
                                value: progress,
                                minHeight: 2.2,
                                backgroundColor: const Color(0x22F4F0E8),
                                color: track.isYouTube ? SonoraColors.crimsonHover : SonoraColors.teal,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: SonoraColors.bgAbyss,
              border: Border(top: BorderSide(color: SonoraColors.borderHairline)),
            ),
            child: NavigationBar(
              backgroundColor: SonoraColors.bgAbyss,
              surfaceTintColor: Colors.transparent,
              indicatorColor: SonoraColors.crimsonSoft,
              height: 66,
              selectedIndex: _tab,
              onDestinationSelected: (idx) => setState(() => _tab = idx),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
                NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore_rounded), label: 'Atlas'),
                NavigationDestination(icon: Icon(Icons.search_rounded), selectedIcon: Icon(Icons.search_rounded), label: 'Search'),
                NavigationDestination(icon: Icon(Icons.library_music_outlined), selectedIcon: Icon(Icons.library_music_rounded), label: 'Universe'),
                NavigationDestination(icon: Icon(Icons.radar_rounded), selectedIcon: Icon(Icons.radar_rounded), label: 'DNA'),
              ],
            ),
          ),
        );
      },
    );
  }
}
