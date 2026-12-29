import 'package:flutter/material.dart';
import '../services/download_manager.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/glass_widgets.dart';

/// Clean Settings screen replacing old Sound DNA / Mood Plane screens.
class SettingsScreen extends StatelessWidget {
  final SonoraController controller;
  final void Function({int initialTab}) onOpenOrbit;

  const SettingsScreen({
    super.key,
    required this.controller,
    required this.onOpenOrbit,
  });

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final preset = c.preset;
    final saved = c.downloads.downloads;
    final totalBytes = saved.fold<int>(0, (acc, r) => acc + r.fileBytes);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
      children: [
        Text('SETTINGS & STYLE', style: monoFont(size: 10, color: preset.accentHover, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text('Make It Yours', style: displayFont(size: 32)),
        const SizedBox(height: 14),

        // Display Refresh Rate Status (120Hz / 144Hz / 160Hz)
        GlassSurface(
          radius: 18,
          blur: 18,
          opacity: 0.11,
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: preset.soft, borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.speed_rounded, color: preset.accentHover, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Display Refresh Rate: ${c.refreshRateHz.round()} Hz', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    const Text(
                      'Unlocks your screen\'s highest supported mode (90 / 120 / 144 / 160 Hz max) automatically.',
                      style: TextStyle(fontSize: 11.4, color: SonoraColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Theme & Accent Color Picker
        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Theme & Glow Accent', style: displayFont(size: 22)),
                  Text(preset.label, style: monoFont(size: 9.8, color: preset.accentHover)),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: kSonoraPresets.map((p) {
                  final active = c.accentPresetId == p.id;
                  return BouncyPressable(
                    scale: 0.90,
                    onTap: () => c.setAccentPreset(p.id),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.accent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? SonoraColors.textIvory : Colors.white.withValues(alpha: 0.16),
                          width: active ? 2.6 : 1,
                        ),
                        boxShadow: active ? [BoxShadow(color: p.accent.withValues(alpha: 0.55), blurRadius: 14)] : null,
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
                subtitle: const Text('Deeper contrast & battery savings on OLED', style: TextStyle(fontSize: 11.2, color: SonoraColors.textMuted)),
                value: c.amoledBlack,
                onChanged: c.setAmoledBlack,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Smart Vibe Radio & Equalizer
        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Playback & Recommendations', style: displayFont(size: 22)),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Smart Same-Vibe Auto Queue', style: TextStyle(fontSize: 13.5)),
                subtitle: const Text('After playing any song, auto-queue matching Hindi/English vibe tracks randomly', style: TextStyle(fontSize: 11.2, color: SonoraColors.textMuted)),
                value: c.autoVibeQueue,
                onChanged: c.setAutoVibeQueue,
              ),
              const SizedBox(height: 6),
              FilledButton.icon(
                onPressed: () => onOpenOrbit(initialTab: 2),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  foregroundColor: SonoraColors.textIvory,
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
                ),
                icon: const Icon(Icons.equalizer_rounded, size: 18),
                label: const Text('Open 5-Band Hardware Equalizer'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Offline Storage & Backup
        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Downloads & Backup', style: displayFont(size: 22)),
              const SizedBox(height: 4),
              Text(
                '${saved.length} offline song${saved.length == 1 ? '' : 's'} · ${formatBytes(totalBytes)} used',
                style: const TextStyle(color: SonoraColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => c.exportLibraryBackup(),
                      icon: const Icon(Icons.upload_file_rounded, size: 17),
                      label: const Text('Export JSON'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final msg = await c.importLibraryBackup();
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                      },
                      icon: const Icon(Icons.download_rounded, size: 17),
                      label: const Text('Restore'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Privacy Controls
        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Privacy & Taste Learning', style: displayFont(size: 22)),
              const SizedBox(height: 4),
              const Text(
                'SONORA quietly remembers what you finish, like, or skip — stored strictly on your phone to improve Home & Up Next recommendations.',
                style: TextStyle(color: SonoraColors.textMuted, fontSize: 11.6, height: 1.4),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pause Listening History', style: TextStyle(fontSize: 13.5)),
                value: c.pauseHistory,
                onChanged: c.setPauseHistory,
              ),
              OutlinedButton.icon(
                onPressed: c.history.isEmpty
                    ? null
                    : () => showDialog<void>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: const Color(0xFF171722),
                            title: const Text('Reset recommendations?'),
                            content: const Text('Clears your on-device play/skip history used to tune recommendations.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
                              FilledButton(
                                onPressed: () {
                                  c.resetPersonalization();
                                  Navigator.of(ctx).pop();
                                },
                                style: FilledButton.styleFrom(backgroundColor: preset.accent),
                                child: const Text('Reset'),
                              ),
                            ],
                          ),
                        ),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset Taste & History'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        const FrostedCard(
          radius: 16,
          padding: EdgeInsets.all(14),
          child: Text(
            'SONORA v2.2.0 · Transparent Audio Sources\n'
            '• Streaming: Audius Official Open API (Bollywood/Hindi, Punjabi, English, Chill).\n'
            '• Offline Downloads: Only artist-authorized ungated Audius downloads & built-in studio masters.\n'
            '• YouTube Official IFrame: Stream via Share → SONORA (visible >= 204dp viewport, no ripping).',
            style: TextStyle(color: SonoraColors.textMuted, fontSize: 11.2, height: 1.48),
          ),
        ),
      ],
    );
  }
}
