import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/track_row.dart';
import '../widgets/youtube_importer_card.dart';

class HomeScreen extends StatelessWidget {
  final SonoraController controller;
  final void Function(int tabIndex) onNavigateTab;
  final void Function({int initialTab}) onOpenOrbit;

  const HomeScreen({
    super.key,
    required this.controller,
    required this.onNavigateTab,
    required this.onOpenOrbit,
  });

  Widget _carousel(List<SonoraTrack> items, SonoraController c) {
    if (items.isEmpty) {
      return const SizedBox(
        height: 70,
        child: Center(child: Text('Pull down to load live songs', style: TextStyle(color: SonoraColors.textMuted, fontSize: 12))),
      );
    }
    return SizedBox(
      height: 204,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final t = items[i];
          final isCurrent = c.currentTrack?.id == t.id;
          final isDl = c.downloads.isDownloaded(t.id);
          return BouncyPressable(
            scale: 0.95,
            onTap: () => c.playTrack(t),
            child: SizedBox(
              width: 142,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isCurrent ? c.preset.accentHover : Colors.white.withValues(alpha: 0.14),
                            width: isCurrent ? 1.5 : 0.9,
                          ),
                        ),
                        child: TrackCover(track: t, size: 140, radius: 15),
                      ),
                      if (t.isDownloadable || isDl)
                        Positioned(
                          left: 7,
                          top: 7,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: const Color(0x662E8A8B)),
                            ),
                            child: Text(
                              isDl ? 'SAVED' : 'DL',
                              style: monoFont(size: 8.4, color: const Color(0xFF9BE0E1)),
                            ),
                          ),
                        ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: isCurrent ? c.preset.accent : Colors.black.withValues(alpha: 0.68),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
                          ),
                          child: Center(
                            child: isCurrent && c.isPlaying
                                ? const EqualizerBars(playing: true, color: SonoraColors.textIvory, height: 12)
                                : const Icon(Icons.play_arrow_rounded, size: 20, color: SonoraColors.textIvory),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isCurrent ? c.preset.accentHover : SonoraColors.textIvory,
                    ),
                  ),
                  Text(
                    t.reason ?? t.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.2, color: SonoraColors.textMuted),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final greet = greetingContext();
    final preset = c.preset;
    final forYou = c.forYouTracks;
    final hindi = c.hindiTrending;
    final english = c.englishTrending;
    final punjabi = c.punjabiTrending;
    final chill = c.chillTrending;
    final freeDls = c.freeDownloadTracks;
    final quickPool = (hindi.isNotEmpty ? [...hindi.take(3), ...english.take(3)] : kStudioTracks.take(6)).toList();

    return RefreshIndicator(
      color: preset.accentHover,
      backgroundColor: const Color(0xFF161622),
      onRefresh: c.loadAllHomeFeeds,
      child: ListView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          // Top Header
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [preset.accent, const Color(0xFF14101A)]),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                ),
                child: const Icon(Icons.graphic_eq_rounded, size: 18, color: SonoraColors.textIvory),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SONORA', style: monoFont(size: 14, color: SonoraColors.textIvory, letterSpacing: 3.2)),
                  Text(
                    c.refreshRateHz >= 90 ? '${c.refreshRateHz.round()}HZ ULTRA SMOOTH' : 'FROSTED MUSIC',
                    style: monoFont(size: 8.2, color: const Color(0xFF9BE0E1), letterSpacing: 1.0),
                  ),
                ],
              ),
              const Spacer(),
              BouncyPressable(
                onTap: () => onOpenOrbit(initialTab: 2),
                child: FrostedCard(
                  radius: 99,
                  padding: const EdgeInsets.all(8),
                  child: const Icon(Icons.equalizer_rounded, size: 20, color: SonoraColors.textIvory),
                ),
              ),
              const SizedBox(width: 8),
              BouncyPressable(
                onTap: () => onNavigateTab(3),
                child: FrostedCard(
                  radius: 99,
                  padding: const EdgeInsets.all(8),
                  child: const Icon(Icons.tune_rounded, size: 20, color: SonoraColors.textIvory),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Frosted Glass Hero Banner
          GlassSurface(
            radius: 24,
            blur: 20,
            opacity: 0.11,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: preset.accentHover, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 7),
                    Text(greet['window']!, style: monoFont(size: 9.2, color: SonoraColors.amber, letterSpacing: 1.2)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(greet['greeting']!, style: displayFont(size: 38)),
                const SizedBox(height: 4),
                const Text(
                  'Play any Hindi or English track — SONORA automatically builds a matching same-vibe Up Next playlist.',
                  style: TextStyle(color: SonoraColors.textSand, fontSize: 12.8, height: 1.38),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    BouncyPressable(
                      onTap: () {
                        final target = forYou.isNotEmpty ? forYou.first : kStudioTracks.first;
                        c.playTrack(target);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: SonoraColors.textIvory,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded, size: 20, color: Colors.black),
                            SizedBox(width: 4),
                            Text('Play My Vibe', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    BouncyPressable(
                      onTap: () => onNavigateTab(1),
                      child: FrostedCard(
                        radius: 99,
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.search_rounded, size: 17, color: SonoraColors.textIvory),
                            SizedBox(width: 5),
                            Text('Search', style: TextStyle(color: SonoraColors.textIvory, fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (c.feedsLoading && hindi.isEmpty && english.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            ),

          if (c.feedsError != null && hindi.isEmpty && english.isEmpty) ...[
            FrostedCard(
              radius: 14,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(child: Text(c.feedsError!, style: const TextStyle(color: SonoraColors.textSand, fontSize: 12))),
                  TextButton(onPressed: c.loadAllHomeFeeds, child: const Text('Retry')),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Quick Picks 2-Column Grid
          const SectionHeader(title: 'Quick Picks', tag: 'ONE-TAP VIBE'),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 3.1,
            ),
            itemCount: quickPool.length,
            itemBuilder: (_, i) {
              final t = quickPool[i];
              final active = c.currentTrack?.id == t.id;
              return BouncyPressable(
                scale: 0.96,
                onTap: () => c.playTrack(t),
                child: FrostedCard(
                  radius: 13,
                  padding: const EdgeInsets.all(6),
                  color: active ? preset.accent : Colors.white,
                  borderColor: active ? preset.accentHover.withValues(alpha: 0.65) : null,
                  child: Row(
                    children: [
                      TrackCover(track: t, size: 42, radius: 9),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.4, fontWeight: FontWeight.w600, height: 1.15),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 22),

          // Personalized Silent Taste Engine Recommendations
          const SectionHeader(title: 'Made for Your Vibe', tag: 'AUTO LEARNED'),
          const SizedBox(height: 8),
          _carousel(forYou, c),
          const SizedBox(height: 22),

          // Bollywood & Hindi Trending
          if (hindi.isNotEmpty) ...[
            const SectionHeader(title: 'Trending Bollywood & Hindi', tag: 'HINDI LIVE'),
            const SizedBox(height: 8),
            _carousel(hindi, c),
            const SizedBox(height: 22),
          ],

          // English & Global Trending
          if (english.isNotEmpty) ...[
            const SectionHeader(title: 'Trending English & Global', tag: 'WORLDWIDE'),
            const SizedBox(height: 8),
            _carousel(english, c),
            const SizedBox(height: 22),
          ],

          // Punjabi & Desi
          if (punjabi.isNotEmpty) ...[
            const SectionHeader(title: 'Punjabi & Desi Hits', tag: 'FRESH'),
            const SizedBox(height: 8),
            _carousel(punjabi, c),
            const SizedBox(height: 22),
          ],

          // Chill & Lo-Fi
          if (chill.isNotEmpty) ...[
            const SectionHeader(title: 'Chill & Late Night', tag: 'LO-FI'),
            const SizedBox(height: 8),
            _carousel(chill, c),
            const SizedBox(height: 22),
          ],

          // Verified Free Offline Downloads
          if (freeDls.isNotEmpty) ...[
            const SectionHeader(title: 'Free Offline Downloads', tag: 'ARTIST ALLOWED', tagColor: Color(0xFF9BE0E1)),
            const SizedBox(height: 8),
            _carousel(freeDls, c),
            const SizedBox(height: 22),
          ],

          // YouTube Share-to-SONORA Importer
          YouTubeImporterCard(controller: c),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Tip: YouTube ya YouTube Music app se Share → SONORA tap karo aur seedha yahan chalao.',
              style: TextStyle(fontSize: 11.3, color: SonoraColors.textMuted),
            ),
          ),
          const SizedBox(height: 22),

          const SectionHeader(title: 'Offline Studio Masters', tag: 'BUILT-IN'),
          const SizedBox(height: 8),
          ...kStudioTracks.map((t) => TrackRowWidget(track: t, controller: c)),
        ],
      ),
    );
  }
}
