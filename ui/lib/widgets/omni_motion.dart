import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ui/theme/omni_theme_palette.dart';

/// Shared motion vocabulary.
///
/// OmniBot already owns route transitions (`OmniPageRoute`) and the liquid
/// glass engine. This file only adds small, interruptible micro-interactions so
/// the same durations and curves are used everywhere instead of ad-hoc values.
///
/// Every animation here is disabled when the platform reports
/// `MediaQuery.disableAnimations` (Android "Remove animations") or when
/// accessibility features request reduced motion.
class OmniMotion {
  const OmniMotion._();

  static const Duration fast = Duration(milliseconds: 120);
  static const Duration standard = Duration(milliseconds: 200);
  static const Duration emphasised = Duration(milliseconds: 320);
  static const Duration entrance = Duration(milliseconds: 360);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve move = Curves.easeInOutCubic;

  static bool reduceMotionOf(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration resolve(BuildContext context, Duration duration) =>
      reduceMotionOf(context) ? Duration.zero : duration;
}

/// Fade + short vertical slide used for entrances of non-scrolling surfaces.
///
/// Deliberately implicit: it never owns route lifecycle and never rebuilds its
/// child while animating (the child is captured once).
class OmniFadeSlideIn extends StatefulWidget {
  const OmniFadeSlideIn({
    super.key,
    required this.child,
    this.offset = 10,
    this.duration = OmniMotion.entrance,
    this.delay = Duration.zero,
    this.curve = OmniMotion.enter,
  });

  final Widget child;
  final double offset;
  final Duration duration;
  final Duration delay;
  final Curve curve;

  @override
  State<OmniFadeSlideIn> createState() => _OmniFadeSlideInState();
}

class _OmniFadeSlideInState extends State<OmniFadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: widget.curve,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (OmniMotion.reduceMotionOf(context) || widget.duration == Duration.zero) {
      _controller.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (OmniMotion.reduceMotionOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final value = _curve.value;
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, widget.offset * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }
}

/// Press feedback that keeps the tap target and semantics untouched.
class OmniPressable extends StatefulWidget {
  const OmniPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.97,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final String? semanticLabel;

  @override
  State<OmniPressable> createState() => _OmniPressableState();
}

class _OmniPressableState extends State<OmniPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    final reduce = OmniMotion.reduceMotionOf(context);
    return Semantics(
      button: widget.onTap != null,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onTapDown: enabled && !reduce ? (_) => _setPressed(true) : null,
        onTapUp: enabled && !reduce ? (_) => _setPressed(false) : null,
        onTapCancel: enabled && !reduce ? () => _setPressed(false) : null,
        child: AnimatedScale(
          scale: _pressed ? widget.scale : 1,
          duration: OmniMotion.fast,
          curve: OmniMotion.move,
          child: widget.child,
        ),
      ),
    );
  }
}

/// States an agent turn can truthfully occupy in this app.
///
/// The values map 1:1 to ACP run/tool/approval states already tracked by the
/// chat page. There is intentionally no "thinking harder" or "percent
/// complete" state: the runtime does not expose one, so the UI must not invent
/// it.
enum OmniStatusOrbState {
  idle,
  working,
  waitingForUser,
  awaitingApproval,
  completed,
  failed,
  cancelled;

  bool get isActive =>
      this == working ||
      this == waitingForUser ||
      this == awaitingApproval;
}

/// Small status ring used next to real run state.
///
/// It renders a static tinted ring for terminal states and a slow sweeping arc
/// only while the runtime reports an in-flight turn. Motion is disabled with
/// reduced-motion settings, in which case the arc is drawn statically.
class OmniStatusOrb extends StatefulWidget {
  const OmniStatusOrb({
    super.key,
    required this.state,
    this.size = 16,
    this.semanticLabel,
  });

  final OmniStatusOrbState state;
  final double size;

  /// Optional announcement text. When null the orb is decorative and hidden
  /// from accessibility services, because the sibling label already carries
  /// the meaning.
  final String? semanticLabel;

  @override
  State<OmniStatusOrb> createState() => _OmniStatusOrbState();
}

class _OmniStatusOrbState extends State<OmniStatusOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant OmniStatusOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) _sync();
  }

  void _sync() {
    final animate =
        widget.state.isActive && !OmniMotion.reduceMotionOf(context);
    if (animate) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _color(OmniThemePalette palette) => switch (widget.state) {
    OmniStatusOrbState.idle => palette.textTertiary,
    OmniStatusOrbState.working => palette.brandPrimary,
    OmniStatusOrbState.waitingForUser => palette.warning,
    OmniStatusOrbState.awaitingApproval => palette.warning,
    OmniStatusOrbState.completed => palette.success,
    OmniStatusOrbState.failed => palette.danger,
    OmniStatusOrbState.cancelled => palette.textTertiary,
  };

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<OmniThemePalette>() ??
        (Theme.of(context).brightness == Brightness.dark
            ? OmniThemePalette.dark
            : OmniThemePalette.light);
    final color = _color(palette);
    final reduce = OmniMotion.reduceMotionOf(context);
    final painter = _OmniOrbPainter(
      color: color,
      active: widget.state.isActive,
      progress: reduce ? 0.28 : _controller.value,
    );
    return Semantics(
      label: widget.semanticLabel,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox.square(
            dimension: widget.size,
            child: reduce || !widget.state.isActive
                ? CustomPaint(painter: painter)
                : AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => CustomPaint(
                      painter: _OmniOrbPainter(
                        color: color,
                        active: true,
                        progress: _controller.value,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _OmniOrbPainter extends CustomPainter {
  const _OmniOrbPainter({
    required this.color,
    required this.active,
    required this.progress,
  });

  final Color color;
  final bool active;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 1;
    final fill = Paint()..color = color.withValues(alpha: 0.16);
    canvas.drawCircle(center, radius, fill);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, size.shortestSide * 0.09)
      ..color = color.withValues(alpha: 0.32);
    canvas.drawCircle(center, radius, track);

    if (active) {
      final sweep = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(1.2, size.shortestSide * 0.11)
        ..color = color;
      final start = progress * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        math.pi * 0.8,
        false,
        sweep,
      );
    } else {
      final dot = Paint()..color = color.withValues(alpha: 0.9);
      canvas.drawCircle(center, math.max(1.2, radius * 0.34), dot);
    }
  }

  @override
  bool shouldRepaint(covariant _OmniOrbPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.active != active ||
      oldDelegate.progress != progress;
}
