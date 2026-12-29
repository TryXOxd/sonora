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
    final img = track.isNetworkCover
        ? Image.network(
            track.coverPath,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Image.asset(
              'assets/images/nocturne_hero.jpg',
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          )
        : Image.asset(track.coverPath, width: size, height: size, fit: BoxFit.cover);
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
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

  @override
  Widget build(BuildContext context) {
    final isCurrent = controller.currentTrack?.id == track.id;
    final isLiked = controller.likedIds.contains(track.id);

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
          color: isCurrent ? SonoraColors.crimsonSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: const Border(bottom: BorderSide(color: Color(0x0CF4F0E8))),
        ),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                TrackCover(track: track, size: 48, radius: 9),
                if (isCurrent)
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0x8807070A),
                      borderRadius: BorderRadius.circular(9),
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
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: SonoraColors.textIvory),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    showReason && track.reason != null ? '${track.artist} · ${track.reason}' : '${track.artist} · ${track.mood}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: SonoraColors.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _MiniBadge(
                        label: track.isYouTube ? 'YOUTUBE' : 'STUDIO',
                        color: track.isYouTube ? SonoraColors.crimsonSoft : SonoraColors.tealSoft,
                        textColor: track.isYouTube ? const Color(0xFFF4BCC3) : const Color(0xFF9BE0E1),
                      ),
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
              icon: Icon(isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 20),
              color: isLiked ? SonoraColors.crimsonHover : SonoraColors.textSand,
              onPressed: () => controller.toggleLike(track.id),
            ),
            IconButton(
              icon: const Icon(Icons.playlist_add_rounded, size: 21),
              color: SonoraColors.textSand,
              onPressed: () {
                controller.addToQueue(track);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Queued "${track.title}"'),
                    backgroundColor: SonoraColors.bgSurface,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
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
      child: Text(label, style: monoFont(size: 9.2, color: textColor, letterSpacing: 0.7)),
    );
  }
}
