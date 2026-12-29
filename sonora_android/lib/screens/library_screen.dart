import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/track_row.dart';

class LibraryScreen extends StatefulWidget {
  final SonoraController controller;
  const LibraryScreen({super.key, required this.controller});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0; // 0 Local, 1 Playlists, 2 Liked, 3 History, 4 Bookmarks, 5 Journal

  void _showCreatePlaylistDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool includeCurrent = widget.controller.currentTrack != null;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: SonoraColors.bgSurface,
          title: Text('New Playlist', style: displayFont(size: 24)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'Playlist title')),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, decoration: const InputDecoration(hintText: 'Short note / mood')),
              if (widget.controller.currentTrack != null) ...[
                const SizedBox(height: 8),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: includeCurrent,
                  onChanged: (v) => setLocal(() => includeCurrent = v ?? false),
                  title: Text('Include "${widget.controller.currentTrack!.title}"', style: const TextStyle(fontSize: 12.5)),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;
                final seed = includeCurrent && widget.controller.currentTrack != null
                    ? [widget.controller.currentTrack!.id]
                    : <String>[];
                widget.controller.createPlaylist(title, descCtrl.text, initialTrackIds: seed);
                Navigator.of(ctx).pop();
              },
              style: FilledButton.styleFrom(backgroundColor: widget.controller.preset.accent),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showJournalDialog() {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String mood = kMoods.first;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: SonoraColors.bgSurface,
          title: Text('New Journal Entry', style: displayFont(size: 24)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'Title')),
                const SizedBox(height: 10),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(hintText: 'Write what this music reminds you of…'),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kMoods
                      .map((m) => ChoiceChip(
                            label: Text(m, style: const TextStyle(fontSize: 11)),
                            selected: mood == m,
                            onSelected: (_) => setLocal(() => mood = m),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                widget.controller.addJournal(titleCtrl.text, bodyCtrl.text, mood);
                Navigator.of(ctx).pop();
              },
              style: FilledButton.styleFrom(backgroundColor: widget.controller.preset.accent),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openPlaylistDetail(SonoraPlaylist pl) {
    final byId = {for (final t in widget.controller.tracks) t.id: t};
    final items = pl.trackIds.map((id) => byId[id]).whereType<SonoraTrack>().toList();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: SonoraColors.bgAbyss,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(pl.title, style: displayFont(size: 26))),
                if (items.isNotEmpty)
                  FilledButton.icon(
                    onPressed: () {
                      widget.controller.playTrack(items.first, contextQueue: items);
                      Navigator.of(ctx).pop();
                    },
                    style: FilledButton.styleFrom(backgroundColor: widget.controller.preset.accent),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Play'),
                  ),
              ],
            ),
            if (pl.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(pl.description, style: const TextStyle(color: SonoraColors.textMuted, fontSize: 12.5)),
            ],
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No tracks yet. Tap "+" on any song menu to add it here.', style: TextStyle(color: SonoraColors.textMuted)),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: items.map((t) => TrackRowWidget(track: t, controller: widget.controller, contextQueue: items)).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      children: [
        Text('MY MUSIC', style: monoFont(size: 10, color: SonoraColors.amber, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text('Your Library', style: displayFont(size: 32)),
        const SizedBox(height: 12),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Local Files', 'Playlists', 'Liked', 'History', 'Bookmarks', 'Journal'].asMap().entries.map((e) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(e.value, style: const TextStyle(fontSize: 12)),
                  selected: _tab == e.key,
                  selectedColor: c.preset.soft,
                  backgroundColor: c.preset.bgSurface,
                  onSelected: (_) => setState(() => _tab = e.key),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        if (_tab == 0) _buildLocal(c),
        if (_tab == 1) _buildPlaylists(c),
        if (_tab == 2) _buildLiked(c),
        if (_tab == 3) _buildHistory(c),
        if (_tab == 4) _buildBookmarks(c),
        if (_tab == 5) _buildJournal(c),
      ],
    );
  }

  Widget _buildLocal(SonoraController c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () async {
            final added = await c.importLocalAudioFiles();
            if (mounted && added > 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Added $added local song${added == 1 ? '' : 's'} to My Music')),
              );
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: c.preset.accent,
            foregroundColor: SonoraColors.textIvory,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: const Icon(Icons.folder_open_rounded),
          label: const Text('Import Songs from Phone (MP3 / M4A / FLAC / WAV)'),
        ),
        const SizedBox(height: 6),
        const Text(
          'Uses Android scoped storage — zero broad storage permission required. Supports background lock-screen playback & 5-band Equalizer.',
          style: TextStyle(color: SonoraColors.textMuted, fontSize: 11.4, height: 1.4),
        ),
        const SizedBox(height: 12),
        if (c.localTracks.isEmpty)
          const _EmptyBox(text: 'No phone audio files added yet. Tap the button above to import MP3/FLAC/M4A songs from your device!')
        else
          ...c.localTracks.map(
            (t) => Dismissible(
              key: ValueKey(t.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 16),
                color: const Color(0x44D95360),
                child: const Icon(Icons.delete_outline_rounded, color: SonoraColors.textIvory),
              ),
              onDismissed: (_) => c.removeLocalTrack(t.id),
              child: TrackRowWidget(track: t, controller: c, contextQueue: c.localTracks),
            ),
          ),
      ],
    );
  }

  Widget _buildPlaylists(SonoraController c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _showCreatePlaylistDialog,
                style: FilledButton.styleFrom(
                  backgroundColor: c.preset.bgSurface,
                  foregroundColor: SonoraColors.textIvory,
                  side: const BorderSide(color: SonoraColors.borderStrong),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('New Playlist'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Export JSON Backup',
              onPressed: () => c.exportLibraryBackup(),
              icon: const Icon(Icons.upload_file_rounded),
            ),
            IconButton.outlined(
              tooltip: 'Restore JSON Backup',
              onPressed: () async {
                final msg = await c.importLibraryBackup();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                }
              },
              icon: const Icon(Icons.download_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (c.playlists.isEmpty)
          const _EmptyBox(text: 'No playlists yet. Create one above or restore a SONORA JSON backup!')
        else
          ...c.playlists.map((pl) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.preset.bgAbyss,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SonoraColors.borderHairline),
              ),
              child: InkWell(
                onTap: () => _openPlaylistDetail(pl),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [c.preset.soft, SonoraColors.tealSoft]),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.queue_music_rounded, color: SonoraColors.textIvory),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pl.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                          Text(
                            '${pl.trackIds.length} track${pl.trackIds.length == 1 ? '' : 's'}${pl.description.isNotEmpty ? ' · ${pl.description}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: SonoraColors.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (c.currentTrack != null)
                      IconButton(
                        tooltip: 'Add current track',
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 20, color: SonoraColors.teal),
                        onPressed: () {
                          c.addTrackToPlaylist(pl.id, c.currentTrack!.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Added "${c.currentTrack!.title}" to ${pl.title}')),
                          );
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20, color: SonoraColors.textMuted),
                      onPressed: () => c.deletePlaylist(pl.id),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildLiked(SonoraController c) {
    final liked = c.tracks.where((t) => c.likedIds.contains(t.id)).toList();
    if (liked.isEmpty) {
      return const _EmptyBox(text: 'Tap the heart on any Audius, Local, Studio, or YouTube song to keep it here.');
    }
    return Column(children: liked.map((t) => TrackRowWidget(track: t, controller: c, contextQueue: liked)).toList());
  }

  Widget _buildHistory(SonoraController c) {
    final byId = {for (final t in c.tracks) t.id: t};
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Pause Listening History', style: TextStyle(fontSize: 14)),
          subtitle: const Text('Stored strictly on this device', style: TextStyle(fontSize: 11.5, color: SonoraColors.textMuted)),
          value: c.pauseHistory,
          onChanged: c.setPauseHistory,
        ),
        const Divider(color: SonoraColors.borderHairline),
        if (c.history.isEmpty)
          const _EmptyBox(text: 'Listen to any track for a few seconds to build your timeline.')
        else
          ...c.history.map((h) {
            final found = byId[h.trackId];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history_rounded, color: SonoraColors.textMuted),
              title: Text(h.trackTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
              subtitle: Text('${h.artist} · ${formatMs(h.msPlayed)} · ${h.mood}', style: const TextStyle(fontSize: 11.5, color: SonoraColors.textMuted)),
              trailing: found != null
                  ? IconButton(
                      icon: const Icon(Icons.play_arrow_rounded, color: SonoraColors.textIvory),
                      onPressed: () => c.playTrack(found),
                    )
                  : null,
            );
          }),
      ],
    );
  }

  Widget _buildBookmarks(SonoraController c) {
    final byId = {for (final t in c.tracks) t.id: t};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.currentTrack != null)
          FilledButton.icon(
            onPressed: () {
              c.addBookmark(c.currentTrack!, 'Pinned at ${formatMs(c.positionMs)}');
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Moment pinned!')));
            },
            style: FilledButton.styleFrom(
              backgroundColor: c.preset.bgSurface,
              foregroundColor: SonoraColors.amber,
              side: const BorderSide(color: Color(0x44C88A5B)),
            ),
            icon: const Icon(Icons.bookmark_add_outlined, size: 18),
            label: Text('Pin "${c.currentTrack!.title}" @ ${formatMs(c.positionMs)}'),
          ),
        const SizedBox(height: 12),
        if (c.bookmarks.isEmpty)
          const _EmptyBox(text: 'No timestamp bookmarks yet. Pin a favorite bridge, drop, or lyric moment.')
        else
          ...c.bookmarks.map((b) {
            final found = byId[b.trackId];
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: c.preset.bgAbyss,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SonoraColors.borderHairline),
              ),
              child: ListTile(
                onTap: found != null ? () => c.playTrack(found, startMs: b.positionMs) : null,
                leading: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: SonoraColors.amberSoft, borderRadius: BorderRadius.circular(8)),
                  child: Text(formatMs(b.positionMs), style: monoFont(size: 11, color: SonoraColors.amber)),
                ),
                title: Text(b.trackTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
                subtitle: Text(b.label, style: const TextStyle(fontSize: 11.5, color: SonoraColors.textMuted)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: SonoraColors.textMuted),
                  onPressed: () => c.deleteBookmark(b.id),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildJournal(SonoraController c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: _showJournalDialog,
          style: FilledButton.styleFrom(
            backgroundColor: c.preset.bgSurface,
            foregroundColor: SonoraColors.textIvory,
            side: const BorderSide(color: SonoraColors.borderStrong),
          ),
          icon: const Icon(Icons.edit_note_rounded),
          label: const Text('Write Journal Entry'),
        ),
        const SizedBox(height: 12),
        if (c.journals.isEmpty)
          const _EmptyBox(text: 'Keep quiet memories linked to tracks you listened to.')
        else
          ...c.journals.map((j) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.preset.bgAbyss,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SonoraColors.borderHairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(j.title, style: displayFont(size: 21))),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: SonoraColors.textMuted),
                          onPressed: () => c.deleteJournal(j.id),
                        ),
                      ],
                    ),
                    Text('${j.entryDate} · ${j.moodTag}${j.trackTitle != null ? ' · ${j.trackTitle}' : ''}', style: monoFont(size: 10, color: SonoraColors.amber)),
                    if (j.body.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(j.body, style: const TextStyle(color: SonoraColors.textSand, fontSize: 13, height: 1.45)),
                    ],
                  ],
                ),
              )),
      ],
    );
  }
}

class _EmptyBox extends StatelessWidget {
  final String text;
  const _EmptyBox({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: SonoraColors.bgAbyss,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SonoraColors.borderHairline),
      ),
      child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: SonoraColors.textMuted, fontSize: 12.8, height: 1.45)),
    );
  }
}
