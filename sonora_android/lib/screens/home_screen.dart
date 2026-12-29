import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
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
                        backgroundColor: SonoraColors.crimson,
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
                            Text(item.title ?? '', style: displayFont(size: 21, color: SonoraColors.textIvory)),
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
    final recs = rankRecommendations(controller.tracks, controller.history, controller.likedIds);
    final current = controller.currentTrack ?? kStudioTracks.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      children: [
        // Editorial Top Wordmark
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [SonoraColors.crimson, Color(0xFF1A0F14)]),
                border: Border.all(color: SonoraColors.borderStrong),
              ),
              child: const Icon(Icons.graphic_eq_rounded, size: 17, color: SonoraColors.textIvory),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SONORA', style: monoFont(size: 13, color: SonoraColors.textIvory, letterSpacing: 3.0)),
                Text('YOUR MUSIC. YOUR UNIVERSE.', style: monoFont(size: 8.5, color: SonoraColors.textMuted, letterSpacing: 1.2)),
              ],
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Music Assistant',
              icon: const Icon(Icons.auto_awesome_rounded, color: SonoraColors.intelIris, size: 22),
              onPressed: () => onOpenOrbit(initialTab: 3),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Editorial Soundscape Hero
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 292,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/images/nocturne_hero.jpg', fit: BoxFit.cover),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.45, 1.0],
                      colors: [Color(0x4407070A), Color(0x9907070A), Color(0xF507070A)],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0x8813131B),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: SonoraColors.borderStrong),
                        ),
                        child: Text(greet['window']!, style: monoFont(size: 9.5, color: SonoraColors.amber, letterSpacing: 1.2)),
                      ),
                      const SizedBox(height: 10),
                      Text(greet['greeting']!, style: displayFont(size: 40)),
                      const SizedBox(height: 6),
                      Text(greet['hint']!, style: const TextStyle(color: SonoraColors.textSand, fontSize: 13.5, height: 1.35)),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: () => controller.playTrack(recs.first, contextQueue: recs),
                            style: FilledButton.styleFrom(
                              backgroundColor: SonoraColors.textIvory,
                              foregroundColor: SonoraColors.bgVoid,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 20),
                            label: const Text('Play Now', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => onNavigateTab(1),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: SonoraColors.textIvory,
                              side: const BorderSide(color: SonoraColors.borderStrong),
                              backgroundColor: const Color(0x6607070A),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            ),
                            icon: const Icon(Icons.explore_outlined, size: 17),
                            label: const Text('Atlas'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => onOpenOrbit(initialTab: 3),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: SonoraColors.intelIris,
                              side: const BorderSide(color: Color(0x669D8BF5)),
                              backgroundColor: const Color(0x5507070A),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            ),
                            icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                            label: const Text('Assistant'),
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
        const SizedBox(height: 18),

        // Direct YouTube Official Importer
        YouTubeImporterCard(controller: controller),
        const SizedBox(height: 18),

        // Continue Your Orbit Capsule
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onOpenOrbit(initialTab: 0),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1A1117), SonoraColors.bgAbyss]),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SonoraColors.borderStrong),
            ),
            child: Row(
              children: [
                TrackCover(track: current, size: 54, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CONTINUE YOUR ORBIT', style: monoFont(size: 9.5, color: SonoraColors.crimsonHover, letterSpacing: 1.0)),
                      const SizedBox(height: 3),
                      Text(current.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                      Text(
                        '${current.artist} · ${formatMs(controller.positionMs)} / ${formatMs(controller.durationMs)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: SonoraColors.textMuted, fontSize: 11.8),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: controller.togglePlay,
                  icon: Icon(
                    controller.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                    color: SonoraColors.textIvory,
                    size: 40,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Sonic Collections Carousel
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Sonic Collections', style: displayFont(size: 26)),
            Text('CURATED STORIES', style: monoFont(size: 9.5, color: SonoraColors.textMuted, letterSpacing: 0.9)),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 204,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: kCuratedCollections.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (ctx, i) {
              final col = kCuratedCollections[i];
              return GestureDetector(
                onTap: () => _openCollectionSheet(ctx, col),
                child: SizedBox(
                  width: 246,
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
                              Text(col.seasonTag.toUpperCase(), style: monoFont(size: 9.5, color: SonoraColors.amber, letterSpacing: 1.0)),
                              const SizedBox(height: 3),
                              Text(col.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: displayFont(size: 23)),
                              const SizedBox(height: 3),
                              Text(col.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: SonoraColors.textSand, fontSize: 11.5)),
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
        const SizedBox(height: 24),

        // Explainable Soundscape Arcs
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Soundscape Arcs', style: displayFont(size: 26)),
            Text('${controller.tracks.length} TRACKS', style: monoFont(size: 9.5, color: SonoraColors.textMuted)),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Ranked on-device from your listening rhythm, likes, and hidden-gem diversity.',
          style: TextStyle(color: SonoraColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 10),
        ...recs.map((t) => TrackRowWidget(track: t, controller: controller, contextQueue: recs, showReason: true)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SonoraColors.bgAbyss,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SonoraColors.borderHairline),
          ),
          child: const Text(
            'Honest Audio Mode: Studio tracks play offline from bundled WAV masters. YouTube tracks stream via the official visible YouTube IFrame Player (adaptive bitrate; no scraping or hidden audio extraction).',
            style: TextStyle(color: SonoraColors.textMuted, fontSize: 11.2, height: 1.45),
          ),
        ),
      ],
    );
  }
}
