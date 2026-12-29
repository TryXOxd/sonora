import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import 'track_row.dart';

class OrbitRingPainter extends CustomPainter {
  final double progress;
  OrbitRingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    final bgPaint = Paint()
      ..color = const Color(0x22F4F0E8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..shader = const LinearGradient(colors: [SonoraColors.crimson, SonoraColors.textIvory])
          .createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant OrbitRingPainter oldDelegate) => oldDelegate.progress != progress;
}

class OrbitPlayerSheet extends StatefulWidget {
  final SonoraController controller;
  final int initialTab;
  const OrbitPlayerSheet({super.key, required this.controller, this.initialTab = 0});

  @override
  State<OrbitPlayerSheet> createState() => _OrbitPlayerSheetState();
}

class _OrbitPlayerSheetState extends State<OrbitPlayerSheet> {
  late int _tab; // 0 Orbit, 1 Lyrics, 2 Queue, 3 Assistant
  final _promptCtrl = TextEditingController();
  bool _aiBusy = false;
  Map<String, dynamic>? _aiReply;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 3);
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final p = _promptCtrl.text.trim();
    if (p.isEmpty || _aiBusy) return;
    setState(() => _aiBusy = true);
    final res = await widget.controller.askAssistant(p);
    if (mounted) {
      setState(() {
        _aiReply = res;
        _aiBusy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final track = c.currentTrack;
        if (track == null) return const SizedBox.shrink();
        final progress = c.positionMs / c.durationMs;
        final isLiked = c.likedIds.contains(track.id);

        return Container(
          height: MediaQuery.of(context).size.height * 0.90,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.4, -0.7),
              radius: 1.2,
              colors: [Color(0xFF1F1218), SonoraColors.bgVoid],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: SonoraColors.borderStrong)),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0x33F4F0E8), borderRadius: BorderRadius.circular(9))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: ['Orbit', 'Lyrics', 'Queue', 'Assistant'].asMap().entries.map((e) {
                              final active = _tab == e.key;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(e.value, style: const TextStyle(fontSize: 12)),
                                  selected: active,
                                  selectedColor: SonoraColors.crimsonSoft,
                                  backgroundColor: SonoraColors.bgSurface,
                                  onSelected: (_) => setState(() => _tab = e.key),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: SonoraColors.textSand),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _tab == 0
                      ? _buildOrbit(c, track, progress, isLiked)
                      : _tab == 1
                          ? _buildLyrics(c, track)
                          : _tab == 2
                              ? _buildQueue(c)
                              : _buildAssistant(c),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOrbit(SonoraController c, SonoraTrack track, double progress, bool isLiked) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      children: [
        Center(
          child: SizedBox(
            width: 248,
            height: 248,
            child: CustomPaint(
              painter: OrbitRingPainter(progress),
              child: Center(
                child: TrackCover(track: track, size: 196, radius: 98),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(track.title, textAlign: TextAlign.center, style: displayFont(size: 32)),
        const SizedBox(height: 4),
        Text('${track.artist} · ${track.album}', textAlign: TextAlign.center, style: const TextStyle(color: SonoraColors.textSand, fontSize: 13.5)),
        const SizedBox(height: 6),
        Text(
          track.isYouTube ? 'Official YouTube Player · Adaptive bitrate' : '${track.musicalKey} · ${track.bpm} BPM · Bundled Studio Audio',
          textAlign: TextAlign.center,
          style: monoFont(size: 10.5, color: SonoraColors.textMuted),
        ),
        if (c.errorMessage != null) ...[
          const SizedBox(height: 10),
          Text(c.errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFF3BCC2), fontSize: 12)),
        ],
        const SizedBox(height: 16),
        Slider(
          value: c.positionMs.toDouble().clamp(0, c.durationMs.toDouble()),
          min: 0,
          max: c.durationMs.toDouble(),
          onChanged: (v) => c.seekTo(v.round()),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(formatMs(c.positionMs), style: monoFont(size: 11)),
            Text(formatMs(c.durationMs), style: monoFont(size: 11)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: Icon(Icons.shuffle_rounded, color: c.shuffle ? SonoraColors.crimsonHover : SonoraColors.textSand),
              onPressed: c.toggleShuffle,
            ),
            IconButton(icon: const Icon(Icons.skip_previous_rounded, size: 32), onPressed: c.prevTrack),
            InkWell(
              onTap: c.togglePlay,
              borderRadius: BorderRadius.circular(99),
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(color: SonoraColors.textIvory, shape: BoxShape.circle),
                child: Icon(
                  c.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: SonoraColors.bgVoid,
                  size: 34,
                ),
              ),
            ),
            IconButton(icon: const Icon(Icons.skip_next_rounded, size: 32), onPressed: c.nextTrack),
            IconButton(
              icon: Icon(
                c.repeat == SonoraRepeatMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                color: c.repeat == SonoraRepeatMode.off ? SonoraColors.textSand : SonoraColors.crimsonHover,
              ),
              onPressed: c.cycleRepeat,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => c.toggleLike(track.id),
              icon: Icon(isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: isLiked ? SonoraColors.crimsonHover : SonoraColors.textSand, size: 18),
              label: Text(isLiked ? 'Liked' : 'Like', style: const TextStyle(color: SonoraColors.textIvory)),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () {
                c.addBookmark(track, 'Orbit pin @ ${formatMs(c.positionMs)}');
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Moment bookmarked')));
              },
              icon: const Icon(Icons.bookmark_add_outlined, size: 18, color: SonoraColors.amber),
              label: const Text('Pin Moment', style: TextStyle(color: SonoraColors.textIvory)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text('Playback Speed & Volume', style: TextStyle(fontSize: 12, color: SonoraColors.textMuted)),
        Row(
          children: [
            const Icon(Icons.speed_rounded, size: 16, color: SonoraColors.textMuted),
            Expanded(
              child: Slider(value: c.speed, min: 0.5, max: 2.0, divisions: 6, onChanged: c.setSpeed),
            ),
            Text('${c.speed.toStringAsFixed(2)}x', style: monoFont(size: 11)),
          ],
        ),
        Row(
          children: [
            const Icon(Icons.volume_up_rounded, size: 16, color: SonoraColors.textMuted),
            Expanded(child: Slider(value: c.volume, min: 0, max: 1, onChanged: c.setVolume)),
            Text('${(c.volume * 100).round()}%', style: monoFont(size: 11)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(label: Text(c.loopA == null ? 'Set A' : 'A ${formatMs(c.loopA!)}'), onPressed: c.setLoopA),
            ActionChip(label: Text(c.loopB == null ? 'Set B' : 'B ${formatMs(c.loopB!)}'), onPressed: c.setLoopB),
            if (c.loopA != null || c.loopB != null) ActionChip(label: const Text('Clear A-B'), onPressed: c.clearLoop),
            ActionChip(label: const Text('Sleep 15m'), onPressed: () => c.setSleepTimer(15)),
            ActionChip(label: const Text('Sleep 30m'), onPressed: () => c.setSleepTimer(30)),
            if (c.sleepEndsAt != null) ActionChip(label: const Text('Cancel Sleep'), onPressed: () => c.setSleepTimer(null)),
          ],
        ),
      ],
    );
  }

  Widget _buildLyrics(SonoraController c, SonoraTrack track) {
    if (track.lyrics.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No licensed synchronized lyrics are attached to this track. SONORA never scrapes unauthorized lyric websites. Use Pin Moment or Music Journal for notes!',
          style: TextStyle(color: SonoraColors.textMuted, height: 1.5),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: track.lyrics.length,
      itemBuilder: (_, i) {
        final line = track.lyrics[i];
        final next = i + 1 < track.lyrics.length ? track.lyrics[i + 1] : null;
        final active = c.positionMs >= line.startMs && (next == null || c.positionMs < next.startMs);
        return InkWell(
          onTap: () => c.seekTo(line.startMs),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 44, child: Text(formatMs(line.startMs), style: monoFont(size: 10.5))),
                Expanded(
                  child: Text(
                    line.text,
                    style: displayFont(size: active ? 25 : 20, color: active ? SonoraColors.textIvory : SonoraColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQueue(SonoraController c) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      itemCount: c.queue.length,
      onReorder: c.reorderQueue,
      itemBuilder: (_, i) {
        final t = c.queue[i];
        return ListTile(
          key: ValueKey('${t.id}-$i'),
          leading: TrackCover(track: t, size: 42, radius: 8),
          title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
          subtitle: Text(t.artist, style: const TextStyle(fontSize: 11.5, color: SonoraColors.textMuted)),
          onTap: () => c.playTrack(t),
          trailing: IconButton(
            icon: const Icon(Icons.close_rounded, size: 18, color: SonoraColors.textMuted),
            onPressed: () => c.removeFromQueue(i),
          ),
        );
      },
    );
  }

  Widget _buildAssistant(SonoraController c) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Grounded Music Assistant', style: displayFont(size: 26)),
        const SizedBox(height: 4),
        Text(
          'Mode: ${c.assistantMode == 'llm' ? 'AI Provider' : 'Rule Engine'} · Only returns real tracks from your SONORA catalog.',
          style: const TextStyle(color: SonoraColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: ['Rainy night baarish', 'Subah calm acoustic', 'Dark cinematic night', 'Deep bass pulse']
              .map((q) => ActionChip(label: Text(q, style: const TextStyle(fontSize: 11.5)), onPressed: () => _promptCtrl.text = q))
              .toList(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _promptCtrl,
                decoration: const InputDecoration(hintText: 'Describe a mood or moment…'),
                onSubmitted: (_) => _ask(),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _aiBusy ? null : _ask,
              style: FilledButton.styleFrom(backgroundColor: SonoraColors.crimson, padding: const EdgeInsets.all(14)),
              child: _aiBusy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: SonoraColors.textIvory))
                  : const Icon(Icons.send_rounded, size: 18),
            ),
          ],
        ),
        if (_aiReply != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SonoraColors.bgAbyss,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SonoraColors.borderHairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_aiReply!['message'] as String? ?? '', style: const TextStyle(fontSize: 13.5)),
                const SizedBox(height: 10),
                ...((_aiReply!['picks'] as List<dynamic>? ?? []).map((p) {
                  final map = p as Map<String, dynamic>;
                  final tid = map['trackId'] as String?;
                  final found = c.tracks.where((t) => t.id == tid).firstOrNull;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.play_arrow_rounded, color: SonoraColors.crimsonHover),
                    title: Text(map['title'] as String? ?? '', style: const TextStyle(fontSize: 13)),
                    subtitle: Text(map['reason'] as String? ?? '', style: const TextStyle(fontSize: 11, color: SonoraColors.textMuted)),
                    onTap: found != null ? () => c.playTrack(found) : null,
                  );
                })),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
