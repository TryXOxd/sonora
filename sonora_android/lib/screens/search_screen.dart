import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/track_row.dart';
import '../widgets/youtube_importer_card.dart';

class SearchScreen extends StatefulWidget {
  final SonoraController controller;
  const SearchScreen({super.key, required this.controller});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _queryCtrl = TextEditingController();
  String _query = '';
  bool _searchingOnline = false;
  String? _onlineErr;
  List<SonoraTrack> _onlineHits = [];

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _runOnlineSearch([String? override]) async {
    final q = (override ?? _queryCtrl.text).trim();
    if (q.isEmpty) return;
    if (override != null) {
      _queryCtrl.text = override;
      _query = override;
    }
    setState(() {
      _searchingOnline = true;
      _onlineErr = null;
    });
    try {
      final hits = await widget.controller.searchAudius(q);
      if (mounted) setState(() => _onlineHits = hits);
    } catch (e) {
      if (mounted) setState(() => _onlineErr = 'Could not reach Audius search. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _searchingOnline = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final localHits = searchCatalogFuzzy(c.tracks, _query);
    final preset = c.preset;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      children: [
        Text('GLOBAL & LOCAL SEARCH', style: monoFont(size: 10, color: preset.accentHover, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text('Find Any Song', style: displayFont(size: 32)),
        const SizedBox(height: 12),

        // Unified Search Input (Live Audius + On-Device)
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _queryCtrl,
                onChanged: (v) => setState(() => _query = v),
                onSubmitted: (_) => _runOnlineSearch(),
                decoration: InputDecoration(
                  hintText: 'Search songs, artists, "lofi", "arijit", "baarish"…',
                  prefixIcon: const Icon(Icons.search_rounded, color: SonoraColors.textMuted),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18, color: SonoraColors.textMuted),
                          onPressed: () {
                            _queryCtrl.clear();
                            setState(() {
                              _query = '';
                              _onlineHits = [];
                              _onlineErr = null;
                            });
                          },
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _searchingOnline ? null : () => _runOnlineSearch(),
              style: FilledButton.styleFrom(
                backgroundColor: preset.accent,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _searchingOnline
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: SonoraColors.textIvory))
                  : const Text('Search', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: ['Lofi', 'Arijit', 'Ambient', 'Electronic', 'Acoustic', 'Piano', 'Baarish', 'Raat']
              .map((chip) => ActionChip(
                    label: Text(chip, style: const TextStyle(fontSize: 11.5)),
                    backgroundColor: preset.bgSurface,
                    onPressed: () => _runOnlineSearch(chip),
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),

        if (_onlineErr != null) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0x22D95360),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0x55D95360)),
            ),
            child: Text(_onlineErr!, style: const TextStyle(color: Color(0xFFF3BCC2), fontSize: 12)),
          ),
          const SizedBox(height: 12),
        ],

        if (_onlineHits.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Audius Open Music Results', style: displayFont(size: 22)),
              Text('${_onlineHits.length} LIVE', style: monoFont(size: 9.5, color: const Color(0xFFCBBFFF))),
            ],
          ),
          const SizedBox(height: 6),
          ..._onlineHits.map((t) => TrackRowWidget(
                track: t,
                controller: c,
                contextQueue: _onlineHits,
              )),
          const SizedBox(height: 18),
        ],

        // Official YouTube Link Loader
        YouTubeImporterCard(controller: c),
        const SizedBox(height: 18),

        // On-Device Library Filter
        Text(
          _query.trim().isEmpty
              ? 'YOUR LIBRARY & CACHED TRACKS (${localHits.length})'
              : 'LIBRARY MATCHES (${localHits.length})',
          style: monoFont(size: 10, color: SonoraColors.textMuted, letterSpacing: 0.9),
        ),
        const SizedBox(height: 8),
        if (localHits.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: preset.bgAbyss,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SonoraColors.borderHairline),
            ),
            child: const Text(
              'No local match — press Search above for Audius full-length streaming or paste any YouTube link!',
              style: TextStyle(color: SonoraColors.textMuted, fontSize: 12.6, height: 1.45),
            ),
          )
        else
          ...localHits.take(30).map((t) => TrackRowWidget(track: t, controller: c, contextQueue: localHits)),
      ],
    );
  }
}
