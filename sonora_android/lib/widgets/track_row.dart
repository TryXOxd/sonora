import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import 'glass_widgets.dart';

class TrackCover extends StatelessWidget {
  final SonoraTrack track;
  final double size;
  final double radius;
  const TrackCover({super.key, required this.track, this.size = 48, this.radius = 10});

  @override
  Widget build(BuildContext context) {
    final px = (size * 2.5).round().clamp(96, 640);
    final fallback = Image.asset(
      'assets/images/nocturne_hero.jpg',
      width: size,
      height: size,
      cacheWidth: px,
      fit: BoxFit.cover,
    );
    final img = track.isNetworkCover
        ? Image.network(
            track.coverPath,
            width: size,
            height: size,
            cacheWidth: px,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
          )
        : Image.asset(
            track.coverPath,
            width: size,
            height: size,
            cacheWidth: px,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
          );
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

void showAddToPlaylistSheet(BuildContext context, SonoraController controller, SonoraTrack track) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(10),
      child: GlassSurface(
        radius: 26,
        blur: 24,
        opacity: 0.14,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add to Playlist', style: displayFont(size: 24)),
            const SizedBox(height: 4),
            Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: SonoraColors.textMuted, fontSize: 12.5)),
            const SizedBox(height: 12),
            if (controller.playlists.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No playlists yet — create one below!', style: TextStyle(color: SonoraColors.textSand)),
              )
            else
              ...controller.playlists.map(
                (pl) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.queue_music_rounded, color: SonoraColors.textIvory),
                  title: Text(pl.title),
                  subtitle: Text('${pl.trackIds.length} tracks', style: const TextStyle(fontSize: 11.5, color: SonoraColors.textMuted)),
                  onTap: () {
                    controller.addTrackToPlaylist(pl.id, track.id);
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Added to "${pl.title}"')));
                  },
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                final ctrl = TextEditingController();
                Navigator.of(ctx).pop();
                showDialog<void>(
                  context: context,
                  builder: (dCtx) => AlertDialog(
                    backgroundColor: const Color(0xFF171722),
                    title: Text('New Playlist', style: displayFont(size: 22)),
                    content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Playlist title')),
                    actions: [
                      TextButton(onPressed: () => Navigator.of(dCtx).pop(), child: const Text('Cancel')),
                      FilledButton(
                        onPressed: () {
                          if (ctrl.text.trim().isNotEmpty) {
                            controller.createPlaylist(ctrl.text, '', initialTrackIds: [track.id]);
                          }
                          Navigator.of(dCtx).pop();
                        },
                        child: const Text('Create & Add'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create New Playlist'),
            ),
          ],
        ),
      ),
    ),
  );
}

class TrackRowWidget extends StatelessWidget {
  final SonoraTrack track;
  final SonoraController controller;
  final List<SonoraTrack>? contextQueue;
  final bool showReason;

  const TrackRowWidget({
    super.key,
    required this.track,
    required this.controller,
    this.contextQueue,
    this.showReason = false,
  });

  Color _badgeColor() {
    switch (track.sourceType) {
      case SonoraSourceType.audiusStream:
        return SonoraColors.intelIris;
      case SonoraSourceType.localFile:
        return SonoraColors.amber;
      case SonoraSourceType.youtubeEmbed:
        return SonoraColors.crimsonHover;
      case SonoraSourceType.direct:
        return SonoraColors.teal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCurrent = controller.currentTrack?.id == track.id;
    final isLiked = controller.likedIds.contains(track.id);
    final isDownloaded = controller.downloads.isDownloaded(track.id);
    final isDownloading = controller.downloads.isDownloading(track.id);
    final dlProg = controller.downloads.activeProgress[track.id] ?? 0;
    final preset = controller.preset;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: BouncyPressable(
        scale: 0.98,
        onTap: () {
          if (isCurrent) {
            controller.togglePlay();
          } else {
            controller.playTrack(track, contextQueue: contextQueue);
          }
        },
        child: FrostedCard(
          radius: 15,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          color: isCurrent ? preset.accent : Colors.white,
          borderColor: isCurrent ? preset.accentHover.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.09),
          child: Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  TrackCover(track: track, size: 50, radius: 11),
                  if (isCurrent)
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.52),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: EqualizerBars(playing: controller.isPlaying, color: SonoraColors.textIvory),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.8,
                        fontWeight: FontWeight.w600,
                        color: isCurrent ? preset.accentHover : SonoraColors.textIvory,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      showReason && track.reason != null ? '${track.artist} · ${track.reason}' : '${track.artist} · ${track.genre}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.6, color: SonoraColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: _badgeColor().withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            isDownloaded ? 'SAVED' : track.sourceLabel,
                            style: monoFont(size: 8.6, color: isDownloaded ? const Color(0xFF9BE0E1) : _badgeColor(), letterSpacing: 0.7),
                          ),
                        ),
                        if (track.isDownloadable && !isDownloaded) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: SonoraColors.tealSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text('FREE DL', style: monoFont(size: 8.2, color: const Color(0xFF9BE0E1))),
                          ),
                        ],
                        const SizedBox(width: 6),
                        Text(
                          track.isYouTube ? 'Adaptive' : formatMs(track.durationMs),
                          style: monoFont(size: 10.0, color: SonoraColors.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isDownloading)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(value: dlProg, strokeWidth: 2.2, color: preset.accentHover),
                  ),
                )
              else if (track.isDownloadable || isDownloaded)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: isDownloaded ? 'Saved offline' : 'Download offline',
                  icon: Icon(
                    isDownloaded ? Icons.offline_pin_rounded : Icons.download_rounded,
                    size: 19,
                    color: isDownloaded ? const Color(0xFF9BE0E1) : SonoraColors.textSand,
                  ),
                  onPressed: isDownloaded ? null : () => controller.downloadTrack(track),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 19),
                color: isLiked ? preset.accentHover : SonoraColors.textSand,
                onPressed: () => controller.toggleLike(track.id),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, size: 19, color: SonoraColors.textSand),
                color: const Color(0xFF1A1A26),
                onSelected: (v) {
                  if (v == 'next') {
                    controller.playNextInQueue(track);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Playing "${track.title}" next')));
                  } else if (v == 'queue') {
                    controller.addToQueue(track);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Queued "${track.title}"')));
                  } else if (v == 'playlist') {
                    showAddToPlaylistSheet(context, controller, track);
                  } else if (v == 'download') {
                    controller.downloadTrack(track);
                  } else if (v == 'share') {
                    controller.shareTrack(track);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'next', child: Text('Play next')),
                  const PopupMenuItem(value: 'queue', child: Text('Add to queue')),
                  const PopupMenuItem(value: 'playlist', child: Text('Add to playlist')),
                  if (!isDownloaded) const PopupMenuItem(value: 'download', child: Text('Download offline')),
                  const PopupMenuItem(value: 'share', child: Text('Share')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
