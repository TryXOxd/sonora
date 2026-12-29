import 'package:flutter/material.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/glass_widgets.dart';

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

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
      children: [
        const Text('Settings', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: SonoraColors.textIvory)),
        const SizedBox(height: 14),

        GlassSurface(
          radius: 18,
          blur: 18,
          opacity: 0.11,
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset('assets/images/sonora_logo.jpg', width: 46, height: 46, fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SONORA v2.3.0', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    Text(
                      'Display: ${c.refreshRateHz.round()} Hz unlocked (max 165 Hz)',
                      style: const TextStyle(fontSize: 11.6, color: Color(0xFF9BE0E1)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Theme & Accent', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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
                subtitle: const Text('Deeper contrast & battery savings', style: TextStyle(fontSize: 11.2, color: SonoraColors.textMuted)),
                value: c.amoledBlack,
                onChanged: c.setAmoledBlack,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Playback', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Smart Same-Vibe Auto Queue', style: TextStyle(fontSize: 13.5)),
                subtitle: const Text('Queue matching Bollywood/Hollywood/Regional tracks automatically', style: TextStyle(fontSize: 11.2, color: SonoraColors.textMuted)),
                value: c.autoVibeQueue,
                onChanged: c.setAutoVibeQueue,
              ),
              const SizedBox(height: 6),
              FilledButton.icon(
                onPressed: () => onOpenOrbit(initialTab: 2),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  foregroundColor: SonoraColors.textIvory,
                ),
                icon: const Icon(Icons.equalizer_rounded, size: 18),
                label: const Text('5-Band Hardware Equalizer'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Library Backup', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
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

        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Privacy & Taste History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pause Listening History', style: TextStyle(fontSize: 13.5)),
                value: c.pauseHistory,
                onChanged: c.setPauseHistory,
              ),
              OutlinedButton.icon(
                onPressed: c.history.isEmpty
                    ? null
                    : () {
                        c.resetPersonalization();
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Recommendation history cleared.')));
                      },
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset Taste & History'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        FrostedCard(
          radius: 16,
          padding: const EdgeInsets.all(14),
          child: Text(
            'Audio Status: ${c.youtubeFullSearchEnabled ? "Full-length official in-app playback ACTIVE" : "Official 30s HQ studio previews ACTIVE"}\n\n'
            '• Catalog: Official Apple Marketing RSS & iTunes Search (100% original Bollywood, Hollywood, International, K-Pop & Indian regional tracks + 600×600 HD covers).\n'
            '• No unofficial scraping, pirated downloads, or link pasting.\n'
            '• Full-length in-app streaming unlocks automatically when YOUTUBE_API_KEY is configured on the SONORA server.',
            style: const TextStyle(color: SonoraColors.textMuted, fontSize: 11.4, height: 1.48),
          ),
        ),
      ],
    );
  }
}
