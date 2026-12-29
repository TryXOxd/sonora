import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/audius_service.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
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

  void _openCollectionSheet(BuildContext context, SonicCollection col) {
    final byId = {for (final t in controller.tracks) t.id: t};
    final storyTracks = col.items
        .where((b) => b.type == 'track' && b.trackId != null && byId.containsKey(b.trackId))
        .map((b) => byId[b.trackId!]!)
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.85,
        decoration: const BoxDecoration(
          color: SonoraColors.bgAbyss,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: SonoraColors.borderStrong)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0x33F4F0E8), borderRadius: BorderRadius.circular(9))),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      children: [
                        Image.asset(col.coverPath, height: 190, width: double.infinity, fit: BoxFit.cover),
                        Positioned.fill(
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0xE607070A)],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 14,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(col.seasonTag.toUpperCase(), style: monoFont(size: 10, color: SonoraColors.amber, letterSpacing: 1.1)),
                              const SizedBox(height: 4),
                              Text(col.title, style: displayFont(size: 30)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(col.story, style: const TextStyle(color: SonoraColors.textSand, fontSize: 13.5, height: 1.5)),
                  const SizedBox(height: 14),
                  if (storyTracks.isNotEmpty)
                    FilledButton.icon(
                      onPressed: () {
                        controller.playTrack(storyTracks.first, contextQueue: storyTracks);
                        Navigator.of(ctx).pop();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: controller.preset.accent,
                        foregroundColor: SonoraColors.textIvory,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text('Play Entire Story (${storyTracks.length} tracks)'),
                    ),
                  const SizedBox(height: 16),
                  ...col.items.map((item) {
                    if (item.type == 'chapter') {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(2, 12, 2, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title ?? '', style: displayFont(size: 21)),
                            if (item.text != null)
                              Text(item.text!, style: const TextStyle(fontSize: 12, color: SonoraColors.textMuted)),
                          ],
                        ),
                      );
                    }
                    if (item.type == 'note') {
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: SonoraColors.amberSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0x44C88A5B)),
                        ),
                        child: Text(item.text ?? '', style: const TextStyle(color: Color(0xFFECC19D), fontSize: 12.2, height: 1.4)),
                      );
                    }
                    final tr = item.trackId != null ? byId[item.trackId!] : null;
                    if (tr == null) return const SizedBox.shrink();
                    return TrackRowWidget(track: tr, controller: controller, contextQueue: storyTracks);
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final greet = greetingContext();
    final preset = controller.preset;
    final trending = controller.audiusTrending;
    final recs = rankRecommendations(controller.tracks, controller.history, controller.likedIds);
    final quickPicks = (trending.isNotEmpty ? trending.take(6) : kStudioTracks.take(6)).toList();
    final current = controller.currentTrack ?? kStudioTracks.first;

    return RefreshIndicator(
      color: preset.accentHover,
      backgroundColor: preset.bgSurface,
      onRefresh: () => controller.loadAudiusTrending(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          // Top Wordmark + Theme / EQ / Assistant Shortcuts
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [preset.accent, const Color(0xFF141016)]),
                  border: Border.all(color: SonoraColors.borderStrong),
                ),
                child: const Icon(Icons.graphic_eq_rounded, size: 17, color: SonoraColors.textIvory),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SONORA', style: monoFont(size: 13.5, color: SonoraColors.textIvory, letterSpacing: 3.0)),
                  Text(
                    trending.isNotEmpty ? 'AUDIUS LIVE · OPEN STREAMING' : 'STUDIO & LOCAL MODE',
                    style: monoFont(size: 8.3, color: trending.isNotEmpty ? const Color(0xFF9BE0E1) : SonoraColors.textMuted, letterSpacing: 1.0),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Equalizer',
                icon: const Icon(Icons.equalizer_rounded, color: SonoraColors.textSand, size: 22),
                onPressed: () => onOpenOrbit(initialTab: 1),
              ),
              IconButton(
                tooltip: 'Assistant',
                icon: Icon(Icons.auto_awesome_rounded, color: preset.accentHover, size: 22),
                onPressed: () => onOpenOrbit(initialTab: 4),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Compact Cinematic Hero
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 218,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/images/nocturne_hero.jpg', fit: BoxFit.cover),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.38, 1.0],
                        colors: [const Color(0x3307070A), const Color(0x9907070A), (controller.amoledBlack ? Colors.black : preset.bgVoid).withValues(alpha: 0.96)],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(greet['window']!, style: monoFont(size: 9.5, color: SonoraColors.amber, letterSpacing: 1.2)),
                        const SizedBox(height: 4),
                        Text(greet['greeting']!, style: displayFont(size: 36)),
                        const SizedBox(height: 4),
                        Text(
                          'Full-length open charts, phone local music, 5-band EQ & YouTube Share-to-Play.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: SonoraColors.textSand, fontSize: 12.6, height: 1.3),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            FilledButton.icon(
                              onPressed: () {
                                final target = trending.isNotEmpty ? trending : recs;
                                controller.playTrack(target.first, contextQueue: target);
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: SonoraColors.textIvory,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded, size: 19),
                              label: const Text('Play Charts', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => onNavigateTab(1),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SonoraColors.textIvory,
                                side: const BorderSide(color: SonoraColors.borderStrong),
                                backgroundColor: const Color(0x6607070A),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                              ),
                              icon: const Icon(Icons.search_rounded, size: 17),
                              label: const Text('Search Music', style: TextStyle(fontSize: 13)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Live Trending Charts (Audius Official Open API)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Trending Now', style: displayFont(size: 27)),
              Text(
                controller.trendingLoading ? 'LOADING…' : '${trending.length} SONGS',
                style: monoFont(size: 9.5, color: controller.trendingLoading ? preset.accentHover : SonoraColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kAudiusGenres.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final g = kAudiusGenres[i];
                final active = controller.selectedAudiusGenre == g;
                return ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(g, style: const TextStyle(fontSize: 11.5)),
                  selected: active,
                  selectedColor: preset.soft,
                  backgroundColor: preset.bgAbyss,
                  onSelected: (_) => controller.loadAudiusTrending(genre: g),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          if (controller.trendingLoading && trending.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (controller.trendingError != null && trending.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: preset.bgAbyss,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SonoraColors.borderHairline),
              ),
              child: Row(
                children: [
                  Expanded(child: Text(controller.trendingError!, style: const TextStyle(fontSize: 12.2, color: SonoraColors.textSand))),
                  TextButton(onPressed: () => controller.loadAudiusTrending(), child: const Text('Retry')),
                ],
              ),
            )
          else if (trending.isNotEmpty)
            SizedBox(
              height: 202,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: trending.take(14).length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final t = trending[i];
                  final isCurrent = controller.currentTrack?.id == t.id;
                  return GestureDetector(
                    onTap: () => controller.playTrack(t, contextQueue: trending),
                    child: SizedBox(
                      width: 140,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              TrackCover(track: t, size: 140, radius: 14),
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: isCurrent ? preset.accent : const Color(0xCC07070A),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: SonoraColors.borderStrong),
                                  ),
                                  child: Icon(
                                    isCurrent && controller.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                    size: 19,
                                    color: SonoraColors.textIvory,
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
                              color: isCurrent ? preset.accentHover : SonoraColors.textIvory,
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
            ),
          const SizedBox(height: 18),

          // Quick Picks 2-Column Grid (BlackHole signature)
          Text('Quick Picks', style: displayFont(size: 25)),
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
            itemCount: quickPicks.length,
            itemBuilder: (_, i) {
              final t = quickPicks[i];
              final active = controller.currentTrack?.id == t.id;
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => controller.playTrack(t, contextQueue: quickPicks),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: active ? preset.soft : preset.bgAbyss,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: active ? preset.accentHover : SonoraColors.borderHairline),
                  ),
                  child: Row(
                    children: [
                      TrackCover(track: t, size: 42, radius: 8),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.15),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),

          // Continue Your Orbit
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onOpenOrbit(initialTab: 0),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [preset.soft, preset.bgAbyss]),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SonoraColors.borderStrong),
              ),
              child: Row(
                children: [
                  TrackCover(track: current, size: 52, radius: 11),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('NOW LOADED', style: monoFont(size: 9.2, color: preset.accentHover, letterSpacing: 1.0)),
                        Text(current.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                        Text('${current.artist} · ${current.sourceLabel}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: SonoraColors.textMuted, fontSize: 11.6)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: controller.togglePlay,
                    icon: Icon(
                      controller.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                      color: SonoraColors.textIvory,
                      size: 38,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // YouTube Share-to-SONORA Importer
          YouTubeImporterCard(controller: controller),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Tip: YouTube ya YouTube Music app me kisi bhi gaane par Share → SONORA tap karo — seedha yahan play hoga!',
              style: TextStyle(fontSize: 11.3, color: SonoraColors.textMuted),
            ),
          ),
          const SizedBox(height: 22),

          // Sonic Collections
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Sonic Collections', style: displayFont(size: 25)),
              Text('STORIES', style: monoFont(size: 9.5, color: SonoraColors.textMuted)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 186,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kCuratedCollections.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (ctx, i) {
                final col = kCuratedCollections[i];
                return GestureDetector(
                  onTap: () => _openCollectionSheet(ctx, col),
                  child: SizedBox(
                    width: 238,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(col.coverPath, fit: BoxFit.cover),
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x2207070A), Color(0xEE07070A)],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(col.seasonTag.toUpperCase(), style: monoFont(size: 9.2, color: SonoraColors.amber)),
                                Text(col.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: displayFont(size: 22)),
                                Text(col.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: SonoraColors.textSand, fontSize: 11.2)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 22),

          // Offline Bundled Studio Masters
          Text('Offline Studio Masters', style: displayFont(size: 25)),
          const SizedBox(height: 4),
          const Text('Always available with zero internet.', style: TextStyle(color: SonoraColors.textMuted, fontSize: 11.8)),
          const SizedBox(height: 8),
          ...kStudioTracks.map((t) => TrackRowWidget(track: t, controller: controller, contextQueue: kStudioTracks)),
        ],
      ),
    );
  }
}
