import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// The visible part of the plane: [xMin]–[xMax] by [yMin]–[yMax], in graph
/// units.
@immutable
class GraphViewport {
  /// Creates a viewport. The maxima must be greater than the minima.
  const GraphViewport({
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
  })  : assert(xMax > xMin, 'xMax must be greater than xMin'),
        assert(yMax > yMin, 'yMax must be greater than yMin');

  /// A viewport centered on the origin, [halfWidth] to each side and
  /// [halfHeight] (default: the same) up and down.
  const GraphViewport.symmetric(double halfWidth, [double? halfHeight])
      : this(
          xMin: -halfWidth,
          xMax: halfWidth,
          yMin: -(halfHeight ?? halfWidth),
          yMax: halfHeight ?? halfWidth,
        );

  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;

  /// The visible range of x.
  double get width => xMax - xMin;

  /// The visible range of y.
  double get height => yMax - yMin;

  /// The point in the middle of the view.
  ({double x, double y}) get center =>
      (x: (xMin + xMax) / 2, y: (yMin + yMax) / 2);

  /// Moves the view by [dx] and [dy] graph units.
  GraphViewport translate(double dx, double dy) => GraphViewport(
        xMin: xMin + dx,
        xMax: xMax + dx,
        yMin: yMin + dy,
        yMax: yMax + dy,
      );

  /// Zooms by [factor] (above 1 zooms in) around the graph point
  /// ([focusX], [focusY]), which stays where it is on screen.
  GraphViewport zoom(double factor, {double? focusX, double? focusY}) {
    assert(factor > 0, 'factor must be positive');
    final fx = focusX ?? center.x;
    final fy = focusY ?? center.y;
    return GraphViewport(
      xMin: fx - (fx - xMin) / factor,
      xMax: fx + (xMax - fx) / factor,
      yMin: fy - (fy - yMin) / factor,
      yMax: fy + (yMax - fy) / factor,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GraphViewport &&
      other.xMin == xMin &&
      other.xMax == xMax &&
      other.yMin == yMin &&
      other.yMax == yMax;

  @override
  int get hashCode => Object.hash(xMin, xMax, yMin, yMax);

  @override
  String toString() => 'GraphViewport(x: $xMin…$xMax, y: $yMin…$yMax)';
}

/// A readable grid step for a [span] split into about [targetCount]
/// parts: 1, 2 or 5 times a power of ten.
double niceStep(double span, {double targetCount = 10}) {
  assert(span > 0 && targetCount > 0);
  final raw = span / targetCount;
  final magnitude =
      math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final fraction = raw / magnitude;
  final nice = fraction < 1.5
      ? 1
      : fraction < 3.5
          ? 2
          : fraction < 7.5
              ? 5
              : 10;
  return nice * magnitude;
}

/// Formats [value] for a tick label: no trailing zeros, no floating-point
/// noise, and a true minus sign (−).
String formatGraphNumber(num value, {double? step}) {
  var decimals = 6;
  if (step != null && step > 0) {
    // As many decimals as the step needs: 0.25 → 2, 0.5 → 1, 5 → 0.
    decimals = 0;
    while (decimals < 10) {
      final scaled = step * math.pow(10, decimals);
      if ((scaled - scaled.roundToDouble()).abs() <
          1e-6 * math.max(1, scaled)) {
        break;
      }
      decimals++;
    }
  }
  var text = value.toStringAsFixed(decimals);
  if (text.contains('.')) {
    text =
        text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  if (text == '-0') text = '0';
  return text.replaceFirst('-', '−');
}
