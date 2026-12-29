import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/glass_widgets.dart';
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
  bool _freeOnly = false;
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
      final hits = await widget.controller.searchAudius(q, freeDownloadsOnly: _freeOnly);
      if (mounted) setState(() => _onlineHits = hits);
    } catch (_) {
      if (mounted) setState(() => _onlineErr = 'Could not reach Audius search. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _searchingOnline = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final localHits = searchCatalogFuzzy(c.tracks, _query)
        .where((t) => !_freeOnly || t.isDownloadable || c.downloads.isDownloaded(t.id))
        .toList();
    final preset = c.preset;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      children: [
        Text('SEARCH & STREAM', style: monoFont(size: 10, color: preset.accentHover, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text('Find Any Song', style: displayFont(size: 32)),
        const SizedBox(height: 12),

        // Frosted search bar
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _queryCtrl,
                onChanged: (v) => setState(() => _query = v),
                onSubmitted: (_) => _runOnlineSearch(),
                decoration: InputDecoration(
                  hintText: 'Arijit, Bollywood, Punjabi, Pop, Lo-Fi…',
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
            BouncyPressable(
              onTap: _searchingOnline ? null : () => _runOnlineSearch(),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: preset.accent,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: _searchingOnline
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: SonoraColors.textIvory))
                    : const Text('Go', style: TextStyle(fontWeight: FontWeight.w700, color: SonoraColors.textIvory)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            FilterChip(
              visualDensity: VisualDensity.compact,
              label: const Text('Free Downloads Only', style: TextStyle(fontSize: 11.5)),
              selected: _freeOnly,
              selectedColor: SonoraColors.tealSoft,
              onSelected: (v) {
                setState(() => _freeOnly = v);
                if (_query.trim().isNotEmpty) _runOnlineSearch();
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: ['Arijit Singh', 'Bollywood', 'Punjabi', 'Hindi Lofi', 'English Pop', 'Hip-Hop', 'Remix', 'Acoustic']
              .map((chip) => ActionChip(
                    label: Text(chip, style: const TextStyle(fontSize: 11.5)),
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                    onPressed: () => _runOnlineSearch(chip),
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),

        if (_onlineErr != null) ...[
          FrostedCard(
            radius: 12,
            padding: const EdgeInsets.all(10),
            borderColor: const Color(0x55D95360),
            child: Text(_onlineErr!, style: const TextStyle(color: Color(0xFFF3BCC2), fontSize: 12)),
          ),
          const SizedBox(height: 12),
        ],

        if (_onlineHits.isNotEmpty) ...[
          SectionHeader(title: 'Audius Live Results', tag: '${_onlineHits.length} SONGS', tagColor: SonoraColors.intelIris),
          const SizedBox(height: 8),
          ..._onlineHits.map((t) => TrackRowWidget(track: t, controller: c)),
          const SizedBox(height: 18),
        ],

        YouTubeImporterCard(controller: c),
        const SizedBox(height: 18),

        SectionHeader(
          title: _query.trim().isEmpty ? 'Library & Cached' : 'Library Matches',
          tag: '${localHits.length} TRACKS',
        ),
        const SizedBox(height: 8),
        if (localHits.isEmpty)
          const FrostedCard(
            radius: 14,
            padding: EdgeInsets.all(20),
            child: Text(
              'No local match — press Go for live Audius Hindi/English search or paste a YouTube link!',
              style: TextStyle(color: SonoraColors.textMuted, fontSize: 12.6, height: 1.45),
            ),
          )
        else
          ...localHits.take(30).map((t) => TrackRowWidget(track: t, controller: c)),
      ],
    );
  }
}
