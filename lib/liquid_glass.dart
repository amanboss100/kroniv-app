import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class KronivPalette {
  static const bgDeep = Color(0xFF060A11);
  static const cyan = Color(0xFF00E5FF);
  static const green = Color(0xFF00FF94);
  static const violet = Color(0xFF8B5CF6);
  static const amber = Color(0xFFFFB800);
  static const coral = Color(0xFFFF4D6D);
  static const textPrimary = Color(0xFFF3F8FF);
  static const textMuted = Color(0xFF94A9C7);
}

/// Continuously drifting aurora plasma behind real frosted liquid glass.
class LiquidAuroraBackground extends StatefulWidget {
  final Widget child;
  const LiquidAuroraBackground({super.key, required this.child});

  @override
  State<LiquidAuroraBackground> createState() => _LiquidAuroraBackgroundState();
}

class _LiquidAuroraBackgroundState extends State<LiquidAuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = _ctrl.value * 2 * math.pi;
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: KronivPalette.bgDeep),
            CustomPaint(painter: _AuroraPainter(t)),
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: const SizedBox.expand(),
            ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final double t;
  _AuroraPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    void blob(Offset c, double r, Color color) {
      final p = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, p);
    }

    blob(
      Offset(
        size.width * (0.82 + 0.12 * math.sin(t)),
        size.height * (0.14 + 0.08 * math.cos(t * 0.9)),
      ),
      size.width * 0.62,
      KronivPalette.cyan.withValues(alpha: 0.28),
    );
    blob(
      Offset(
        size.width * (0.14 + 0.12 * math.cos(t * 0.8)),
        size.height * (0.54 + 0.10 * math.sin(t * 1.1)),
      ),
      size.width * 0.58,
      KronivPalette.green.withValues(alpha: 0.22),
    );
    blob(
      Offset(
        size.width * (0.72 + 0.14 * math.sin(t * 0.7)),
        size.height * (0.86 + 0.07 * math.cos(t)),
      ),
      size.width * 0.56,
      KronivPalette.violet.withValues(alpha: 0.26),
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) => oldDelegate.t != t;
}

/// Real Liquid Crystal Glass card with backdrop blur and specular rim border.
class LiquidGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color accent;
  final double radius;
  final VoidCallback? onTap;

  const LiquidGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.accent = KronivPalette.cyan,
    this.radius = 24,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final inner = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.12),
                Colors.white.withValues(alpha: 0.04),
                accent.withValues(alpha: 0.06),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );

    if (onTap == null) return inner;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap!();
      },
      child: inner,
    );
  }
}

/// Interactive bouncy liquid glass button with press scale + haptic feedback.
class LiquidButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  const LiquidButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color = KronivPalette.cyan,
    this.filled = false,
  });

  @override
  State<LiquidButton> createState() => _LiquidButtonState();
}

class _LiquidButtonState extends State<LiquidButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.filled
                  ? [widget.color, widget.color.withValues(alpha: 0.72)]
                  : [
                      widget.color.withValues(alpha: 0.24),
                      Colors.white.withValues(alpha: 0.06),
                    ],
            ),
            border: Border.all(
              color: widget.filled
                  ? Colors.white.withValues(alpha: 0.45)
                  : widget.color.withValues(alpha: 0.55),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: widget.filled ? 0.35 : 0.14),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 17,
                  color: widget.filled ? KronivPalette.bgDeep : widget.color,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  color: widget.filled ? KronivPalette.bgDeep : Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Crisp geometric Kroniv K prism brand logo.
class KronivBrandMark extends StatelessWidget {
  final double size;
  const KronivBrandMark({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.29),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF102238),
            KronivPalette.cyan.withValues(alpha: 0.18),
          ],
        ),
        border: Border.all(
          color: KronivPalette.cyan.withValues(alpha: 0.8),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: KronivPalette.cyan.withValues(alpha: 0.32),
            blurRadius: 14,
          ),
        ],
      ),
      child: CustomPaint(painter: _LogoPainter()),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p1 = Paint()
      ..color = KronivPalette.cyan
      ..strokeWidth = w * 0.11
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.30, h * 0.22), Offset(w * 0.30, h * 0.78), p1);

    final path = Path()
      ..moveTo(w * 0.72, h * 0.24)
      ..lineTo(w * 0.39, h * 0.50)
      ..lineTo(w * 0.74, h * 0.76);
    final p2 = Paint()
      ..color = KronivPalette.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, p2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Animated liquid crystal score ring gauge.
class LiquidScoreRing extends StatelessWidget {
  final int score;
  final double size;
  const LiquidScoreRing({super.key, required this.score, this.size = 112});

  @override
  Widget build(BuildContext context) {
    final target = (score / 100.0).clamp(0.0, 1.0);
    final color = score >= 70
        ? KronivPalette.green
        : score >= 40
            ? KronivPalette.cyan
            : KronivPalette.amber;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(size, size),
                painter: _RingPainter(val, color),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$score%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'SCORE',
                    style: TextStyle(
                      color: color,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  _RingPainter(this.value, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 11.0;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..shader = SweepGradient(
          colors: [KronivPalette.cyan, color, KronivPalette.violet, color],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.color != color;
}

class LiquidNavItem {
  final String label;
  final IconData icon;
  const LiquidNavItem(this.label, this.icon);
}

/// Floating Liquid Crystal Glass navigation bar with sliding glowing indicator droplet.
class LiquidCrystalNavBar extends StatelessWidget {
  final List<LiquidNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const LiquidCrystalNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.18),
                  Colors.white.withValues(alpha: 0.06),
                  KronivPalette.cyan.withValues(alpha: 0.08),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: KronivPalette.cyan.withValues(alpha: 0.16),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Row(
              children: List.generate(items.length, (i) {
                final active = i == selectedIndex;
                final item = items[i];
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onTap(i);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: active
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  KronivPalette.cyan.withValues(alpha: 0.34),
                                  KronivPalette.green.withValues(alpha: 0.22),
                                ],
                              )
                            : null,
                        border: active
                            ? Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 1,
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item.icon,
                            size: active ? 23 : 21,
                            color: active
                                ? Colors.white
                                : KronivPalette.textMuted,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w500,
                              color: active
                                  ? KronivPalette.cyan
                                  : KronivPalette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
