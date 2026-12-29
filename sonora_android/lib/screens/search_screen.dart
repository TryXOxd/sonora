import 'package:flutter/material.dart';
import '../models/sonora_models.dart';
import '../services/official_catalog_service.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/track_row.dart';

class SearchScreen extends StatefulWidget {
  final SonoraController controller;
  const SearchScreen({super.key, required this.controller});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _queryCtrl = TextEditingController();
  String _query = '';
  bool _loading = false;
  String? _error;
  List<SonoraTrack> _results = [];

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _search([String? override]) async {
    final q = (override ?? _queryCtrl.text).trim();
    if (q.isEmpty) return;
    if (override != null) {
      _queryCtrl.text = override;
      _query = override;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hits = await widget.controller.searchOriginalSongs(q);
      if (mounted) setState(() => _results = hits);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load original catalog search. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final preset = c.preset;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      children: [
        const Text('Search', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: SonoraColors.textIvory)),
        const SizedBox(height: 12),

        // Clean Spotify / YT Music style search bar (ZERO link pasting!)
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _queryCtrl,
                onChanged: (v) => setState(() => _query = v),
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: 'What original song or artist?',
                  prefixIcon: const Icon(Icons.search_rounded, color: SonoraColors.textIvory),
                  fillColor: Colors.white.withValues(alpha: 0.10),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18, color: SonoraColors.textSand),
                          onPressed: () {
                            _queryCtrl.clear();
                            setState(() {
                              _query = '';
                              _results = [];
                              _error = null;
                            });
                          },
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 8),
            BouncyPressable(
              onTap: _loading ? null : () => _search(),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: preset.accent,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: _loading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: SonoraColors.textIvory))
                    : const Text('Go', style: TextStyle(fontWeight: FontWeight.w700, color: SonoraColors.textIvory)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (_error != null) ...[
          FrostedCard(
            radius: 12,
            padding: const EdgeInsets.all(10),
            borderColor: const Color(0x55D95360),
            child: Text(_error!, style: const TextStyle(color: Color(0xFFF3BCC2), fontSize: 12)),
          ),
          const SizedBox(height: 12),
        ],

        if (_results.isNotEmpty) ...[
          SectionHeader(title: 'Original Matches', tag: '${_results.length} SONGS'),
          const SizedBox(height: 8),
          ..._results.map((t) => TrackRowWidget(track: t, controller: c)),
          const SizedBox(height: 18),
        ],

        // Spotify-inspired "Browse All" Regional & Global Category Tiles
        const Text('Browse all', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: SonoraColors.textIvory)),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.05,
          ),
          itemCount: kMusicCategories.length - 1, // exclude 'All'
          itemBuilder: (_, i) {
            final cat = kMusicCategories[i + 1];
            final baseColor = Color(cat.colorHex);
            return BouncyPressable(
              scale: 0.95,
              onTap: () => _search(cat.query),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      baseColor.withValues(alpha: 0.78),
                      baseColor.withValues(alpha: 0.34),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 0.8),
                ),
                alignment: Alignment.topLeft,
                child: Text(
                  cat.label,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: SonoraColors.textIvory),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
