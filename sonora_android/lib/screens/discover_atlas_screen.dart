import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/track_row.dart';

class _MoodPlanePainter extends CustomPainter {
  final List<SonoraTrack> tracks;
  final String? activeId;

  _MoodPlanePainter(this.tracks, this.activeId);

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0x1CF4F0E8)
      ..strokeWidth = 1;

    // Crosshairs
    canvas.drawLine(Offset(size.width / 2, 0), Offset(size.width / 2, size.height), gridPaint);
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), gridPaint);

    // Subtle concentric rings
    final ringPaint = Paint()
      ..color = const Color(0x12F4F0E8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.shortestSide * 0.25, ringPaint);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.shortestSide * 0.43, ringPaint);

    for (final t in tracks) {
      final px = (0.1 + t.valence * 0.8) * size.width;
      final py = (0.9 - t.energy * 0.8) * size.height;
      final isActive = t.id == activeId;
      final dotColor = t.isYouTube
          ? const Color(0xFFE07A85)
          : t.isHiddenGem
              ? SonoraColors.amber
              : SonoraColors.teal;

      if (isActive) {
        canvas.drawCircle(
          Offset(px, py),
          14,
          Paint()..color = dotColor.withValues(alpha: 0.25),
        );
      }
      canvas.drawCircle(Offset(px, py), isActive ? 7.5 : 5.5, Paint()..color = dotColor);
      canvas.drawCircle(
        Offset(px, py),
        isActive ? 7.5 : 5.5,
        Paint()
          ..color = SonoraColors.textIvory.withValues(alpha: isActive ? 0.95 : 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isActive ? 1.8 : 0.9,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MoodPlanePainter oldDelegate) =>
      oldDelegate.activeId != activeId || oldDelegate.tracks.length != tracks.length;
}

class _ConstellationPainter extends CustomPainter {
  final String? selectedGenre;
  _ConstellationPainter(this.selectedGenre);

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0x28F4F0E8)
      ..strokeWidth = 1;

    final pts = kGenreStars.map((g) => Offset((g['x'] as double) * size.width, (g['y'] as double) * size.height)).toList();
    for (int i = 0; i < pts.length; i++) {
      for (int j = i + 1; j < pts.length; j++) {
        if ((pts[i] - pts[j]).distance < size.width * 0.42) {
          canvas.drawLine(pts[i], pts[j], linePaint);
        }
      }
    }

    for (int i = 0; i < kGenreStars.length; i++) {
      final g = kGenreStars[i];
      final name = g['name'] as String;
      final active = selectedGenre == name;
      final color = Color(g['color'] as int);
      final p = pts[i];

      canvas.drawCircle(p, active ? 18 : 11, Paint()..color = color.withValues(alpha: active ? 0.30 : 0.14));
      canvas.drawCircle(p, active ? 7.5 : 5, Paint()..color = color);

      final tp = TextPainter(
        text: TextSpan(
          text: name,
          style: TextStyle(
            color: active ? SonoraColors.textIvory : SonoraColors.textSand,
            fontSize: active ? 11.5 : 10,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(p.dx - tp.width / 2, p.dy + 10));
    }
  }

  @override
  bool shouldRepaint(covariant _ConstellationPainter oldDelegate) => oldDelegate.selectedGenre != selectedGenre;
}

class DiscoverAtlasScreen extends StatefulWidget {
  final SonoraController controller;
  const DiscoverAtlasScreen({super.key, required this.controller});

  @override
  State<DiscoverAtlasScreen> createState() => _DiscoverAtlasScreenState();
}

class _DiscoverAtlasScreenState extends State<DiscoverAtlasScreen> {
  int _mode = 0; // 0 Daily Mix, 1 Hidden Gems, 2 Deep Discovery
  String _source = 'All'; // All, Studio, YouTube
  String? _mood;
  String? _genre;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    var list = rankRecommendations(c.tracks, c.history, c.likedIds, seedMood: _mood);

    if (_mode == 1) {
      list = list.where((t) => t.isHiddenGem).toList();
    } else if (_mode == 2) {
      list = [...list]..sort((a, b) => a.energy.compareTo(b.energy));
    }

    if (_source == 'Audius') list = list.where((t) => t.isAudius).toList();
    if (_source == 'Local') list = list.where((t) => t.isLocal).toList();
    if (_source == 'Studio') list = list.where((t) => t.sourceType == SonoraSourceType.direct).toList();
    if (_source == 'YouTube') list = list.where((t) => t.isYouTube).toList();
    if (_mood != null) list = list.where((t) => t.mood == _mood).toList();
    if (_genre != null) list = list.where((t) => t.genre == _genre).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      children: [
        Text('DISCOVERY ATLAS', style: monoFont(size: 10, color: SonoraColors.teal, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text('Navigate by Mood & Orbit', style: displayFont(size: 32)),
        const SizedBox(height: 12),

        // Mode Tabs
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Daily Mix', 'Hidden Gems', 'Deep Discovery'].asMap().entries.map((e) {
              final active = _mode == e.key;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(e.value),
                  selected: active,
                  selectedColor: c.preset.soft,
                  backgroundColor: c.preset.bgSurface,
                  onSelected: (_) => setState(() => _mode = e.key),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),

        // Source Filter
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'Audius', 'Local', 'Studio', 'YouTube'].map((s) {
              final active = _source == s;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: Text(s, style: const TextStyle(fontSize: 12)),
                  selected: active,
                  selectedColor: SonoraColors.tealSoft,
                  backgroundColor: SonoraColors.bgAbyss,
                  onSelected: (_) => setState(() => _source = s),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // Interactive 2D Mood Plane
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SonoraColors.bgAbyss,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SonoraColors.borderHairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Valence–Energy Mood Plane', style: monoFont(size: 10.5, color: SonoraColors.textIvory)),
                  const Text('Tap a dot to play', style: TextStyle(fontSize: 11, color: SonoraColors.textMuted)),
                ],
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (ctx, box) {
                  final w = box.maxWidth;
                  const h = 190.0;
                  return Stack(
                    children: [
                      GestureDetector(
                        onTapUp: (d) {
                          final local = d.localPosition;
                          SonoraTrack? closest;
                          double best = 36;
                          for (final t in c.tracks) {
                            final px = (0.1 + t.valence * 0.8) * w;
                            final py = (0.9 - t.energy * 0.8) * h;
                            final dist = math.sqrt(math.pow(local.dx - px, 2) + math.pow(local.dy - py, 2));
                            if (dist < best) {
                              best = dist;
                              closest = t;
                            }
                          }
                          if (closest != null) {
                            c.playTrack(closest, contextQueue: c.tracks);
                          }
                        },
                        child: Container(
                          width: w,
                          height: h,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A0A10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: SonoraColors.borderHairline),
                          ),
                          child: CustomPaint(painter: _MoodPlanePainter(c.tracks, c.currentTrack?.id)),
                        ),
                      ),
                      const Positioned(top: 6, left: 0, right: 0, child: Center(child: Text('HIGH ENERGY', style: TextStyle(fontSize: 8.5, color: SonoraColors.textMuted, letterSpacing: 1.1)))),
                      const Positioned(bottom: 6, left: 0, right: 0, child: Center(child: Text('CALM & STILL', style: TextStyle(fontSize: 8.5, color: SonoraColors.textMuted, letterSpacing: 1.1)))),
                      const Positioned(left: 8, top: 0, bottom: 0, child: Center(child: Text('DARK', style: TextStyle(fontSize: 8.5, color: SonoraColors.textMuted)))),
                      const Positioned(right: 8, top: 0, bottom: 0, child: Center(child: Text('WARM', style: TextStyle(fontSize: 8.5, color: SonoraColors.textMuted)))),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Interactive Genre Constellation
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SonoraColors.bgAbyss,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SonoraColors.borderHairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Genre Constellation', style: monoFont(size: 10.5, color: SonoraColors.textIvory)),
                  if (_genre != null)
                    GestureDetector(
                      onTap: () => setState(() => _genre = null),
                      child: const Text('Clear star', style: TextStyle(fontSize: 11, color: SonoraColors.crimsonHover)),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (ctx, box) {
                  final w = box.maxWidth;
                  const h = 196.0;
                  return GestureDetector(
                    onTapUp: (d) {
                      String? hit;
                      double best = 42;
                      for (final g in kGenreStars) {
                        final px = (g['x'] as double) * w;
                        final py = (g['y'] as double) * h;
                        final dist = math.sqrt(math.pow(d.localPosition.dx - px, 2) + math.pow(d.localPosition.dy - py, 2));
                        if (dist < best) {
                          best = dist;
                          hit = g['name'] as String;
                        }
                      }
                      if (hit != null) {
                        setState(() => _genre = _genre == hit ? null : hit);
                      }
                    },
                    child: Container(
                      width: w,
                      height: h,
                      decoration: BoxDecoration(
                        gradient: const RadialGradient(colors: [Color(0xFF151226), Color(0xFF09090F)]),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: SonoraColors.borderHairline),
                      ),
                      child: CustomPaint(painter: _ConstellationPainter(_genre)),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Mood Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: const Text('Any Mood', style: TextStyle(fontSize: 12)),
                  selected: _mood == null,
                  onSelected: (_) => setState(() => _mood = null),
                ),
              ),
              ...kMoods.map((m) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(m, style: const TextStyle(fontSize: 12)),
                      selected: _mood == m,
                      selectedColor: SonoraColors.intelIrisSoft,
                      onSelected: (_) => setState(() => _mood = _mood == m ? null : m),
                    ),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (list.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: SonoraColors.bgAbyss,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SonoraColors.borderHairline),
            ),
            child: Column(
              children: [
                const Text('No tracks match these constellation filters.', style: TextStyle(color: SonoraColors.textSand)),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() {
                    _mode = 0;
                    _source = 'All';
                    _mood = null;
                    _genre = null;
                  }),
                  child: const Text('Reset filters'),
                ),
              ],
            ),
          )
        else
          ...list.map((t) => TrackRowWidget(track: t, controller: c, contextQueue: list, showReason: true)),
      ],
    );
  }
}
