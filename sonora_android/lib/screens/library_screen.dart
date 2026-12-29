import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/download_manager.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/track_row.dart';

class LibraryScreen extends StatefulWidget {
  final SonoraController controller;
  const LibraryScreen({super.key, required this.controller});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0; // 0 Downloads, 1 Local, 2 Playlists, 3 Liked, 4 History

  void _showCreatePlaylistDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool includeCurrent = widget.controller.currentTrack != null;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF171722),
          title: Text('New Playlist', style: displayFont(size: 24)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'Playlist title')),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, decoration: const InputDecoration(hintText: 'Short note')),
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

  void _openPlaylistDetail(SonoraPlaylist pl) {
    final byId = {for (final t in widget.controller.tracks) t.id: t};
    final items = pl.trackIds.map((id) => byId[id]).whereType<SonoraTrack>().toList();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(10),
        child: GlassSurface(
          radius: 26,
          blur: 24,
          opacity: 0.14,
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
                        widget.controller.playPlaylistOrder(items, 0);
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
                  child: Text('No tracks yet. Tap the menu on any song to add it here.', style: TextStyle(color: SonoraColors.textMuted)),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      children: [
        Text('MY LIBRARY', style: monoFont(size: 10, color: SonoraColors.amber, letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text('Offline & Playlists', style: displayFont(size: 32)),
        const SizedBox(height: 12),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: ['Downloads', 'Local Files', 'Playlists', 'Liked', 'History'].asMap().entries.map((e) {
              final active = _tab == e.key;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(e.value, style: const TextStyle(fontSize: 12)),
                  selected: active,
                  selectedColor: Colors.white.withValues(alpha: 0.22),
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  side: BorderSide(color: active ? Colors.white.withValues(alpha: 0.35) : Colors.white.withValues(alpha: 0.10)),
                  onSelected: (_) => setState(() => _tab = e.key),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _tab == 0
              ? _buildDownloads(c)
              : _tab == 1
                  ? _buildLocal(c)
                  : _tab == 2
                      ? _buildPlaylists(c)
                      : _tab == 3
                          ? _buildLiked(c)
                          : _buildHistory(c),
        ),
      ],
    );
  }

  Widget _buildDownloads(SonoraController c) {
    final active = c.downloads.activeProgress;
    final saved = c.downloads.downloads;
    final totalBytes = saved.fold<int>(0, (acc, r) => acc + r.fileBytes);

    return Column(
      key: const ValueKey('lib-downloads'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FrostedCard(
          radius: 16,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.offline_pin_rounded, color: Color(0xFF9BE0E1), size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${saved.length} Track${saved.length == 1 ? '' : 's'} Saved Offline', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    Text(
                      totalBytes > 0 ? '${formatBytes(totalBytes)} on device' : 'Copyrighted original songs require label licensing to download. Import phone MP3/FLAC files in Local Files!',
                      style: const TextStyle(fontSize: 11.4, color: SonoraColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (active.isNotEmpty) ...[
          const SizedBox(height: 12),
          const SectionHeader(title: 'Downloading', tag: 'ACTIVE'),
          const SizedBox(height: 6),
          ...active.entries.map((entry) {
            final tr = c.tracks.where((t) => t.id == entry.key).firstOrNull;
            return FrostedCard(
              radius: 14,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(tr?.title ?? entry.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      ),
                      Text('${(entry.value * 100).round()}%', style: monoFont(size: 10.5, color: c.preset.accentHover)),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => c.downloads.cancelDownload(entry.key),
                      ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(value: entry.value, minHeight: 5, color: c.preset.accentHover, backgroundColor: Colors.white.withValues(alpha: 0.12)),
                  ),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 14),
        if (saved.isEmpty && active.isEmpty)
          const _EmptyBox(text: 'Offline downloads are disabled for copyrighted original studio releases.\n\nUse the "Local Files" tab to play your own MP3 / M4A / FLAC / WAV songs completely offline!')
        else
          ...saved.map((rec) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: FrostedCard(
                  radius: 15,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      TrackCover(track: rec.track, size: 48, radius: 10),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () => c.playTrack(rec.track),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(rec.track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.8, fontWeight: FontWeight.w600)),
                              Text('${rec.track.artist} · ${formatBytes(rec.fileBytes)}', style: const TextStyle(fontSize: 11.4, color: SonoraColors.textMuted)),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.play_arrow_rounded, color: SonoraColors.textIvory),
                        onPressed: () => c.playTrack(rec.track),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 19, color: SonoraColors.textMuted),
                        onPressed: () => c.downloads.deleteDownload(rec.track.id),
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildLocal(SonoraController c) {
    return Column(
      key: const ValueKey('lib-local'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () async {
            final added = await c.importLocalAudioFiles();
            if (mounted && added > 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Added $added song${added == 1 ? '' : 's'} from phone')),
              );
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: c.preset.accent,
            foregroundColor: SonoraColors.textIvory,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.folder_open_rounded),
          label: const Text('Import Phone Songs (MP3 / M4A / FLAC / WAV)'),
        ),
        const SizedBox(height: 12),
        if (c.localTracks.isEmpty)
          const _EmptyBox(text: 'Tap above to import your local MP3/M4A/FLAC/WAV files from phone storage.')
        else
          ...c.localTracks.map(
            (t) => Dismissible(
              key: ValueKey(t.id),
              direction: DismissDirection.endToStart,
              onDismissed: (_) => c.removeLocalTrack(t.id),
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 16),
                color: const Color(0x44D95360),
                child: const Icon(Icons.delete_outline_rounded, color: SonoraColors.textIvory),
              ),
              child: TrackRowWidget(track: t, controller: c),
            ),
          ),
      ],
    );
  }

  Widget _buildPlaylists(SonoraController c) {
    return Column(
      key: const ValueKey('lib-playlists'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _showCreatePlaylistDialog,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  foregroundColor: SonoraColors.textIvory,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('New Playlist'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(tooltip: 'Export Backup', onPressed: () => c.exportLibraryBackup(), icon: const Icon(Icons.upload_file_rounded)),
            IconButton.outlined(
              tooltip: 'Restore Backup',
              onPressed: () async {
                final msg = await c.importLibraryBackup();
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
              },
              icon: const Icon(Icons.download_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (c.playlists.isEmpty)
          const _EmptyBox(text: 'No playlists yet. Create one above or restore a JSON backup!')
        else
          ...c.playlists.map((pl) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: FrostedCard(
                  radius: 15,
                  padding: const EdgeInsets.all(13),
                  child: InkWell(
                    onTap: () => _openPlaylistDetail(pl),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [c.preset.soft, SonoraColors.tealSoft]),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.queue_music_rounded, color: SonoraColors.textIvory),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(pl.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                              Text('${pl.trackIds.length} track${pl.trackIds.length == 1 ? '' : 's'}', style: const TextStyle(color: SonoraColors.textMuted, fontSize: 12)),
                            ],
                          ),
                        ),
                        if (c.currentTrack != null)
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline_rounded, size: 20, color: SonoraColors.teal),
                            onPressed: () => c.addTrackToPlaylist(pl.id, c.currentTrack!.id),
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 20, color: SonoraColors.textMuted),
                          onPressed: () => c.deletePlaylist(pl.id),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildLiked(SonoraController c) {
    final liked = c.tracks.where((t) => c.likedIds.contains(t.id)).toList();
    if (liked.isEmpty) {
      return const _EmptyBox(key: ValueKey('lib-liked-empty'), text: 'Tap the heart on any song to save it here.');
    }
    return Column(
      key: const ValueKey('lib-liked'),
      children: liked.map((t) => TrackRowWidget(track: t, controller: c)).toList(),
    );
  }

  Widget _buildHistory(SonoraController c) {
    final byId = {for (final t in c.tracks) t.id: t};
    return Column(
      key: const ValueKey('lib-history'),
      children: [
        if (c.history.isEmpty)
          const _EmptyBox(text: 'Start playing music — SONORA quietly learns your vibe for better Up Next suggestions.')
        else
          ...c.history.take(50).map((h) {
            final found = byId[h.trackId];
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: FrostedCard(
                radius: 13,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(h.skipped ? Icons.skip_next_rounded : Icons.history_rounded, color: SonoraColors.textMuted, size: 19),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(h.trackTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.4, fontWeight: FontWeight.w500)),
                          Text('${h.artist} · ${formatMs(h.msPlayed)}', style: const TextStyle(fontSize: 11.2, color: SonoraColors.textMuted)),
                        ],
                      ),
                    ),
                    if (found != null)
                      IconButton(icon: const Icon(Icons.play_arrow_rounded, color: SonoraColors.textIvory), onPressed: () => c.playTrack(found)),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _EmptyBox extends StatelessWidget {
  final String text;
  const _EmptyBox({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return FrostedCard(
      radius: 16,
      padding: const EdgeInsets.all(22),
      child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: SonoraColors.textMuted, fontSize: 12.8, height: 1.45)),
    );
  }
}
