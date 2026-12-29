import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/official_catalog_service.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/track_row.dart';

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
    if (items.isEmpty) return const SizedBox.shrink();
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
          return BouncyPressable(
            scale: 0.95,
            onTap: () => c.playTrack(t),
            child: SizedBox(
              width: 146,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isCurrent ? c.preset.accentHover : Colors.white.withValues(alpha: 0.14),
                            width: isCurrent ? 1.6 : 0.8,
                          ),
                        ),
                        child: TrackCover(track: t, size: 146, radius: 13),
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: isCurrent ? c.preset.accent : Colors.black.withValues(alpha: 0.72),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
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
                      fontSize: 13.0,
                      fontWeight: FontWeight.w600,
                      color: isCurrent ? c.preset.accentHover : SonoraColors.textIvory,
                    ),
                  ),
                  Text(
                    t.artist,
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
    final selectedCat = c.selectedCategoryId;
    final quickPool = (c.indiaTop.isNotEmpty ? c.indiaTop.take(6) : kStudioTracks.take(6)).toList();

    return RefreshIndicator(
      color: preset.accentHover,
      backgroundColor: const Color(0xFF161622),
      onRefresh: c.loadAllHomeFeeds,
      child: ListView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          // Spotify / YT Music clean top header with flagship sculpted glass SONORA logo
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.asset('assets/images/sonora_logo.jpg', width: 38, height: 38, fit: BoxFit.cover),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(greet['greeting']!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: SonoraColors.textIvory, height: 1.1)),
                  Text(
                    c.youtubeFullSearchEnabled
                        ? 'ORIGINAL FULL SONGS · ${c.refreshRateHz.round()}HZ'
                        : 'ORIGINAL CHARTS · ${c.refreshRateHz.round()}HZ',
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
                  child: const Icon(Icons.settings_outlined, size: 20, color: SonoraColors.textIvory),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Classic Spotify / YT Music Regional Filter Chip Row
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: kMusicCategories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 7),
              itemBuilder: (_, i) {
                final cat = kMusicCategories[i];
                final active = selectedCat == cat.id;
                return BouncyPressable(
                  scale: 0.94,
                  onTap: () => c.selectCategory(cat.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? SonoraColors.textIvory : Colors.white.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: active ? Colors.transparent : Colors.white.withValues(alpha: 0.14),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      cat.label,
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? Colors.black : SonoraColors.textIvory,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Filtered category view when user picks Bollywood / Hollywood / Tamil / etc.
          if (selectedCat != 'all') ...[
            if (c.categoryLoading)
              const Padding(padding: EdgeInsets.symmetric(vertical: 42), child: Center(child: CircularProgressIndicator()))
            else ...[
              SectionHeader(
                title: '${kMusicCategories.firstWhere((e) => e.id == selectedCat).label} Original Hits',
                tag: '${c.activeCategoryTracks.length} SONGS',
              ),
              const SizedBox(height: 10),
              ...c.activeCategoryTracks.map((t) => TrackRowWidget(track: t, controller: c)),
            ],
          ] else ...[
            if (c.feedsLoading && c.indiaTop.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 38), child: Center(child: CircularProgressIndicator())),

            if (c.feedsError != null && c.indiaTop.isEmpty) ...[
              FrostedCard(
                radius: 14,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(child: Text(c.feedsError!, style: const TextStyle(color: SonoraColors.textSand, fontSize: 12.2))),
                    TextButton(onPressed: c.loadAllHomeFeeds, child: const Text('Retry')),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Spotify-style 2-Column Quick Access Grid
            if (quickPool.isNotEmpty) ...[
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 3.15,
                ),
                itemCount: quickPool.length,
                itemBuilder: (_, i) {
                  final t = quickPool[i];
                  final active = c.currentTrack?.id == t.id;
                  return BouncyPressable(
                    scale: 0.96,
                    onTap: () => c.playTrack(t),
                    child: FrostedCard(
                      radius: 10,
                      padding: const EdgeInsets.only(right: 8),
                      color: active ? preset.accent : Colors.white,
                      borderColor: active ? preset.accentHover : Colors.white.withValues(alpha: 0.09),
                      child: Row(
                        children: [
                          TrackCover(track: t, size: 52, radius: 9),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              t.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w600, height: 1.15),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
            ],

            if (c.indiaTop.isNotEmpty) ...[
              const SectionHeader(title: 'Top India Original Charts', tag: 'LIVE #1–20'),
              const SizedBox(height: 10),
              _carousel(c.indiaTop, c),
              const SizedBox(height: 22),
            ],

            if (c.bollywoodHits.isNotEmpty) ...[
              const SectionHeader(title: 'Bollywood Originals', tag: 'HINDI HITS'),
              const SizedBox(height: 10),
              _carousel(c.bollywoodHits, c),
              const SizedBox(height: 22),
            ],

            if (c.hollywoodHits.isNotEmpty) ...[
              const SectionHeader(title: 'Hollywood & US Hits', tag: 'TOP CHARTS'),
              const SizedBox(height: 10),
              _carousel(c.hollywoodHits, c),
              const SizedBox(height: 22),
            ],

            if (c.internationalHits.isNotEmpty) ...[
              const SectionHeader(title: 'International Hits', tag: 'UK & GLOBAL'),
              const SizedBox(height: 10),
              _carousel(c.internationalHits, c),
              const SizedBox(height: 22),
            ],

            if (c.punjabiHits.isNotEmpty) ...[
              const SectionHeader(title: 'Punjabi Blockbusters', tag: 'DESI HEAT'),
              const SizedBox(height: 10),
              _carousel(c.punjabiHits, c),
              const SizedBox(height: 22),
            ],

            if (c.southHits.isNotEmpty) ...[
              const SectionHeader(title: 'Tamil, Telugu & Malayalam', tag: 'SOUTH CINEMA'),
              const SizedBox(height: 10),
              _carousel(c.southHits, c),
              const SizedBox(height: 22),
            ],

            if (c.regionalMore.isNotEmpty) ...[
              const SectionHeader(title: 'Marathi, Bengali & Haryanvi', tag: 'REGIONAL'),
              const SizedBox(height: 10),
              _carousel(c.regionalMore, c),
              const SizedBox(height: 22),
            ],

            if (c.kpopHits.isNotEmpty) ...[
              const SectionHeader(title: 'K-Pop & Asia Charts', tag: 'KOREA TOP'),
              const SizedBox(height: 10),
              _carousel(c.kpopHits, c),
              const SizedBox(height: 22),
            ],

            if (!c.youtubeFullSearchEnabled)
              const FrostedCard(
                radius: 14,
                padding: EdgeInsets.all(14),
                child: Text(
                  'Honest Playback Note: Songs shown above are 100% original studio releases with 600×600 HD covers and official 30s HQ audio previews. Tap "Full · YT Music" or "Full · Spotify" in the player for full length — or add a free server YOUTUBE_API_KEY for full-length in-app playback.',
                  style: TextStyle(color: SonoraColors.textMuted, fontSize: 11.4, height: 1.45),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
