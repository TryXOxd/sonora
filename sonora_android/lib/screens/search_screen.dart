import 'package:flutter/material.dart';
import '../data/catalog.dart';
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

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final hits = searchCatalogFuzzy(c.tracks, _query);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      children: [
        Text('SMART SEARCH & STREAM', style: monoFont(size: 10, color: SonoraColors.intelIris, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text('Find Any Sound', style: displayFont(size: 32)),
        const SizedBox(height: 12),

        YouTubeImporterCard(controller: c),
        const SizedBox(height: 18),

        Text('Search On-Device Library', style: monoFont(size: 10.5, color: SonoraColors.textSand)),
        const SizedBox(height: 8),
        TextField(
          controller: _queryCtrl,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Try "baarish", "raat", "subah", "ambient", "nocturn"…',
            prefixIcon: const Icon(Icons.search_rounded, color: SonoraColors.textMuted),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18, color: SonoraColors.textMuted),
                    onPressed: () {
                      _queryCtrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: ['Baarish', 'Raat', 'Subah', 'Shaanti', 'Cinematic', 'Electronic']
              .map((chip) => ActionChip(
                    label: Text(chip, style: const TextStyle(fontSize: 11.5)),
                    backgroundColor: SonoraColors.bgSurface,
                    onPressed: () {
                      _queryCtrl.text = chip;
                      setState(() => _query = chip);
                    },
                  ))
              .toList(),
        ),
        const SizedBox(height: 14),
        Text(
          _query.trim().isEmpty
              ? 'ALL LIBRARY TRACKS (${hits.length})'
              : '${hits.length} MATCH${hits.length == 1 ? '' : 'ES'} FOR "${_query.trim().toUpperCase()}"',
          style: monoFont(size: 10, color: SonoraColors.textMuted, letterSpacing: 0.9),
        ),
        const SizedBox(height: 8),
        if (hits.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: SonoraColors.bgAbyss,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SonoraColors.borderHairline),
            ),
            child: const Text(
              'No matching track in your local library. Paste any YouTube / YouTube Music song URL in the loader above to stream it immediately!',
              style: TextStyle(color: SonoraColors.textMuted, fontSize: 12.8, height: 1.45),
            ),
          )
        else
          ...hits.map((t) => TrackRowWidget(track: t, controller: c, contextQueue: hits)),
      ],
    );
  }
}
