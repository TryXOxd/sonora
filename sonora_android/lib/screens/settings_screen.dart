import 'package:flutter/material.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/glass_widgets.dart';

const List<(String, String)> kPreferredLangOptions = [
  ('hindi', 'Bollywood / Hindi'),
  ('english', 'Hollywood / English'),
  ('punjabi', 'Punjabi'),
  ('tamil', 'Tamil'),
  ('telugu', 'Telugu'),
  ('malayalam', 'Malayalam'),
  ('kannada', 'Kannada'),
  ('bengali', 'Bengali'),
  ('marathi', 'Marathi'),
  ('haryanvi', 'Haryanvi'),
  ('bhojpuri', 'Bhojpuri'),
  ('gujarati', 'Gujarati'),
  ('kpop', 'K-Pop'),
];

class SettingsScreen extends StatefulWidget {
  final SonoraController controller;
  final void Function({int initialTab}) onOpenOrbit;

  const SettingsScreen({
    super.key,
    required this.controller,
    required this.onOpenOrbit,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _keyCtrl = TextEditingController();
  bool _obscure = true;
  bool _verifying = false;
  String? _keyStatus;
  bool _keyIsError = false;

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyAndSave() async {
    final val = _keyCtrl.text.trim();
    if (val.isEmpty) return;
    setState(() {
      _verifying = true;
      _keyStatus = null;
    });
    final err = await widget.controller.saveAndVerifyYouTubeKey(val);
    if (!mounted) return;
    setState(() {
      _verifying = false;
      if (err == null) {
        _keyIsError = false;
        _keyStatus = 'Verified! Full-length original songs are now LIVE inside SONORA.';
        _keyCtrl.clear();
      } else {
        _keyIsError = true;
        _keyStatus = err;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final preset = c.preset;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
      children: [
        const Text('Settings', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: SonoraColors.textIvory)),
        const SizedBox(height: 14),

        // 1. BYOK Full-Length Official YouTube Playback Card (ZERO server permissions, ZERO billing!)
        GlassSurface(
          radius: 20,
          blur: 20,
          opacity: 0.14,
          border: Border.all(
            color: c.fullModeActive ? const Color(0x882E8A8B) : preset.accentHover.withValues(alpha: 0.55),
            width: 1.0,
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    c.fullModeActive ? Icons.verified_rounded : Icons.bolt_rounded,
                    color: c.fullModeActive ? const Color(0xFF9BE0E1) : preset.accentHover,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      c.fullModeActive ? 'Full-Length Songs Active' : 'Unlock Full-Length Songs',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                c.hasUserApiKey
                    ? 'Personal key saved on this phone (${c.userApiKeyMasked}). Every original song auto-plays full length via the official YouTube player with smart multi-upload fallback & 7-day caching.'
                    : 'Paste your free Google Cloud YouTube Data API v3 key once here (stored ONLY on your phone — zero server permissions). In Console: 1) Enable "YouTube Data API v3" in Library, 2) Set Application restrictions → None, 3) API restrictions → YouTube Data API v3.',
                style: const TextStyle(fontSize: 11.7, color: SonoraColors.textSand, height: 1.42),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _keyCtrl,
                obscureText: _obscure,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: c.hasUserApiKey ? 'Replace YouTube API Key…' : 'Paste YouTube Data API v3 key (AIza…)',
                  prefixIcon: const Icon(Icons.key_rounded, size: 18, color: SonoraColors.textMuted),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded, size: 18, color: SonoraColors.textMuted),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _verifying ? null : _verifyAndSave,
                      style: FilledButton.styleFrom(
                        backgroundColor: preset.accent,
                        foregroundColor: SonoraColors.textIvory,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      child: _verifying
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: SonoraColors.textIvory))
                          : const Text('Verify & Save Key', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  if (c.hasUserApiKey) ...[
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () async {
                        await c.clearYouTubeKey();
                        setState(() {
                          _keyIsError = false;
                          _keyStatus = 'Key & cache cleared from device.';
                        });
                      },
                      child: const Text('Clear'),
                    ),
                  ],
                ],
              ),
              if (_keyStatus != null) ...[
                const SizedBox(height: 8),
                Text(
                  _keyStatus!,
                  style: TextStyle(
                    fontSize: 11.8,
                    color: _keyIsError ? const Color(0xFFF3BCC2) : const Color(0xFF9BE0E1),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. App Version & Refresh Rate Readout
        FrostedCard(
          radius: 16,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.asset('assets/images/sonora_logo.jpg', width: 42, height: 42, fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SONORA v2.4.1', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    Text('Display unlocked: ${c.refreshRateHz.round()} Hz (max 165 Hz)', style: const TextStyle(fontSize: 11.4, color: Color(0xFF9BE0E1))),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Manage Music Taste & Recommendations
        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Music Taste & Languages', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Select what you love — shapes "Made for You" and Same-Vibe Auto Queue.', style: TextStyle(fontSize: 11.5, color: SonoraColors.textMuted)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: kPreferredLangOptions.map((opt) {
                  final active = c.preferredLanguages.contains(opt.$1);
                  return FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(opt.$2, style: const TextStyle(fontSize: 11.4)),
                    selected: active,
                    selectedColor: preset.soft,
                    onSelected: (_) => c.togglePreferredLanguage(opt.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Smart Same-Vibe Auto Queue', style: TextStyle(fontSize: 13.5)),
                subtitle: const Text('Auto-build randomized matching Up Next playlist after every song', style: TextStyle(fontSize: 11.2, color: SonoraColors.textMuted)),
                value: c.autoVibeQueue,
                onChanged: c.setAutoVibeQueue,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Theme & Glow Accent
        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Theme & Glow', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.accent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? SonoraColors.textIvory : Colors.white.withValues(alpha: 0.16),
                          width: active ? 2.5 : 1,
                        ),
                      ),
                      child: active
                          ? Icon(Icons.check_rounded, size: 19, color: p.accent.computeLuminance() > 0.65 ? Colors.black : Colors.white)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pure AMOLED Black', style: TextStyle(fontSize: 13.5)),
                value: c.amoledBlack,
                onChanged: c.setAmoledBlack,
              ),
              const SizedBox(height: 4),
              FilledButton.icon(
                onPressed: () => widget.onOpenOrbit(initialTab: 2),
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

        // 5. Backup & Privacy
        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Backup & Privacy', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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
      ],
    );
  }
}
