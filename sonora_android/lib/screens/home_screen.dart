import 'dart:ui';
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
      height: 206,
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
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isCurrent ? c.preset.accentHover : Colors.white.withValues(alpha: 0.16),
                            width: isCurrent ? 1.6 : 0.9,
                          ),
                        ),
                        child: TrackCover(track: t, size: 146, radius: 17),
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isCurrent ? c.preset.accent : Colors.black.withValues(alpha: 0.68),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
                          ),
                          child: Center(
                            child: isCurrent && c.isPlaying
                                ? const EqualizerBars(playing: true, color: SonoraColors.textIvory, height: 12)
                                : const Icon(Icons.play_arrow_rounded, size: 21, color: SonoraColors.textIvory),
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

  Widget _spotlightHero(SonoraController c, SonoraTrack hero) {
    final preset = c.preset;
    final liked = c.likedIds.contains(hero.id);
    return BouncyPressable(
      scale: 0.985,
      onTap: () => c.playTrack(hero),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: SizedBox(
          height: 232,
          child: Stack(
            fit: StackFit.expand,
            children: [
              hero.isNetworkCover
                  ? Image.network(hero.coverPath, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Image.asset('assets/images/sonora_logo.jpg', fit: BoxFit.cover))
                  : Image.asset(hero.coverPath, fit: BoxFit.cover),
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1.0),
                ),
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    TrackCover(track: hero, size: 122, radius: 18),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: preset.accent.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: preset.accentHover.withValues(alpha: 0.55)),
                            ),
                            child: Text(
                              c.fullModeActive ? '#1 FULL ORIGINAL' : '#1 IN INDIA NOW',
                              style: monoFont(size: 8.6, color: SonoraColors.textIvory, letterSpacing: 0.8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            hero.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: displayFont(size: 27, height: 1.05),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hero.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: SonoraColors.textSand, fontSize: 12.2),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: SonoraColors.textIvory,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.play_arrow_rounded, size: 18, color: Colors.black),
                                    const SizedBox(width: 3),
                                    Text(
                                      c.fullModeActive ? 'Play Full' : 'Play',
                                      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: Icon(liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: liked ? preset.accentHover : SonoraColors.textIvory, size: 22),
                                onPressed: () => c.toggleLike(hero.id),
                              ),
                            ],
                          ),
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

  Widget _rankedRow(int rank, SonoraTrack t, SonoraController c) {
    final active = c.currentTrack?.id == t.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BouncyPressable(
        scale: 0.98,
        onTap: () => c.playTrack(t),
        child: FrostedCard(
          radius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          color: active ? c.preset.accent : Colors.white,
          borderColor: active ? c.preset.accentHover.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.08),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Text(
                  rank.toString().padLeft(2, '0'),
                  style: displayFont(size: 24, color: active ? c.preset.accentHover : SonoraColors.textMuted),
                ),
              ),
              const SizedBox(width: 6),
              TrackCover(track: t, size: 48, radius: 11),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.8, color: active ? c.preset.accentHover : SonoraColors.textIvory),
                    ),
                    Text(
                      '${t.artist} · ${t.genre}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.4, color: SonoraColors.textMuted),
                    ),
                  ],
                ),
              ),
              if (active)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: EqualizerBars(playing: c.isPlaying, color: c.preset.accentHover),
                )
              else
                const Icon(Icons.play_arrow_rounded, color: SonoraColors.textSand, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final greet = greetingContext();
    final preset = c.preset;
    final selectedCat = c.selectedCategoryId;
    final heroTrack = c.indiaTop.isNotEmpty ? c.indiaTop.first : (c.bollywoodHits.isNotEmpty ? c.bollywoodHits.first : kStudioTracks.first);
    final forYou = c.forYouTracks;
    final becauseShelf = c.becauseYouPlayedShelf;

    return RefreshIndicator(
      color: preset.accentHover,
      backgroundColor: const Color(0xFF161622),
      onRefresh: c.loadAllHomeFeeds,
      child: ListView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
        children: [
          // Editorial Header
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset('assets/images/sonora_logo.jpg', width: 38, height: 38, fit: BoxFit.cover),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SONORA', style: monoFont(size: 13.5, color: SonoraColors.textIvory, letterSpacing: 3.0)),
                  Text(
                    '${greet['greeting']} · ${c.refreshRateHz.round()}Hz',
                    style: const TextStyle(fontSize: 11.2, color: SonoraColors.textSand),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: c.fullModeActive ? SonoraColors.tealSoft : preset.soft,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: c.fullModeActive ? const Color(0x662E8A8B) : preset.accentHover.withValues(alpha: 0.45),
                  ),
                ),
                child: InkWell(
                  onTap: () => onNavigateTab(3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        c.fullModeActive ? Icons.verified_rounded : Icons.key_rounded,
                        size: 12,
                        color: c.fullModeActive ? const Color(0xFF9BE0E1) : SonoraColors.textIvory,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        c.fullModeActive ? 'FULL LIVE' : 'UNLOCK FULL',
                        style: monoFont(size: 8.4, color: c.fullModeActive ? const Color(0xFF9BE0E1) : SonoraColors.textIvory),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Sleek unlock banner when full-length BYOK key is not yet entered
          if (!c.fullModeActive) ...[
            BouncyPressable(
              onTap: () => onNavigateTab(3),
              child: FrostedCard(
                radius: 15,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                borderColor: preset.accentHover.withValues(alpha: 0.45),
                color: preset.accent,
                child: const Row(
                  children: [
                    Icon(Icons.bolt_rounded, color: SonoraColors.textIvory, size: 20),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Full-length original gaane chalaane ke liye Settings me free YouTube API Key add karo →',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: SonoraColors.textIvory),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: SonoraColors.textIvory),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Regional Filter Pills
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
                      color: active ? SonoraColors.textIvory : Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: active ? Colors.transparent : Colors.white.withValues(alpha: 0.14), width: 0.8),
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

          if (selectedCat != 'all') ...[
            if (c.categoryLoading)
              const Padding(padding: EdgeInsets.symmetric(vertical: 42), child: Center(child: CircularProgressIndicator()))
            else ...[
              SectionHeader(
                title: '${kMusicCategories.firstWhere((e) => e.id == selectedCat).label} Originals',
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

            // Magazine Spotlight Hero Card (#1 Live Track)
            _spotlightHero(c, heroTrack),
            const SizedBox(height: 16),

            // 1-Tap Instant Taste Mixes
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  ('desi', 'Desi Heat Mix', Icons.local_fire_department_rounded),
                  ('night', 'Late-Night Drive', Icons.nights_stay_rounded),
                  ('global', 'Global Hits Radio', Icons.public_rounded),
                  ('south', 'South Cinema Mix', Icons.movie_filter_rounded),
                ].map((m) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: BouncyPressable(
                      onTap: () => c.playTasteMix(m.$1, m.$2),
                      child: FrostedCard(
                        radius: 99,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(m.$3, size: 15, color: preset.accentHover),
                            const SizedBox(width: 6),
                            Text(m.$2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 22),

            // Personalized Recommendations ("Made for You")
            if (forYou.isNotEmpty) ...[
              const SectionHeader(title: 'Made for You', tag: 'PERSONALIZED'),
              const SizedBox(height: 10),
              _carousel(forYou, c),
              const SizedBox(height: 22),
            ],

            // Dynamic "Because you played <Track>" shelf
            if (becauseShelf != null) ...[
              SectionHeader(title: 'Because you played ${becauseShelf.seedTitle}', tag: 'SAME VIBE'),
              const SizedBox(height: 10),
              _carousel(becauseShelf.tracks, c),
              const SizedBox(height: 22),
            ],

            // Ranked Editorial Top India List (Distinctive non-Spotify magazine design!)
            if (c.indiaTop.length >= 5) ...[
              const SectionHeader(title: 'Top 5 in India', tag: 'EDITORIAL CHART'),
              const SizedBox(height: 10),
              ...c.indiaTop.take(5).toList().asMap().entries.map((e) => _rankedRow(e.key + 1, e.value, c)),
              const SizedBox(height: 20),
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

            if (c.punjabiHits.isNotEmpty) ...[
              const SectionHeader(title: 'Punjabi Blockbusters', tag: 'DESI HEAT'),
              const SizedBox(height: 10),
              _carousel(c.punjabiHits, c),
              const SizedBox(height: 22),
            ],

            if (c.internationalHits.isNotEmpty) ...[
              const SectionHeader(title: 'International Hits', tag: 'UK & GLOBAL'),
              const SizedBox(height: 10),
              _carousel(c.internationalHits, c),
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
            ],
          ],
        ],
      ),
    );
  }
}
