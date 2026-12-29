import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import 'glass_widgets.dart';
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
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8;
    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..shader = LinearGradient(colors: [accent, SonoraColors.textIvory])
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

class _OrbitPlayerSheetState extends State<OrbitPlayerSheet> with SingleTickerProviderStateMixin {
  late int _tab; // 0 Player, 1 Up Next, 2 EQ, 3 Lyrics
  late final AnimationController _spinCtrl;
  String? _lastCoverKey;
  Color _dynamicTint = const Color(0xFF281620);

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 3);
    _spinCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 26));
    if (widget.controller.isPlaying) _spinCtrl.repeat();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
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
          _dynamicTint = Color.lerp(scheme.primary, Colors.black, 0.52) ?? const Color(0xFF281620);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _dynamicTint = Color.lerp(widget.controller.preset.accent, Colors.black, 0.62)!);
      }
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

        if (c.isPlaying && !_spinCtrl.isAnimating) {
          _spinCtrl.repeat();
        } else if (!c.isPlaying && _spinCtrl.isAnimating) {
          _spinCtrl.stop();
        }

        final isLiked = c.likedIds.contains(track.id);
        final accent = c.preset.accentHover;

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.93,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      track.isNetworkCover
                          ? Image.network(track.coverPath, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Image.asset('assets/images/sonora_logo.jpg', fit: BoxFit.cover))
                          : Image.asset(track.coverPath, fit: BoxFit.cover),
                      BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 48, sigmaY: 48),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 450),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.55, 1.0],
                              colors: [
                                _dynamicTint.withValues(alpha: 0.72),
                                const Color(0xCC09090F),
                                (c.amoledBlack ? Colors.black : const Color(0xFF06060A)).withValues(alpha: 0.97),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(width: 44, height: 4, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(9))),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 10, 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: ['Player', 'Up Next', 'EQ', 'Lyrics'].asMap().entries.map((e) {
                                    final active = _tab == e.key;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ChoiceChip(
                                        label: Text(e.value, style: const TextStyle(fontSize: 12)),
                                        selected: active,
                                        selectedColor: Colors.white.withValues(alpha: 0.22),
                                        backgroundColor: Colors.white.withValues(alpha: 0.07),
                                        side: BorderSide(color: active ? Colors.white.withValues(alpha: 0.35) : Colors.white.withValues(alpha: 0.12)),
                                        onSelected: (_) => setState(() => _tab = e.key),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30, color: SonoraColors.textIvory),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          child: _tab == 0
                              ? _buildPlayer(c, track, isLiked, accent)
                              : _tab == 1
                                  ? _buildQueue(c)
                                  : _tab == 2
                                      ? _buildEqualizer(c, track, accent)
                                      : _buildLyrics(c, track),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlayer(SonoraController c, SonoraTrack track, bool isLiked, Color accent) {
    return ListView(
      key: const ValueKey('tab-player'),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
      children: [
        Center(
          child: SizedBox(
            width: 266,
            height: 266,
            child: ValueListenableBuilder<int>(
              valueListenable: c.positionMsNotifier,
              builder: (_, posMs, child) => CustomPaint(
                painter: OrbitRingPainter(posMs / c.durationMs, accent),
                child: child,
              ),
              child: Center(
                child: RotationTransition(
                  turns: _spinCtrl,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                      boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.30), blurRadius: 36, spreadRadius: 2)],
                    ),
                    child: TrackCover(track: track, size: 208, radius: 104),
                  ),
                ),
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
                  style: displayFont(size: 32),
                  scrollAxis: Axis.horizontal,
                  blankSpace: 48,
                  velocity: 28,
                  pauseAfterRound: const Duration(seconds: 2),
                )
              : Text(track.title, textAlign: TextAlign.center, style: displayFont(size: 32)),
        ),
        const SizedBox(height: 3),
        Text(
          '${track.artist} · ${track.album}',
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: SonoraColors.textSand, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Text(
              track.isPreview
                  ? 'ORIGINAL STUDIO PREVIEW (30s HQ)'
                  : '${track.sourceLabel}${c.autoVibeQueue && !track.isYouTube ? ' · AUTO VIBE' : ''}',
              style: monoFont(size: 9.0, color: SonoraColors.textIvory, letterSpacing: 0.8),
            ),
          ),
        ),
        if (track.isPreview) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => c.openFullSongOnYouTubeMusic(track),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SonoraColors.textIvory,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.play_circle_fill_rounded, size: 18, color: Color(0xFFFF4E45)),
                  label: const Text('Full · YT Music', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => c.openFullSongOnSpotify(track),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SonoraColors.textIvory,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.graphic_eq_rounded, size: 18, color: Color(0xFF1DB954)),
                  label: const Text('Full · Spotify', style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
        ],
        if (c.errorMessage != null) ...[
          const SizedBox(height: 10),
          Text(c.errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFF3BCC2), fontSize: 12)),
        ],
        const SizedBox(height: 12),

        ValueListenableBuilder<int>(
          valueListenable: c.positionMsNotifier,
          builder: (_, posMs, __) {
            final maxDur = c.durationMs.toDouble();
            return Column(
              children: [
                Slider(
                  value: posMs.toDouble().clamp(0, maxDur),
                  min: 0,
                  max: maxDur,
                  onChanged: (v) => c.seekTo(v.round()),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(formatMs(posMs), style: monoFont(size: 11, color: SonoraColors.textSand)),
                    if (c.isBuffering) Text('BUFFERING…', style: monoFont(size: 9.5, color: accent)),
                    Text(formatMs(c.durationMs), style: monoFont(size: 11, color: SonoraColors.textSand)),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: Icon(Icons.shuffle_rounded, color: c.shuffle ? accent : SonoraColors.textSand),
              onPressed: c.toggleShuffle,
            ),
            BouncyPressable(
              onTap: c.prevTrack,
              child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.skip_previous_rounded, size: 36)),
            ),
            BouncyPressable(
              scale: 0.90,
              onTap: c.togglePlay,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: SonoraColors.textIvory,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.42), blurRadius: 24)],
                ),
                child: Icon(
                  c.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.black,
                  size: 38,
                ),
              ),
            ),
            BouncyPressable(
              onTap: c.nextTrack,
              child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.skip_next_rounded, size: 36)),
            ),
            IconButton(
              icon: Icon(
                c.repeat == SonoraRepeatMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                color: c.repeat == SonoraRepeatMode.off ? SonoraColors.textSand : accent,
              ),
              onPressed: c.cycleRepeat,
            ),
          ],
        ),
        const SizedBox(height: 16),

        FrostedCard(
          radius: 18,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: 'Like',
                onPressed: () => c.toggleLike(track.id),
                icon: Icon(isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: isLiked ? accent : SonoraColors.textIvory),
              ),
              IconButton(
                tooltip: 'Add to playlist',
                onPressed: () => showAddToPlaylistSheet(context, c, track),
                icon: const Icon(Icons.playlist_add_rounded, color: SonoraColors.textIvory),
              ),
              IconButton(
                tooltip: 'Pin moment',
                onPressed: () {
                  c.addBookmark(track, 'Pinned @ ${formatMs(c.positionMs)}');
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Moment saved')));
                },
                icon: const Icon(Icons.bookmark_add_outlined, color: SonoraColors.amber),
              ),
              IconButton(
                tooltip: 'Share',
                onPressed: () => c.shareTrack(track),
                icon: const Icon(Icons.share_rounded, color: SonoraColors.textIvory),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.volume_up_rounded, size: 16, color: SonoraColors.textMuted),
            Expanded(child: Slider(value: c.volume, min: 0, max: 1, onChanged: c.setVolume)),
            SizedBox(width: 44, child: Text('${(c.volume * 100).round()}%', style: monoFont(size: 10.5))),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            ActionChip(label: const Text('Sleep 15m'), onPressed: () => c.setSleepTimer(15)),
            ActionChip(label: const Text('Sleep 30m'), onPressed: () => c.setSleepTimer(30)),
            ActionChip(label: const Text('Sleep 60m'), onPressed: () => c.setSleepTimer(60)),
            if (c.sleepEndsAt != null) ActionChip(label: const Text('Cancel Sleep'), onPressed: () => c.setSleepTimer(null)),
          ],
        ),
      ],
    );
  }

  Widget _buildQueue(SonoraController c) {
    return Column(
      key: const ValueKey('tab-queue'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Smart Same-Vibe Queue', style: displayFont(size: 22)),
                    Text(
                      c.autoVibeQueue ? 'Auto-matching language, genre & feel' : 'Manual queue order',
                      style: const TextStyle(fontSize: 11.5, color: SonoraColors.textMuted),
                    ),
                  ],
                ),
              ),
              Switch(value: c.autoVibeQueue, onChanged: c.setAutoVibeQueue),
            ],
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            itemCount: c.queue.length,
            onReorder: c.reorderQueue,
            itemBuilder: (_, i) {
              final t = c.queue[i];
              final isCurr = c.currentTrack?.id == t.id;
              return ListTile(
                key: ValueKey('${t.id}-$i'),
                tileColor: isCurr ? Colors.white.withValues(alpha: 0.14) : Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: TrackCover(track: t, size: 44, radius: 9),
                title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  t.reason != null ? '${t.artist} · ${t.reason}' : t.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.2, color: SonoraColors.textMuted),
                ),
                onTap: () => c.playPlaylistOrder(c.queue, i),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: SonoraColors.textMuted),
                  onPressed: () => c.removeFromQueue(i),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEqualizer(SonoraController c, SonoraTrack track, Color accent) {
    final labels = ['60 Hz', '230 Hz', '910 Hz', '3.6 kHz', '14 kHz'];
    return ListView(
      key: const ValueKey('tab-eq'),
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
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kEqPresets
              .map((p) => ChoiceChip(
                    label: Text(p.label, style: const TextStyle(fontSize: 12)),
                    selected: c.eqPresetId == p.id,
                    selectedColor: Colors.white.withValues(alpha: 0.22),
                    onSelected: (_) => c.applyEqPreset(p),
                  ))
              .toList(),
        ),
        const SizedBox(height: 18),
        FrostedCard(
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(5, (i) {
              final val = c.eqNormalized[i];
              final db = ((val - 0.5) * 24).round();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${db >= 0 ? '+' : ''}${db}dB', style: monoFont(size: 9.5, color: accent)),
                  SizedBox(
                    height: 170,
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: Slider(value: val, min: 0, max: 1, onChanged: (v) => c.setEqBandGain(i, v)),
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
        key: ValueKey('tab-lyrics-empty'),
        padding: EdgeInsets.all(24),
        child: Text(
          'Licensed synchronized lyrics are not attached to this song. SONORA never scrapes unauthorized lyrics websites.',
          style: TextStyle(color: SonoraColors.textMuted, height: 1.5),
        ),
      );
    }
    return ValueListenableBuilder<int>(
      key: const ValueKey('tab-lyrics'),
      valueListenable: c.positionMsNotifier,
      builder: (_, posMs, __) => ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: track.lyrics.length,
        itemBuilder: (_, i) {
          final line = track.lyrics[i];
          final next = i + 1 < track.lyrics.length ? track.lyrics[i + 1] : null;
          final active = posMs >= line.startMs && (next == null || posMs < next.startMs);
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
      ),
    );
  }
}
