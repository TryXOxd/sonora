import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';

class TrackCover extends StatelessWidget {
  final SonoraTrack track;
  final double size;
  final double radius;
  const TrackCover({super.key, required this.track, this.size = 48, this.radius = 10});

  @override
  Widget build(BuildContext context) {
    final fallback = Image.asset(
      'assets/images/nocturne_hero.jpg',
      width: size,
      height: size,
      fit: BoxFit.cover,
    );
    final img = track.isNetworkCover
        ? Image.network(
            track.coverPath,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
          )
        : Image.asset(
            track.coverPath,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
          );
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

void showAddToPlaylistSheet(BuildContext context, SonoraController controller, SonoraTrack track) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: SonoraColors.bgAbyss,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => Padding(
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
                  backgroundColor: SonoraColors.bgSurface,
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

  Color _badgeBg() {
    switch (track.sourceType) {
      case SonoraSourceType.audiusStream:
        return SonoraColors.intelIrisSoft;
      case SonoraSourceType.localFile:
        return SonoraColors.amberSoft;
      case SonoraSourceType.youtubeEmbed:
        return SonoraColors.crimsonSoft;
      case SonoraSourceType.direct:
        return SonoraColors.tealSoft;
    }
  }

  Color _badgeFg() {
    switch (track.sourceType) {
      case SonoraSourceType.audiusStream:
        return const Color(0xFFCBBFFF);
      case SonoraSourceType.localFile:
        return const Color(0xFFF2CAA6);
      case SonoraSourceType.youtubeEmbed:
        return const Color(0xFFF4BCC3);
      case SonoraSourceType.direct:
        return const Color(0xFF9BE0E1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCurrent = controller.currentTrack?.id == track.id;
    final isLiked = controller.likedIds.contains(track.id);
    final preset = controller.preset;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        if (isCurrent) {
          controller.togglePlay();
        } else {
          controller.playTrack(track, contextQueue: contextQueue);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isCurrent ? preset.soft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: const Border(bottom: BorderSide(color: Color(0x0CF4F0E8))),
        ),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                TrackCover(track: track, size: 50, radius: 10),
                if (isCurrent)
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: const Color(0x8807070A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      controller.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: SonoraColors.textIvory,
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
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isCurrent ? preset.accentHover : SonoraColors.textIvory,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    showReason && track.reason != null ? '${track.artist} · ${track.reason}' : '${track.artist} · ${track.genre}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: SonoraColors.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _MiniBadge(label: track.sourceLabel, color: _badgeBg(), textColor: _badgeFg()),
                      const SizedBox(width: 6),
                      Text(
                        track.isYouTube ? 'Adaptive' : formatMs(track.durationMs),
                        style: monoFont(size: 10.5, color: SonoraColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 19),
              color: isLiked ? preset.accentHover : SonoraColors.textSand,
              onPressed: () => controller.toggleLike(track.id),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 20, color: SonoraColors.textSand),
              color: SonoraColors.bgSurface,
              onSelected: (v) {
                if (v == 'next') {
                  controller.playNextInQueue(track);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Playing "${track.title}" next')));
                } else if (v == 'queue') {
                  controller.addToQueue(track);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Queued "${track.title}"')));
                } else if (v == 'playlist') {
                  showAddToPlaylistSheet(context, controller, track);
                } else if (v == 'share') {
                  controller.shareTrack(track);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'next', child: Text('Play next')),
                PopupMenuItem(value: 'queue', child: Text('Add to queue')),
                PopupMenuItem(value: 'playlist', child: Text('Add to playlist')),
                PopupMenuItem(value: 'share', child: Text('Share')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  const _MiniBadge({required this.label, required this.color, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: monoFont(size: 9.0, color: textColor, letterSpacing: 0.7)),
    );
  }
}
