import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'elements.dart';
import 'style.dart';
import 'viewport.dart';

/// Space around the plot for tick labels and axis names.
const EdgeInsets graphInsets = EdgeInsets.fromLTRB(34, 12, 16, 22);

/// The color of each element in [elements]: its own, or one from
/// [palette]. Curves, polylines and tangents take successive palette
/// colors; other elements take the first, guides take [guideColor] and
/// text takes [textColor].
List<Color> elementColors(
  List<GraphElement> elements,
  List<Color> palette, {
  required Color guideColor,
  required Color textColor,
}) {
  var series = 0;
  Color next() => palette[series++ % palette.length];
  return [
    for (final element in elements)
      switch (element) {
        FunctionPlot(:final color) ||
        ParametricPlot(:final color) ||
        PolarPlot(:final color) ||
        TangentLine(:final color) ||
        PolylinePlot(:final color) =>
          color ?? next(),
        GuideLine(:final color) => color ?? guideColor,
        GraphText(:final color) => color ?? textColor,
        PointMarker(:final color) ||
        RiemannSum(:final color) ||
        ShadedArea(:final color) ||
        PolygonArea(:final color) ||
        VectorArrow(:final color) ||
        BarMark(:final color) =>
          color ?? palette.first,
      },
  ];
}

/// Draws a coordinate plane with [elements] over [viewport].
class GraphPainter extends CustomPainter {
  GraphPainter({
    required this.viewport,
    required this.elements,
    required this.style,
    required this.xLabel,
    required this.yLabel,
    this.xStep,
    this.yStep,
    this.xTicks = const [],
    this.yTicks = const [],
  });

  final GraphViewport viewport;
  final List<GraphElement> elements;
  final ResolvedGraphStyle style;
  final String xLabel;
  final String yLabel;
  final double? xStep;
  final double? yStep;
  final List<AxisTick> xTicks;
  final List<AxisTick> yTicks;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = graphInsets.deflateRect(Offset.zero & size);
    if (plot.width <= 0 || plot.height <= 0) return;
    final v = viewport;
    double px(double x) => plot.left + (x - v.xMin) / v.width * plot.width;
    double py(double y) => plot.bottom - (y - v.yMin) / v.height * plot.height;
    Offset at(Offset p) => Offset(px(p.dx), py(p.dy));

    final colors = elementColors(
      elements,
      style.palette,
      guideColor: style.guideColor,
      textColor: style.axisColor,
    );
    // Labels are painted after everything else, with a halo, so a curve
    // never hides a number.
    final labels = <void Function()>[];
    final tickStyle = style.tickLabelStyle;
    final labelStyle = style.labelStyle;

    // Axes sit at zero when zero is in view, otherwise along the edge. Bar
    // charts keep the y-axis on the left, clear of a bar at zero.
    final hasBars = elements.any((e) => e is BarMark);
    final xAxisY = py(v.yMin <= 0 && v.yMax >= 0 ? 0 : v.yMin);
    final yAxisX = px(!hasBars && v.xMin <= 0 && v.xMax >= 0 ? 0 : v.xMin);
    final originInside =
        !hasBars && v.xMin < 0 && v.xMax > 0 && v.yMin < 0 && v.yMax > 0;

    final xs = effectiveStep(xStep, v.width, plot.width);
    final ys = effectiveStep(yStep, v.height, plot.height);
    final gridPaint = Paint()
      ..color = style.gridColor
      ..strokeWidth = 1;
    final tickPaint = Paint()
      ..color = style.axisColor
      ..strokeWidth = 1.4;
    final xValues = _ticks(v.xMin, v.xMax, xs);
    final yValues = _ticks(v.yMin, v.yMax, ys);
    final xEvery = _labelEvery(xValues.length, plot.width, 30);
    final yEvery = _labelEvery(yValues.length, plot.height, 18);
    for (final x in xValues) {
      if (style.showGrid) {
        canvas.drawLine(
          Offset(px(x), plot.top),
          Offset(px(x), plot.bottom),
          gridPaint,
        );
      } else {
        canvas.drawLine(
          Offset(px(x), xAxisY - 3),
          Offset(px(x), xAxisY + 3),
          tickPaint,
        );
      }
      final isZero = x.abs() < xs * 1e-6;
      if (xTicks.isEmpty &&
          _isMultiple(x, xs * xEvery) &&
          !(originInside && isZero)) {
        labels.add(
          () => _text(
            canvas,
            formatGraphNumber(x, step: xs),
            Offset(px(x), xAxisY + 4),
            tickStyle,
            _Align.top,
            halo: true,
          ),
        );
      }
    }
    for (final y in yValues) {
      if (style.showGrid) {
        canvas.drawLine(
          Offset(plot.left, py(y)),
          Offset(plot.right, py(y)),
          gridPaint,
        );
      } else {
        canvas.drawLine(
          Offset(yAxisX - 3, py(y)),
          Offset(yAxisX + 3, py(y)),
          tickPaint,
        );
      }
      final isZero = y.abs() < ys * 1e-6;
      if (yTicks.isEmpty &&
          _isMultiple(y, ys * yEvery) &&
          !(originInside && isZero)) {
        labels.add(
          () => _text(
            canvas,
            formatGraphNumber(y, step: ys),
            Offset(yAxisX - 4, py(y)),
            tickStyle,
            _Align.right,
            halo: true,
          ),
        );
      }
    }
    for (final t in xTicks) {
      if (t.value < v.xMin || t.value > v.xMax) continue;
      canvas.drawLine(
        Offset(px(t.value), xAxisY - 3),
        Offset(px(t.value), xAxisY + 3),
        tickPaint,
      );
      labels.add(
        () => _text(
          canvas,
          t.label,
          Offset(px(t.value), xAxisY + 4),
          tickStyle,
          _Align.top,
          halo: true,
        ),
      );
    }
    for (final t in yTicks) {
      if (t.value < v.yMin || t.value > v.yMax) continue;
      canvas.drawLine(
        Offset(yAxisX - 3, py(t.value)),
        Offset(yAxisX + 3, py(t.value)),
        tickPaint,
      );
      labels.add(
        () => _text(
          canvas,
          t.label,
          Offset(yAxisX - 4, py(t.value)),
          tickStyle,
          _Align.right,
          halo: true,
        ),
      );
    }
    if (originInside && xTicks.isEmpty && yTicks.isEmpty) {
      labels.add(
        () => _text(
          canvas,
          '0',
          Offset(yAxisX - 4, xAxisY + 4),
          tickStyle,
          _Align.topRight,
          halo: true,
        ),
      );
    }

    // Filled areas sit under the axes and curves.
    canvas.save();
    canvas.clipRect(plot);
    for (final (i, element) in elements.indexed) {
      final color = colors[i];
      switch (element) {
        case ShadedArea():
          _paintShade(canvas, element, color, plot, px, py);
        case PolygonArea(:final points, :final opacity):
          if (points.length < 3) break;
          final path = Path()
            ..addPolygon([for (final p in points) at(p)], true);
          canvas
            ..drawPath(path, Paint()..color = color.withValues(alpha: opacity))
            ..drawPath(
              path,
              Paint()
                ..color = color.withValues(alpha: 0.6)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.2,
            );
        case RiemannSum():
          _paintRiemann(canvas, element, color, px, py);
        case BarMark(:final x, :final height, :final width):
          final rect = Rect.fromLTRB(
            px(x - width / 2),
            math.min(py(height), py(0)),
            px(x + width / 2),
            math.max(py(height), py(0)),
          );
          canvas
            ..drawRect(rect, Paint()..color = color.withValues(alpha: 0.3))
            ..drawRect(
              rect,
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.4,
            );
        default:
          break;
      }
    }
    canvas.restore();

    canvas
      ..drawLine(
        Offset(plot.left, xAxisY),
        Offset(plot.right + 6, xAxisY),
        tickPaint,
      )
      ..drawLine(
        Offset(yAxisX, plot.bottom),
        Offset(yAxisX, plot.top - 6),
        tickPaint,
      );
    final axisNameStyle = tickStyle.copyWith(
      color: style.axisColor,
      fontWeight: FontWeight.w600,
    );
    _text(
      canvas,
      xLabel,
      Offset(plot.right + 6, xAxisY - 3),
      axisNameStyle,
      _Align.bottomRight,
    );
    _text(
      canvas,
      yLabel,
      Offset(yAxisX + 5, plot.top - 6),
      axisNameStyle,
      _Align.left,
    );

    canvas.save();
    canvas.clipRect(plot.inflate(1));
    for (final (i, element) in elements.indexed) {
      final color = colors[i];
      switch (element) {
        case GuideLine(:final value, :final isVertical):
          final path = isVertical
              ? (Path()
                ..moveTo(px(value), plot.top)
                ..lineTo(px(value), plot.bottom))
              : (Path()
                ..moveTo(plot.left, py(value))
                ..lineTo(plot.right, py(value)));
          canvas.drawPath(
            dashPath(path),
            Paint()
              ..color = color
              ..strokeWidth = 1.4
              ..style = PaintingStyle.stroke,
          );
          // The label sits under the curves, on a small box, so it never
          // hides a curve and the dashes never cross its text.
          if (element.label case final label?) {
            final guideStyle = tickStyle.copyWith(color: color);
            if (isVertical && value >= v.xMin && value <= v.xMax) {
              _text(
                canvas,
                label,
                Offset(px(value) + 4, plot.top + 2),
                guideStyle,
                _Align.topLeft,
                boxed: true,
              );
            } else if (!isVertical && value >= v.yMin && value <= v.yMax) {
              _text(
                canvas,
                label,
                Offset(plot.right - 2, py(value) + 3),
                guideStyle,
                _Align.topRight,
                boxed: true,
              );
            }
          }
        case FunctionPlot():
          final from = math.max(v.xMin, element.from ?? v.xMin);
          final to = math.min(v.xMax, element.to ?? v.xMax);
          if (to <= from) break;
          final path = plotFunctionPath(
            element.function,
            from,
            to,
            samples:
                math.max(2, ((to - from) / v.width * plot.width * 2).round()),
            px: px,
            py: py,
            viewport: v,
          );
          canvas.drawPath(
            element.dashed ? dashPath(path) : path,
            _stroke(color, element.strokeWidth ?? style.strokeWidth),
          );
        case ParametricPlot(:final x, :final y, :final from, :final to):
          final path = plotParametricPath(x, y, from, to, at: at, viewport: v);
          canvas.drawPath(
            element.dashed ? dashPath(path) : path,
            _stroke(color, element.strokeWidth ?? style.strokeWidth),
          );
        case PolarPlot(:final radius, :final from, :final to):
          final path = plotParametricPath(
            (t) => radius(t) * math.cos(t),
            (t) => radius(t) * math.sin(t),
            from,
            to,
            at: at,
            viewport: v,
          );
          canvas.drawPath(
            element.dashed ? dashPath(path) : path,
            _stroke(color, element.strokeWidth ?? style.strokeWidth),
          );
        case TangentLine():
          final p = element.point;
          final m = element.slope;
          if (!p.dx.isFinite || !p.dy.isFinite || !m.isFinite) break;
          final path = Path()
            ..moveTo(px(v.xMin), py(p.dy + m * (v.xMin - p.dx)))
            ..lineTo(px(v.xMax), py(p.dy + m * (v.xMax - p.dx)));
          canvas.drawPath(
            element.dashed ? dashPath(path) : path,
            _stroke(color, 1.8),
          );
        case PolylinePlot(:final points):
          if (points.length < 2) break;
          final path = Path()
            ..addPolygon([for (final p in points) at(p)], false);
          canvas.drawPath(
            element.dashed ? dashPath(path) : path,
            _stroke(color, element.strokeWidth ?? style.strokeWidth),
          );
        case VectorArrow():
          _paintArrow(canvas, element, color, at, plot, labels);
        default:
          break;
      }
    }
    canvas.restore();
    for (final paintLabel in labels) {
      paintLabel();
    }

    for (final (i, element) in elements.indexed) {
      switch (element) {
        case PointMarker():
          _paintPoint(canvas, element, colors[i], at, plot, labelStyle);
        case TangentLine(:final showPoint, :final label):
          final p = element.point;
          if (!showPoint || !p.dx.isFinite || !p.dy.isFinite) break;
          _paintPoint(
            canvas,
            PointMarker(p, label: label, radius: 4.5),
            colors[i],
            at,
            plot,
            labelStyle,
          );
        case GraphText(:final position, :final text, :final labelPosition):
          final anchor = at(position);
          if (!plot.inflate(4).contains(anchor)) break;
          final (offset, align) = _placement(labelPosition);
          _text(
            canvas,
            text,
            anchor + offset,
            labelStyle.copyWith(color: colors[i]).merge(element.style),
            align,
            halo: true,
          );
        default:
          break;
      }
    }
  }

  void _paintRiemann(
    Canvas canvas,
    RiemannSum sum,
    Color color,
    double Function(double) px,
    double Function(double) py,
  ) {
    final fill = Paint()..color = color.withValues(alpha: sum.opacity);
    final outline = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final lo = viewport.yMin - viewport.height;
    final hi = viewport.yMax + viewport.height;
    for (var i = 0; i < sum.count; i++) {
      final a = sum.from + i * sum.stripWidth;
      final b = a + sum.stripWidth;
      if (b < viewport.xMin || a > viewport.xMax) continue;
      final (l, r) = sum.heights(i);
      if (!l.isFinite || !r.isFinite) continue;
      final path = Path()
        ..addPolygon([
          Offset(px(a), py(0)),
          Offset(px(a), py(l.clamp(lo, hi))),
          Offset(px(b), py(r.clamp(lo, hi))),
          Offset(px(b), py(0)),
        ], true);
      canvas
        ..drawPath(path, fill)
        ..drawPath(path, outline);
    }
  }

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..strokeWidth = width
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void _paintShade(
    Canvas canvas,
    ShadedArea shade,
    Color color,
    Rect plot,
    double Function(double) px,
    double Function(double) py,
  ) {
    final v = viewport;
    final from = math.max(v.xMin, shade.from);
    final to = math.min(v.xMax, shade.to);
    if (to <= from) return;
    final lo = v.yMin - v.height, hi = v.yMax + v.height;
    final steps = math.max(2, ((to - from) / v.width * plot.width).round());
    final top = <Offset>[];
    final bottom = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final x = from + (to - from) * i / steps;
      var l = shade.lower?.call(x) ?? 0;
      var u = shade.upper(x);
      if (!l.isFinite) l = 0;
      if (!u.isFinite) u = l; // undefined: no area here
      top.add(Offset(px(x), py(u.clamp(lo, hi))));
      bottom.add(Offset(px(x), py(l.clamp(lo, hi))));
    }
    final path = Path()..addPolygon([...top, ...bottom.reversed], true);
    canvas.drawPath(
      path,
      Paint()..color = color.withValues(alpha: shade.opacity),
    );
  }

  void _paintArrow(
    Canvas canvas,
    VectorArrow arrow,
    Color color,
    Offset Function(Offset) at,
    Rect plot,
    List<void Function()> labels,
  ) {
    final a = at(arrow.from);
    final b = at(arrow.to);
    final d = b - a;
    if (d.distance < 1) return;
    final unit = d / d.distance;
    final normal = Offset(-unit.dy, unit.dx);
    final shaft = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx - unit.dx * 9, b.dy - unit.dy * 9);
    canvas.drawPath(
      arrow.dashed ? dashPath(shaft) : shaft,
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    final base = b - unit * 12;
    canvas.drawPath(
      Path()
        ..moveTo(b.dx, b.dy)
        ..lineTo(base.dx + normal.dx * 6, base.dy + normal.dy * 6)
        ..lineTo(base.dx - normal.dx * 6, base.dy - normal.dy * 6)
        ..close(),
      Paint()..color = color,
    );
    final label = arrow.label;
    if (label == null) return;
    final style = this.style.labelStyle.copyWith(color: color);
    if (arrow.labelPosition == LabelPosition.auto) {
      // Beside the middle, on the upper side of the arrow.
      final side = normal.dy > 0 ? -normal : normal;
      final anchor = (a + b) / 2 + side * 10;
      if (!plot.inflate(8).contains(anchor)) return;
      labels.add(
        () => _text(
          canvas,
          label,
          anchor,
          style,
          side.dx >= 0
              ? (side.dy < 0 ? _Align.bottomLeft : _Align.topLeft)
              : (side.dy < 0 ? _Align.bottomRight : _Align.topRight),
          halo: true,
        ),
      );
    } else {
      if (!plot.inflate(8).contains(b)) return;
      final (offset, align) = _placement(arrow.labelPosition);
      labels.add(
          () => _text(canvas, label, b + offset, style, align, halo: true));
    }
  }

  void _paintPoint(
    Canvas canvas,
    PointMarker point,
    Color color,
    Offset Function(Offset) at,
    Rect plot,
    TextStyle labelStyle,
  ) {
    final center = at(point.position);
    if (!plot.inflate(point.radius).contains(center)) return;
    canvas
      ..drawCircle(
        center,
        point.radius,
        Paint()..color = point.open ? style.haloColor : color,
      )
      ..drawCircle(
        center,
        point.radius,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    final label = point.label;
    if (label == null) return;
    // Keep labels inside the plot: flip near the right and top edges.
    final nearRight = center.dx > plot.right - 60;
    final nearTop = center.dy < plot.top + 18;
    final (offset, align) = point.labelPosition == LabelPosition.auto
        ? (
            Offset(nearRight ? -8 : 8, nearTop ? 6 : -6),
            switch ((nearRight, nearTop)) {
              (true, true) => _Align.topRight,
              (true, false) => _Align.bottomRight,
              (false, true) => _Align.topLeft,
              (false, false) => _Align.bottomLeft,
            },
          )
        : _placement(point.labelPosition);
    _text(canvas, label, center + offset, labelStyle, align, halo: true);
  }

  /// Offset from an anchor and text alignment for a label at [position].
  static (Offset, _Align) _placement(LabelPosition position) =>
      switch (position) {
        LabelPosition.above => (const Offset(0, -8), _Align.bottom),
        LabelPosition.aboveRight => (const Offset(7, -6), _Align.bottomLeft),
        LabelPosition.right => (const Offset(9, 0), _Align.left),
        LabelPosition.belowRight => (const Offset(7, 6), _Align.topLeft),
        LabelPosition.below => (const Offset(0, 8), _Align.top),
        LabelPosition.belowLeft => (const Offset(-7, 6), _Align.topRight),
        LabelPosition.left => (const Offset(-9, 0), _Align.right),
        LabelPosition.aboveLeft => (const Offset(-7, -6), _Align.bottomRight),
        LabelPosition.center || LabelPosition.auto => (
            Offset.zero,
            _Align.center
          ),
      };

  static List<double> _ticks(double min, double max, double step) {
    final first = (min / step).ceil();
    final last = (max / step).floor();
    return [for (var k = first; k <= last; k++) k * step];
  }

  static int _labelEvery(int count, double length, double minGap) {
    if (count < 2) return 1;
    final gap = length / (count - 1);
    return math.max(1, (minGap / gap).ceil());
  }

  static bool _isMultiple(double value, double step) {
    final q = value / step;
    return (q - q.roundToDouble()).abs() < 1e-6;
  }

  void _text(
    Canvas canvas,
    String text,
    Offset anchor,
    TextStyle style,
    _Align align, {
    bool halo = false,
    bool boxed = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = painter.width, h = painter.height;
    final offset = switch (align) {
      _Align.top => Offset(-w / 2, 0),
      _Align.right => Offset(-w, -h / 2),
      _Align.left => Offset(0, -h / 2),
      _Align.topLeft => Offset.zero,
      _Align.topRight => Offset(-w, 0),
      _Align.bottomLeft => Offset(0, -h),
      _Align.bottomRight => Offset(-w, -h),
      _Align.bottom => Offset(-w / 2, -h),
      _Align.center => Offset(-w / 2, -h / 2),
    };
    if (boxed) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (anchor + offset & painter.size).inflate(2),
          const Radius.circular(3),
        ),
        Paint()..color = this.style.haloColor.withValues(alpha: 0.85),
      );
    }
    if (halo) {
      TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..strokeJoin = StrokeJoin.round
              ..color = this.style.haloColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(canvas, anchor + offset);
    }
    painter.paint(canvas, anchor + offset);
  }

  @override
  bool shouldRepaint(GraphPainter oldDelegate) =>
      oldDelegate.viewport != viewport ||
      !identical(oldDelegate.elements, elements) ||
      oldDelegate.style != style ||
      oldDelegate.xLabel != xLabel ||
      oldDelegate.yLabel != yLabel ||
      oldDelegate.xStep != xStep ||
      oldDelegate.yStep != yStep ||
      !identical(oldDelegate.xTicks, xTicks) ||
      !identical(oldDelegate.yTicks, yTicks);
}

/// Which point of the label's box sits on the anchor: [top] means the
/// anchor is at the label's top center, [right] at its right middle.
enum _Align {
  top,
  right,
  left,
  topLeft,
  topRight,
  bottomLeft,
  bottomRight,
  bottom,
  center,
}

/// The grid step to use: [step] when it gives a sensible number of lines,
/// otherwise a readable step for about one line per 70 pixels.
double effectiveStep(double? step, double span, double pixels) {
  if (step != null && step > 0 && span / step <= pixels / 6) return step;
  return niceStep(span, targetCount: math.max(2, pixels / 70));
}

/// The path of y = [f] over [from]–[to], sampled [samples] times.
///
/// The path breaks where [f] is undefined or jumps across the view (an
/// asymptote), and bisects to the exact edge of the domain so curves such
/// as sqrt(r² − x²) reach the axis instead of stopping a sample short.
Path plotFunctionPath(
  double Function(double x) f,
  double from,
  double to, {
  required int samples,
  required double Function(double) px,
  required double Function(double) py,
  required GraphViewport viewport,
}) {
  final lo = viewport.yMin - 10 * viewport.height;
  final hi = viewport.yMax + 10 * viewport.height;
  bool ok(double y) => y.isFinite;
  Offset at(double x) => Offset(px(x), py(f(x).clamp(lo, hi)));

  double edge(double inside, double outside) {
    var a = inside, b = outside;
    for (var k = 0; k < 40; k++) {
      final m = (a + b) / 2;
      if (ok(f(m))) {
        a = m;
      } else {
        b = m;
      }
    }
    return a;
  }

  final path = Path();
  var drawing = false;
  double? previousY;
  double? previousX;
  var previousOk = false;
  for (var i = 0; i <= samples; i++) {
    final x = from + (to - from) * i / samples;
    final y = f(x);
    if (!ok(y)) {
      if (drawing && previousX != null) {
        final e = at(edge(previousX, x));
        path.lineTo(e.dx, e.dy);
      }
      drawing = false;
      previousY = null;
      previousOk = false;
      previousX = x;
      continue;
    }
    if (!previousOk && previousX != null) {
      // Entering the domain: start exactly at its edge.
      final e = at(edge(x, previousX));
      path.moveTo(e.dx, e.dy);
      drawing = true;
    } else if (previousY != null &&
        (y - previousY).abs() > viewport.height * 3) {
      drawing = false; // a jump across the view: an asymptote
    }
    final point = at(x);
    drawing ? path.lineTo(point.dx, point.dy) : path.moveTo(point.dx, point.dy);
    drawing = true;
    previousY = y;
    previousOk = true;
    previousX = x;
  }
  return path;
}

/// The path of the point ([x](t), [y](t)) for t over [from]–[to].
///
/// The path breaks where the point is undefined or jumps across the view.
Path plotParametricPath(
  double Function(double t) x,
  double Function(double t) y,
  double from,
  double to, {
  required Offset Function(Offset) at,
  required GraphViewport viewport,
  int samples = 1000,
}) {
  final v = viewport;
  final path = Path();
  Offset? previous;
  for (var i = 0; i <= samples; i++) {
    final t = from + (to - from) * i / samples;
    final p = Offset(x(t), y(t));
    if (!p.dx.isFinite || !p.dy.isFinite) {
      previous = null;
      continue;
    }
    final clamped = Offset(
      p.dx.clamp(v.xMin - 10 * v.width, v.xMax + 10 * v.width),
      p.dy.clamp(v.yMin - 10 * v.height, v.yMax + 10 * v.height),
    );
    final point = at(clamped);
    if (previous == null ||
        (p.dx - previous.dx).abs() > 3 * v.width ||
        (p.dy - previous.dy).abs() > 3 * v.height) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
    previous = p;
  }
  return path;
}

/// [path] cut into dashes.
Path dashPath(Path path, {double dash = 6, double gap = 4}) {
  final dashed = Path();
  for (final metric in path.computeMetrics()) {
    var distance = 0.0;
    while (distance < metric.length) {
      dashed.addPath(
        metric.extractPath(distance, distance + dash),
        Offset.zero,
      );
      distance += dash + gap;
    }
  }
  return dashed;
}

/// Draws the trace of a `MathGraph`: a line at [x], a dot on each plot and
/// a box with their values.
class TracePainter extends CustomPainter {
  TracePainter({
    required this.viewport,
    required this.x,
    required this.plots,
    required this.style,
  });

  final GraphViewport viewport;
  final double x;
  final List<({FunctionPlot plot, Color color})> plots;
  final ResolvedGraphStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = graphInsets.deflateRect(Offset.zero & size);
    final v = viewport;
    if (plot.isEmpty || x < v.xMin || x > v.xMax) return;
    double px(double x) => plot.left + (x - v.xMin) / v.width * plot.width;
    double py(double y) => plot.bottom - (y - v.yMin) / v.height * plot.height;
    final lineX = px(x);
    canvas.drawPath(
      dashPath(
        Path()
          ..moveTo(lineX, plot.top)
          ..lineTo(lineX, plot.bottom),
        dash: 4,
        gap: 3,
      ),
      Paint()
        ..color = style.guideColor
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );

    final xStep = niceStep(v.width) / 50;
    final yStep = niceStep(v.height) / 50;
    final rows = <(String, Color)>[
      ('x = ${formatGraphNumber(x, step: xStep)}', style.axisColor)
    ];
    for (final (:plot, :color) in plots) {
      if (x < (plot.from ?? x) || x > (plot.to ?? x)) continue;
      final y = plot.function(x);
      if (!y.isFinite) continue;
      rows.add(('y = ${formatGraphNumber(y, step: yStep)}', color));
      if (y < v.yMin || y > v.yMax) continue;
      final dot = Offset(lineX, py(y));
      canvas
        ..drawCircle(dot, 6, Paint()..color = style.haloColor)
        ..drawCircle(dot, 4.5, Paint()..color = color);
    }

    final painters = [
      for (final (text, color) in rows)
        TextPainter(
          text: TextSpan(
            text: text,
            style: style.tickLabelStyle.copyWith(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    const pad = 6.0, gap = 2.0;
    final width = painters.fold(0.0, (w, p) => math.max(w, p.width)) + 2 * pad;
    final height = painters.fold(0.0, (h, p) => h + p.height) +
        gap * (painters.length - 1) +
        2 * pad;
    var left = lineX + 8;
    if (left + width > plot.right) left = lineX - 8 - width;
    final box = Rect.fromLTWH(left, plot.top + 4, width, height);
    final rrect = RRect.fromRectAndRadius(box, const Radius.circular(6));
    canvas
      ..drawRRect(
          rrect, Paint()..color = style.haloColor.withValues(alpha: 0.92))
      ..drawRRect(
        rrect,
        Paint()
          ..color = style.borderColor
          ..style = PaintingStyle.stroke,
      );
    var top = box.top + pad;
    for (final p in painters) {
      p.paint(canvas, Offset(box.left + pad, top));
      top += p.height + gap;
    }
  }

  @override
  bool shouldRepaint(TracePainter oldDelegate) =>
      oldDelegate.x != x ||
      oldDelegate.viewport != viewport ||
      oldDelegate.style != style ||
      !identical(oldDelegate.plots, plots);
}
