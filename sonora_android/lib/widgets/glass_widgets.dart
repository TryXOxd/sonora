import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/sonora_theme.dart';

/// Slow-drifting GPU-friendly ambient aurora glow sitting behind frosted-glass chrome.
/// Wrapped in a RepaintBoundary so scrolling lists stay locked at 120-160 FPS.
class AuroraAmbientBackdrop extends StatefulWidget {
  final Color accent;
  final Color secondary;
  final bool amoled;
  final Widget child;

  const AuroraAmbientBackdrop({
    super.key,
    required this.accent,
    this.secondary = const Color(0xFF2E8A8B),
    this.amoled = false,
    required this.child,
  });

  @override
  State<AuroraAmbientBackdrop> createState() => _AuroraAmbientBackdropState();
}

class _AuroraAmbientBackdropState extends State<AuroraAmbientBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.amoled ? Colors.black : const Color(0xFF06060A);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: base),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) {
              final t = _ctrl.value * 2 * math.pi;
              final a1 = Alignment(-0.75 + math.sin(t) * 0.25, -0.78 + math.cos(t * 0.7) * 0.16);
              final a2 = Alignment(0.78 + math.cos(t * 0.8) * 0.22, -0.15 + math.sin(t * 0.6) * 0.24);
              final a3 = Alignment(-0.2 + math.sin(t * 0.5) * 0.35, 0.82 + math.cos(t) * 0.12);
              final opacityBoost = widget.amoled ? 0.18 : 0.28;
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: a1,
                    radius: 0.95,
                    colors: [widget.accent.withValues(alpha: opacityBoost), Colors.transparent],
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: a2,
                      radius: 0.88,
                      colors: [widget.secondary.withValues(alpha: opacityBoost * 0.85), Colors.transparent],
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: a3,
                        radius: 0.85,
                        colors: [const Color(0xFF7C5CFF).withValues(alpha: opacityBoost * 0.55), Colors.transparent],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// True frosted-glass surface with backdrop blur, subtle inner sheen, and luminous hairline border.
/// Use on floating chrome (nav pill, mini player, Now Playing, hero cards) for locked 120-160 FPS.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final double radius;
  final double blur;
  final double opacity;
  final EdgeInsetsGeometry? padding;
  final Color? tint;
  final Border? border;

  const GlassSurface({
    super.key,
    required this.child,
    this.radius = 20,
    this.blur = 18,
    this.opacity = 0.10,
    this.padding,
    this.tint,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final baseTint = tint ?? Colors.white;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                baseTint.withValues(alpha: opacity + 0.05),
                baseTint.withValues(alpha: opacity * 0.55),
              ],
            ),
            border: border ??
                Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 0.9,
                ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Fast, blur-free translucent card for scrolling rows & carousels so 120-160Hz
/// scrolling never drops frames even on mid-range Android GPUs.
class FrostedCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final Color? color;

  const FrostedCard({
    super.key,
    required this.child,
    this.radius = 18,
    this.padding,
    this.borderColor,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (color ?? Colors.white).withValues(alpha: 0.09),
            (color ?? Colors.white).withValues(alpha: 0.035),
          ],
        ),
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.11),
          width: 0.85,
        ),
      ),
      child: child,
    );
  }
}

/// Tactile spring-scale tap animation for cards, icons, and pills.
class BouncyPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  const BouncyPressable({super.key, required this.child, this.onTap, this.scale = 0.96});

  @override
  State<BouncyPressable> createState() => _BouncyPressableState();
}

class _BouncyPressableState extends State<BouncyPressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1.0,
        duration: Duration(milliseconds: _down ? 90 : 180),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Compact dancing harmonic bars displayed next to the active track.
class EqualizerBars extends StatefulWidget {
  final bool playing;
  final Color color;
  final double height;

  const EqualizerBars({super.key, required this.playing, required this.color, this.height = 14});

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    if (widget.playing) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.playing && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          final p = _ctrl.value * 2 * math.pi;
          final h1 = widget.playing ? (0.35 + 0.65 * (0.5 + 0.5 * math.sin(p))) : 0.30;
          final h2 = widget.playing ? (0.35 + 0.65 * (0.5 + 0.5 * math.sin(p + 1.8))) : 0.55;
          final h3 = widget.playing ? (0.35 + 0.65 * (0.5 + 0.5 * math.sin(p + 3.4))) : 0.25;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _bar(h1),
              _bar(h2),
              _bar(h3),
            ],
          );
        },
      ),
    );
  }

  Widget _bar(double factor) => Container(
        width: 3,
        height: math.max(3, widget.height * factor),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(3),
        ),
      );
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? tag;
  final Color? tagColor;

  const SectionHeader({super.key, required this.title, this.tag, this.tagColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text(title, style: displayFont(size: 25))),
        if (tag != null)
          Text(
            tag!,
            style: monoFont(size: 9.2, color: tagColor ?? SonoraColors.textMuted, letterSpacing: 1.0),
          ),
      ],
    );
  }
}
