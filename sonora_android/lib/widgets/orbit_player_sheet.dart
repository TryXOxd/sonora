import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import 'track_row.dart';

class OrbitRingPainter extends CustomPainter {
  final double progress;
  final Color accent;
  OrbitRingPainter(this.progress, this.accent);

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
      ..shader = LinearGradient(colors: [accent, SonoraColors.textIvory])
          .createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.6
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
  bool shouldRepaint(covariant OrbitRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.accent != accent;
}

class OrbitPlayerSheet extends StatefulWidget {
  final SonoraController controller;
  final int initialTab;
  const OrbitPlayerSheet({super.key, required this.controller, this.initialTab = 0});

  @override
  State<OrbitPlayerSheet> createState() => _OrbitPlayerSheetState();
}

class _OrbitPlayerSheetState extends State<OrbitPlayerSheet> {
  late int _tab; // 0 Player, 1 EQ, 2 Lyrics, 3 Queue, 4 Assistant
  final _promptCtrl = TextEditingController();
  bool _aiBusy = false;
  Map<String, dynamic>? _aiReply;

  String? _lastCoverKey;
  Color _dynamicTint = const Color(0xFF281620);

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 4);
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateDynamicPalette(SonoraTrack track) async {
    final key = '${track.isNetworkCover}-${track.coverPath}';
    if (key == _lastCoverKey) return;
    _lastCoverKey = key;
    try {
      final ImageProvider provider = track.isNetworkCover
          ? NetworkImage(track.coverPath)
          : AssetImage(track.coverPath);
      final scheme = await ColorScheme.fromImageProvider(
        provider: provider,
        brightness: Brightness.dark,
      );
      if (mounted) {
        setState(() {
          _dynamicTint = Color.lerp(scheme.primary, Colors.black, 0.58) ?? const Color(0xFF281620);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _dynamicTint = Color.lerp(widget.controller.preset.accent, Colors.black, 0.65)!);
      }
    }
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
        _updateDynamicPalette(track);
        final progress = c.positionMs / c.durationMs;
        final isLiked = c.likedIds.contains(track.id);
        final accent = c.preset.accentHover;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          height: MediaQuery.of(context).size.height * 0.92,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.52, 1.0],
              colors: [_dynamicTint, const Color(0xFF0B0B10), c.amoledBlack ? Colors.black : SonoraColors.bgVoid],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: const Border(top: BorderSide(color: SonoraColors.borderStrong)),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0x44F4F0E8), borderRadius: BorderRadius.circular(9))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 10, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: ['Player', 'EQ', 'Lyrics', 'Queue', 'Assistant'].asMap().entries.map((e) {
                              final active = _tab == e.key;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(e.value, style: const TextStyle(fontSize: 12)),
                                  selected: active,
                                  selectedColor: c.preset.soft,
                                  backgroundColor: const Color(0x5513131B),
                                  onSelected: (_) => setState(() => _tab = e.key),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28, color: SonoraColors.textIvory),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _tab == 0
                      ? _buildPlayer(c, track, progress, isLiked, accent)
                      : _tab == 1
                          ? _buildEqualizer(c, track, accent)
                          : _tab == 2
                              ? _buildLyrics(c, track)
                              : _tab == 3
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

  Widget _buildPlayer(SonoraController c, SonoraTrack track, double progress, bool isLiked, Color accent) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
      children: [
        Center(
          child: SizedBox(
            width: 248,
            height: 248,
            child: CustomPaint(
              painter: OrbitRingPainter(progress, accent),
              child: Center(
                child: TrackCover(track: track, size: 196, radius: 98),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 40,
          child: track.title.length > 22
              ? Marquee(
                  text: track.title,
                  style: displayFont(size: 31),
                  scrollAxis: Axis.horizontal,
                  blankSpace: 48,
                  velocity: 28,
                  pauseAfterRound: const Duration(seconds: 2),
                )
              : Text(track.title, textAlign: TextAlign.center, style: displayFont(size: 31)),
        ),
        const SizedBox(height: 4),
        Text(
          '${track.artist} · ${track.album}',
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: SonoraColors.textSand, fontSize: 13.5),
        ),
        const SizedBox(height: 6),
        Text(
          '${track.sourceLabel} · ${track.isYouTube ? 'Adaptive bitrate · Visible player' : 'Background & Lock-Screen Ready · 5-Band EQ'}',
          textAlign: TextAlign.center,
          style: monoFont(size: 10, color: SonoraColors.textMuted),
        ),
        if (c.errorMessage != null) ...[
          const SizedBox(height: 10),
          Text(c.errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFF3BCC2), fontSize: 12)),
        ],
        const SizedBox(height: 14),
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
            if (c.isBuffering) Text('BUFFERING…', style: monoFont(size: 9.5, color: accent)),
            Text(formatMs(c.durationMs), style: monoFont(size: 11)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: Icon(Icons.shuffle_rounded, color: c.shuffle ? accent : SonoraColors.textSand),
              onPressed: c.toggleShuffle,
            ),
            IconButton(icon: const Icon(Icons.skip_previous_rounded, size: 34), onPressed: c.prevTrack),
            InkWell(
              onTap: c.togglePlay,
              borderRadius: BorderRadius.circular(99),
              child: Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(color: SonoraColors.textIvory, shape: BoxShape.circle),
                child: Icon(
                  c.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: SonoraColors.bgVoid,
                  size: 36,
                ),
              ),
            ),
            IconButton(icon: const Icon(Icons.skip_next_rounded, size: 34), onPressed: c.nextTrack),
            IconButton(
              icon: Icon(
                c.repeat == SonoraRepeatMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                color: c.repeat == SonoraRepeatMode.off ? SonoraColors.textSand : accent,
              ),
              onPressed: c.cycleRepeat,
            ),
          ],
        ),
        const SizedBox(height: 14),
        // BlackHole quick action row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Like',
              onPressed: () => c.toggleLike(track.id),
              icon: Icon(isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: isLiked ? accent : SonoraColors.textSand),
            ),
            IconButton(
              tooltip: 'Add to playlist',
              onPressed: () => showAddToPlaylistSheet(context, c, track),
              icon: const Icon(Icons.playlist_add_rounded, color: SonoraColors.textSand),
            ),
            IconButton(
              tooltip: 'Pin moment',
              onPressed: () {
                c.addBookmark(track, 'Orbit pin @ ${formatMs(c.positionMs)}');
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Moment bookmarked')));
              },
              icon: const Icon(Icons.bookmark_add_outlined, color: SonoraColors.amber),
            ),
            IconButton(
              tooltip: 'Share',
              onPressed: () => c.shareTrack(track),
              icon: const Icon(Icons.share_rounded, color: SonoraColors.textSand),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.speed_rounded, size: 16, color: SonoraColors.textMuted),
            Expanded(child: Slider(value: c.speed, min: 0.5, max: 2.0, divisions: 6, onChanged: c.setSpeed)),
            SizedBox(width: 44, child: Text('${c.speed.toStringAsFixed(2)}x', style: monoFont(size: 10.5))),
          ],
        ),
        Row(
          children: [
            const Icon(Icons.volume_up_rounded, size: 16, color: SonoraColors.textMuted),
            Expanded(child: Slider(value: c.volume, min: 0, max: 1, onChanged: c.setVolume)),
            SizedBox(width: 44, child: Text('${(c.volume * 100).round()}%', style: monoFont(size: 10.5))),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(label: Text(c.loopA == null ? 'Set A' : 'A ${formatMs(c.loopA!)}'), onPressed: c.setLoopA),
            ActionChip(label: Text(c.loopB == null ? 'Set B' : 'B ${formatMs(c.loopB!)}'), onPressed: c.setLoopB),
            if (c.loopA != null || c.loopB != null) ActionChip(label: const Text('Clear A-B'), onPressed: c.clearLoop),
            ActionChip(label: const Text('Sleep 15m'), onPressed: () => c.setSleepTimer(15)),
            ActionChip(label: const Text('Sleep 30m'), onPressed: () => c.setSleepTimer(30)),
            ActionChip(label: const Text('Sleep 60m'), onPressed: () => c.setSleepTimer(60)),
            if (c.sleepEndsAt != null) ActionChip(label: const Text('Cancel Sleep'), onPressed: () => c.setSleepTimer(null)),
          ],
        ),
      ],
    );
  }

  Widget _buildEqualizer(SonoraController c, SonoraTrack track, Color accent) {
    final labels = ['60 Hz', '230 Hz', '910 Hz', '3.6 kHz', '14 kHz'];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hardware Equalizer', style: displayFont(size: 28)),
                Text('5-Band Android AudioFX', style: monoFont(size: 10, color: SonoraColors.textMuted)),
              ],
            ),
            Switch(value: c.eqEnabled, onChanged: c.setEqEnabled),
          ],
        ),
        const SizedBox(height: 8),
        if (track.isYouTube)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SonoraColors.amberSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x55C88A5B)),
            ),
            child: const Text(
              'Hardware EQ applies to Audius streams, Phone Local songs, and Studio tracks. YouTube IFrame does not allow DSP access.',
              style: TextStyle(color: Color(0xFFF2CAA6), fontSize: 12, height: 1.4),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kEqPresets
              .map((p) => ChoiceChip(
                    label: Text(p.label, style: const TextStyle(fontSize: 12)),
                    selected: c.eqPresetId == p.id,
                    selectedColor: c.preset.soft,
                    onSelected: (_) => c.applyEqPreset(p),
                  ))
              .toList(),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
          decoration: BoxDecoration(
            color: const Color(0x880C0C12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SonoraColors.borderHairline),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(5, (i) {
              final val = c.eqNormalized[i];
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${((val - 0.5) * 24).round() >= 0 ? '+' : ''}${((val - 0.5) * 24).round()}dB', style: monoFont(size: 9.5, color: accent)),
                  SizedBox(
                    height: 170,
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: Slider(
                        value: val,
                        min: 0,
                        max: 1,
                        onChanged: (v) => c.setEqBandGain(i, v),
                      ),
                    ),
                  ),
                  Text(labels[i], style: monoFont(size: 9.5, color: SonoraColors.textSand)),
                ],
              );
            }),
          ),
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
        final isCurr = c.currentTrack?.id == t.id;
        return ListTile(
          key: ValueKey('${t.id}-$i'),
          tileColor: isCurr ? c.preset.soft : Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          leading: TrackCover(track: t, size: 42, radius: 8),
          title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
          subtitle: Text('${t.artist} · ${t.sourceLabel}', style: const TextStyle(fontSize: 11.2, color: SonoraColors.textMuted)),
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
          children: ['Rainy night baarish', 'Subah calm acoustic', 'Electronic energy', 'Nocturne ambient']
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
              style: FilledButton.styleFrom(backgroundColor: c.preset.accent, padding: const EdgeInsets.all(14)),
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
                    leading: Icon(Icons.play_arrow_rounded, color: c.preset.accentHover),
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
