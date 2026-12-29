import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';

class YouTubeImporterCard extends StatefulWidget {
  final SonoraController controller;
  const YouTubeImporterCard({super.key, required this.controller});

  @override
  State<YouTubeImporterCard> createState() => _YouTubeImporterCardState();
}

class _YouTubeImporterCardState extends State<YouTubeImporterCard> {
  final _input = TextEditingController();
  bool _busy = false;
  String? _error;
  List<SonoraTrack> _results = [];

  Future<void> _submit() async {
    final val = _input.text.trim();
    if (val.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _results = [];
    });
    try {
      if (extractYouTubeId(val) != null) {
        final track = await widget.controller.resolveYouTubeLink(val);
        _input.clear();
        widget.controller.addImportedAndPlay(track);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Playing "${track.title}" via official YouTube player')),
          );
        }
      } else {
        final hits = await widget.controller.searchYouTube(val);
        setState(() => _results = hits);
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUrl = extractYouTubeId(_input.text) != null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.09),
            Colors.white.withValues(alpha: 0.035),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.13), width: 0.85),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.play_circle_outline_rounded, color: Color(0xFFE07A85), size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Official YouTube Stream Loader', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: widget.controller.youtubeSearchEnabled ? SonoraColors.tealSoft : SonoraColors.amberSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  widget.controller.youtubeSearchEnabled ? 'SEARCH LIVE' : 'LINK READY',
                  style: monoFont(
                    size: 9.2,
                    color: widget.controller.youtubeSearchEnabled ? const Color(0xFF9BE0E1) : const Color(0xFFECC19D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Paste any YouTube / YouTube Music song link or 11-char ID to stream legally in adaptive quality — zero uploads needed.',
            style: TextStyle(color: SonoraColors.textMuted, fontSize: 12.2, height: 1.4),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    hintText: 'Paste YouTube URL / Video ID…',
                    prefixIcon: Icon(Icons.link_rounded, size: 18, color: SonoraColors.textMuted),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _busy ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: SonoraColors.crimson,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: SonoraColors.textIvory))
                    : Text(isUrl ? 'Play' : 'Go', style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0x22D95360),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0x55D95360)),
              ),
              child: Text(_error!, style: const TextStyle(color: Color(0xFFF3BCC2), fontSize: 12)),
            ),
          ],
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._results.map((t) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(
                      t.coverPath,
                      width: 52,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(
                        'assets/images/nocturne_hero.jpg',
                        width: 52,
                        height: 36,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                  subtitle: Text('${t.artist} · ${formatMs(t.durationMs)}', style: const TextStyle(fontSize: 11, color: SonoraColors.textMuted)),
                  trailing: IconButton(
                    icon: const Icon(Icons.play_arrow_rounded, color: SonoraColors.textIvory),
                    onPressed: () => widget.controller.addImportedAndPlay(t, queueList: _results),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }
}
