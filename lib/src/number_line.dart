import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'style.dart';
import 'viewport.dart';

/// A marked number on a [NumberLine].
@immutable
class NumberLinePoint {
  const NumberLinePoint(this.value, {this.label, this.color});

  final double value;

  /// Text above the point; the number itself by default.
  final String? label;

  /// By default the first color of the palette.
  final Color? color;
}

/// A highlighted interval on a [NumberLine], such as [−1, 3), x ≥ 2 or
/// x < 0.
@immutable
class NumberLineInterval {
  /// The interval from [from] to [to]. Each end is drawn filled when it is
  /// included and hollow when it is not.
  const NumberLineInterval(
    double this.from,
    double this.to, {
    this.includeFrom = true,
    this.includeTo = true,
    this.label,
    this.color,
  });

  /// Every number from [from] upwards: x ≥ [from], or x > [from] when not
  /// [inclusive]. Drawn as a ray with an arrowhead.
  const NumberLineInterval.above(
    double this.from, {
    bool inclusive = true,
    this.label,
    this.color,
  })  : to = null,
        includeFrom = inclusive,
        includeTo = false;

  /// Every number up to [to]: x ≤ [to], or x < [to] when not [inclusive].
  const NumberLineInterval.below(
    double this.to, {
    bool inclusive = true,
    this.label,
    this.color,
  })  : from = null,
        includeFrom = false,
        includeTo = inclusive;

  /// The start, or null when the interval extends to −∞.
  final double? from;

  /// The end, or null when the interval extends to +∞.
  final double? to;
  final bool includeFrom;
  final bool includeTo;

  /// Text above the middle of the interval.
  final String? label;

  /// By default the first color of the palette.
  final Color? color;
}

/// A number line from [min] to [max] with ticks every [step], marked
/// [points] and highlighted [intervals].
///
/// ```dart
/// NumberLine(
///   min: -5,
///   max: 5,
///   intervals: const [NumberLineInterval(-2, 3, includeTo: false)],
///   points: const [NumberLinePoint(0, label: 'O')],
/// )
/// ```
class NumberLine extends StatelessWidget {
  const NumberLine({
    super.key,
    required this.min,
    required this.max,
    this.step = 1,
    this.points = const [],
    this.intervals = const [],
    this.caption,
    this.style = const MathGraphStyle(),
    this.semanticLabel,
  })  : assert(max > min, 'max must be greater than min'),
        assert(step > 0, 'step must be positive');

  final double min;
  final double max;

  /// Distance between ticks. Too small a step for the width is replaced by
  /// a readable one.
  final double step;
  final List<NumberLinePoint> points;
  final List<NumberLineInterval> intervals;

  /// Text under the line.
  final String? caption;
  final MathGraphStyle style;

  /// Replaces the description read by screen readers.
  final String? semanticLabel;

  String get _description {
    String f(double v) => formatGraphNumber(v, step: step);
    return [
      'Number line from ${f(min)} to ${f(max)}',
      for (final p in points) 'point ${p.label ?? f(p.value)}',
      for (final s in intervals)
        switch ((s.from, s.to)) {
          (null, null) => 'the whole line',
          (null, final to?) =>
            'all numbers ${s.includeTo ? 'up to and including' : 'below'} ${f(to)}',
          (final from?, null) =>
            'all numbers ${s.includeFrom ? 'from' : 'above'} ${f(from)}',
          (final from?, final to?) => 'interval from ${f(from)} '
              '${s.includeFrom ? 'included' : 'excluded'} to ${f(to)} '
              '${s.includeTo ? 'included' : 'excluded'}',
        },
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final resolved = style.resolve(context);
    final labelsAbove =
        points.isNotEmpty || intervals.any((s) => s.label != null);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: resolved.backgroundColor,
            borderRadius: BorderRadius.circular(resolved.borderRadius),
            border: resolved.border
                ? Border.all(color: resolved.borderColor)
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Semantics(
              label: semanticLabel ?? _description,
              image: true,
              child: CustomPaint(
                size: Size(double.infinity, labelsAbove ? 84 : 56),
                painter: NumberLinePainter(
                  min: min,
                  max: max,
                  step: step,
                  points: points,
                  intervals: intervals,
                  style: resolved,
                  labelsAbove: labelsAbove,
                ),
              ),
            ),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 6),
          Text(caption!, style: resolved.legendStyle),
        ],
      ],
    );
  }
}

/// Draws a [NumberLine].
class NumberLinePainter extends CustomPainter {
  NumberLinePainter({
    required this.min,
    required this.max,
    required this.step,
    required this.points,
    required this.intervals,
    required this.style,
    required this.labelsAbove,
  });

  final double min;
  final double max;
  final double step;
  final List<NumberLinePoint> points;
  final List<NumberLineInterval> intervals;
  final ResolvedGraphStyle style;
  final bool labelsAbove;

  static const _padding = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final axisY = labelsAbove ? 48.0 : 20.0;
    final span = max - min;
    final length = size.width - 2 * _padding;
    if (length <= 0) return;
    double x(double value) => _padding + (value - min) / span * length;

    final axis = Paint()
      ..color = style.axisColor
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(_padding - 10, axisY),
      Offset(size.width - _padding + 10, axisY),
      axis,
    );

    // Ticks, labelled unless they would crowd.
    final s = span / step <= length / 6
        ? step
        : niceStep(span, targetCount: length / 40);
    final first = (min / s).ceil();
    final last = (max / s).floor();
    final every = math.max(1, (32 / (s / span * length)).ceil());
    final tickStyle = style.tickLabelStyle.copyWith(fontSize: 11);
    for (var k = first; k <= last; k++) {
      final value = k * s;
      final tx = x(value);
      canvas.drawLine(Offset(tx, axisY - 5), Offset(tx, axisY + 5), axis);
      if (k % every == 0) {
        _text(canvas, formatGraphNumber(value, step: s), Offset(tx, axisY + 9),
            tickStyle);
      }
    }

    final palette = style.palette;
    for (final interval in intervals) {
      final color = interval.color ?? palette.first;
      final from = interval.from;
      final to = interval.to;
      // Rays run past the ends of the line to an arrowhead.
      final left = from == null ? _padding - 16 : x(from.clamp(min, max));
      final right =
          to == null ? size.width - _padding + 16 : x(to.clamp(min, max));
      canvas.drawLine(
        Offset(left, axisY),
        Offset(right, axisY),
        Paint()
          ..color = color
          ..strokeWidth = 5,
      );
      if (from == null) {
        _arrowhead(canvas, Offset(left, axisY), color, pointsRight: false);
      } else if (from >= min && from <= max) {
        _endpoint(canvas, Offset(left, axisY), color,
            filled: interval.includeFrom);
      }
      if (to == null) {
        _arrowhead(canvas, Offset(right, axisY), color, pointsRight: true);
      } else if (to >= min && to <= max) {
        _endpoint(canvas, Offset(right, axisY), color,
            filled: interval.includeTo);
      }
      if (interval.label case final label?) {
        _text(
          canvas,
          label,
          Offset((left + right) / 2, axisY - 30),
          style.labelStyle.copyWith(color: color),
        );
      }
    }

    for (final point in points) {
      if (point.value < min || point.value > max) continue;
      final color = point.color ?? palette.first;
      final px = x(point.value);
      canvas.drawCircle(Offset(px, axisY), 6, Paint()..color = color);
      _text(
        canvas,
        point.label ?? formatGraphNumber(point.value, step: step),
        Offset(px, axisY - 30),
        style.labelStyle.copyWith(color: color),
      );
    }
  }

  void _arrowhead(
    Canvas canvas,
    Offset tip,
    Color color, {
    required bool pointsRight,
  }) {
    final d = pointsRight ? -1.0 : 1.0;
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx + d * 2, tip.dy)
        ..lineTo(tip.dx + d * 12, tip.dy - 7)
        ..lineTo(tip.dx + d * 12, tip.dy + 7)
        ..close(),
      Paint()..color = color,
    );
  }

  void _endpoint(Canvas canvas, Offset center, Color color,
      {required bool filled}) {
    canvas
      ..drawCircle(
        center,
        6,
        Paint()..color = filled ? color : style.haloColor,
      )
      ..drawCircle(
        center,
        6,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  void _text(Canvas canvas, String text, Offset topCenter, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, topCenter - Offset(painter.width / 2, 0));
  }

  @override
  bool shouldRepaint(NumberLinePainter oldDelegate) =>
      oldDelegate.min != min ||
      oldDelegate.max != max ||
      oldDelegate.step != step ||
      !identical(oldDelegate.points, points) ||
      !identical(oldDelegate.intervals, intervals) ||
      oldDelegate.style != style ||
      oldDelegate.labelsAbove != labelsAbove;
}
