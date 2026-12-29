import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';

class _RadarPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final Color accent;
  _RadarPainter(this.values, this.labels, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.34;
    final n = values.length;

    final gridPaint = Paint()
      ..color = const Color(0x22F4F0E8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final ring in [0.33, 0.66, 1.0]) {
      final path = Path();
      for (int i = 0; i < n; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i) / n;
        final p = Offset(center.dx + math.cos(angle) * maxR * ring, center.dy + math.sin(angle) * maxR * ring);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    for (int i = 0; i < n; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / n;
      final edge = Offset(center.dx + math.cos(angle) * maxR, center.dy + math.sin(angle) * maxR);
      canvas.drawLine(center, edge, gridPaint);

      final labelPos = Offset(center.dx + math.cos(angle) * (maxR + 24), center.dy + math.sin(angle) * (maxR + 18));
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(color: SonoraColors.textSand, fontSize: 10.5, fontWeight: FontWeight.w500),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(labelPos.dx - tp.width / 2, labelPos.dy - tp.height / 2));
    }

    final dataPath = Path();
    for (int i = 0; i < n; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / n;
      final v = values[i].clamp(0.12, 1.0);
      final p = Offset(center.dx + math.cos(angle) * maxR * v, center.dy + math.sin(angle) * maxR * v);
      if (i == 0) {
        dataPath.moveTo(p.dx, p.dy);
      } else {
        dataPath.lineTo(p.dx, p.dy);
      }
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()
        ..shader = RadialGradient(
          colors: [accent.withValues(alpha: 0.48), SonoraColors.teal.withValues(alpha: 0.18)],
        ).createShader(Rect.fromCircle(center: center, radius: maxR)),
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = SonoraColors.textIvory
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => true;
}

class SoundDnaScreen extends StatelessWidget {
  final SonoraController controller;
  final void Function({int initialTab}) onOpenOrbit;

  const SoundDnaScreen({
    super.key,
    required this.controller,
    required this.onOpenOrbit,
  });

  @override
  Widget build(BuildContext context) {
    final dna = computeSoundDna(controller.history, controller.tracks);
    final preset = controller.preset;
    final maxGenre = dna.topGenres.isEmpty ? 1 : dna.topGenres.first.value;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
      children: [
        Text('SOUND DNA & SETTINGS', style: monoFont(size: 10, color: preset.accentHover, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text(dna.archetype, style: displayFont(size: 36)),
        const SizedBox(height: 4),
        Text(dna.subtitle, style: const TextStyle(color: SonoraColors.textSand, fontSize: 13.2, height: 1.4)),
        const SizedBox(height: 16),

        // Theme & Accent Picker (BlackHole signature)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: preset.bgAbyss,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SonoraColors.borderStrong),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Theme & Accent Color', style: displayFont(size: 22)),
                  Text(preset.label, style: monoFont(size: 10, color: preset.accentHover)),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: kSonoraPresets.map((p) {
                  final active = controller.accentPresetId == p.id;
                  return GestureDetector(
                    onTap: () => controller.setAccentPreset(p.id),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.accent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? SonoraColors.textIvory : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: active
                          ? Icon(
                              Icons.check_rounded,
                              size: 19,
                              color: p.accent.computeLuminance() > 0.65 ? Colors.black : Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pure AMOLED Black', style: TextStyle(fontSize: 13.5)),
                subtitle: const Text('Saves battery on OLED screens', style: TextStyle(fontSize: 11.2, color: SonoraColors.textMuted)),
                value: controller.amoledBlack,
                onChanged: controller.setAmoledBlack,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Equalizer & Backup Shortcuts
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => onOpenOrbit(initialTab: 1),
                style: FilledButton.styleFrom(
                  backgroundColor: preset.bgSurface,
                  foregroundColor: SonoraColors.textIvory,
                  side: const BorderSide(color: SonoraColors.borderStrong),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.equalizer_rounded, size: 18),
                label: const Text('5-Band EQ', style: TextStyle(fontSize: 12.5)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => controller.exportLibraryBackup(),
                style: FilledButton.styleFrom(
                  backgroundColor: preset.bgSurface,
                  foregroundColor: SonoraColors.textIvory,
                  side: const BorderSide(color: SonoraColors.borderStrong),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('Export JSON', style: TextStyle(fontSize: 12.5)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final msg = await controller.importLibraryBackup();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
            }
          },
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Restore Playlists & Likes from JSON Backup'),
        ),
        const SizedBox(height: 18),

        // 6-Axis Harmonic Radar Card
        Container(
          height: 256,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: RadialGradient(colors: [preset.soft, preset.bgAbyss]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SonoraColors.borderStrong),
          ),
          child: CustomPaint(
            painter: _RadarPainter(
              [dna.avgEnergy, dna.avgWarmth, dna.avgAcoustic, dna.avgValence, dna.discoveryIndex, dna.nocturnalRatio],
              ['Energy', 'Warmth', 'Acoustic', 'Valence', 'Discovery', 'Nocturnal'],
              preset.accent,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Stats Grid
        Row(
          children: [
            Expanded(child: _StatTile(label: 'PLAYS', value: '${dna.totalPlays}')),
            const SizedBox(width: 10),
            Expanded(child: _StatTile(label: 'MINUTES', value: '${dna.totalMinutes}')),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _StatTile(label: 'DISCOVERY', value: '${(dna.discoveryIndex * 100).round()}%')),
            const SizedBox(width: 10),
            Expanded(child: _StatTile(label: 'NOCTURNAL', value: '${(dna.nocturnalRatio * 100).round()}%')),
          ],
        ),
        const SizedBox(height: 18),

        Text('Top Genres', style: displayFont(size: 24)),
        const SizedBox(height: 8),
        if (dna.topGenres.isEmpty)
          const Text('Play a few Audius, Local, Studio, or YouTube songs to shape your genre profile.', style: TextStyle(color: SonoraColors.textMuted, fontSize: 12.5))
        else
          ...dna.topGenres.map((entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(entry.key, style: const TextStyle(fontSize: 13)),
                        Text('${entry.value} play${entry.value == 1 ? '' : 's'}', style: monoFont(size: 10.5)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: entry.value / maxGenre,
                        minHeight: 6,
                        backgroundColor: preset.bgSurface,
                        color: preset.accentHover,
                      ),
                    ),
                  ],
                ),
              )),
        const SizedBox(height: 16),

        // Privacy & Sources Transparency
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: preset.bgAbyss,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SonoraColors.borderHairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SONORA v2.1.0 · Honest Legal Audio Architecture\n'
                '• Audius Open API: full-length artist-authorized streaming, background playback & 5-band EQ.\n'
                '• Local Files: phone MP3/M4A/FLAC/WAV via Android scoped storage.\n'
                '• YouTube Official IFrame: Share → SONORA or link loader (visible >= 204dp player, no ripping/scraping).',
                style: TextStyle(color: SonoraColors.textMuted, fontSize: 11.4, height: 1.5),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pause Taste Tracking', style: TextStyle(fontSize: 13.5)),
                value: controller.pauseHistory,
                onChanged: controller.setPauseHistory,
              ),
              OutlinedButton.icon(
                onPressed: controller.history.isEmpty
                    ? null
                    : () => showDialog<void>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: SonoraColors.bgSurface,
                            title: const Text('Reset Sound DNA?'),
                            content: const Text('This clears your on-device listening history.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
                              FilledButton(
                                onPressed: () {
                                  controller.resetSoundDna();
                                  Navigator.of(ctx).pop();
                                },
                                style: FilledButton.styleFrom(backgroundColor: preset.accent),
                                child: const Text('Reset'),
                              ),
                            ],
                          ),
                        ),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset Sound DNA'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Text('Music Journey Timeline', style: displayFont(size: 24)),
        const SizedBox(height: 8),
        if (controller.history.isEmpty)
          const Text('Your timeline grows as you listen.', style: TextStyle(color: SonoraColors.textMuted, fontSize: 12.5))
        else
          ...controller.history.take(12).map((h) => _TimelineRow(entry: h, dotColor: preset.accentHover)),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SonoraColors.bgAbyss,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SonoraColors.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: monoFont(size: 9.5, color: SonoraColors.textMuted, letterSpacing: 1.0)),
          const SizedBox(height: 4),
          Text(value, style: displayFont(size: 28)),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final HistoryEntry entry;
  final Color dotColor;
  const _TimelineRow({required this.entry, required this.dotColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.trackTitle, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                Text('${entry.artist} · ${entry.genre} · ${formatMs(entry.msPlayed)}', style: const TextStyle(fontSize: 11.5, color: SonoraColors.textMuted)),
              ],
            ),
          ),
          Text(
            entry.playedAt.length >= 16 ? entry.playedAt.substring(11, 16) : '',
            style: monoFont(size: 10, color: SonoraColors.textMuted),
          ),
        ],
      ),
    );
  }
}
