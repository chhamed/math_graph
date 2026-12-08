import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'expression.dart';

/// Where a label sits around its anchor. [auto] lets the graph choose a
/// spot that stays inside the plot.
enum LabelPosition {
  auto,
  above,
  aboveRight,
  right,
  belowRight,
  below,
  belowLeft,
  left,
  aboveLeft,
  center,
}

/// Something drawn on a `MathGraph`.
///
/// Coordinates are always in graph units, written as [Offset]s whose `dx`
/// is x and `dy` is y (upwards).
sealed class GraphElement {
  const GraphElement();
}

/// The graph of a function y = f(x).
///
/// ```dart
/// FunctionPlot('x^2 - 4')
/// FunctionPlot('a sin(x)', parameters: {'a': 2}, label: 'y = 2 sin x')
/// FunctionPlot.fn((x) => x * x, description: 'x squared')
/// ```
///
/// The curve is sampled about twice per pixel, breaks where the function
/// is undefined or jumps (an asymptote, as in `1/x`), and reaches the
/// exact edge of its domain (as in `sqrt(4 - x^2)`).
class FunctionPlot extends GraphElement {
  /// Plots a formula in the syntax of [MathExpression].
  ///
  /// Throws a [FormatException] when [expression] is not valid.
  FunctionPlot(
    String expression, {
    Map<String, num> parameters = const {},
    this.label,
    this.color,
    this.dashed = false,
    this.strokeWidth,
    this.from,
    this.to,
  })  : function =
            MathExpression.parse(expression, parameters: parameters).call,
        description = 'y = $expression';

  /// Plots a Dart function.
  const FunctionPlot.fn(
    this.function, {
    this.description,
    this.label,
    this.color,
    this.dashed = false,
    this.strokeWidth,
    this.from,
    this.to,
  });

  /// The function to draw.
  final double Function(double x) function;

  /// A text description of the function, read by screen readers.
  final String? description;

  /// Shown in the legend under the graph.
  final String? label;

  /// The curve's color; by default the next color of the palette.
  final Color? color;

  /// Draws the curve as a dashed line.
  final bool dashed;

  /// Line thickness; by default `MathGraphStyle.strokeWidth`.
  final double? strokeWidth;

  /// Restricts the curve to x ≥ [from].
  final double? from;

  /// Restricts the curve to x ≤ [to].
  final double? to;
}

/// A curve traced by a point (x(t), y(t)) as t goes from [from] to [to].
///
/// ```dart
/// ParametricPlot('3cos(t)', '2sin(t)', label: 'ellipse')
/// ParametricPlot('t - sin(t)', '1 - cos(t)', from: 0, to: 4 * pi)
/// ```
class ParametricPlot extends GraphElement {
  /// Plots two formulas of `t`, in the syntax of [MathExpression].
  ///
  /// Throws a [FormatException] when a formula is not valid.
  ParametricPlot(
    String x,
    String y, {
    Map<String, num> parameters = const {},
    this.from = 0,
    this.to = 2 * math.pi,
    this.label,
    this.color,
    this.dashed = false,
    this.strokeWidth,
  })  : x = MathExpression.parse(x, parameters: parameters, variable: 't').call,
        y = MathExpression.parse(y, parameters: parameters, variable: 't').call,
        description = 'x = $x, y = $y';

  /// Plots two Dart functions of t.
  const ParametricPlot.fn(
    this.x,
    this.y, {
    this.from = 0,
    this.to = 2 * math.pi,
    this.description,
    this.label,
    this.color,
    this.dashed = false,
    this.strokeWidth,
  });

  final double Function(double t) x;
  final double Function(double t) y;

  /// The first value of t; 0 by default.
  final double from;

  /// The last value of t; 2π by default.
  final double to;

  /// A text description of the curve, read by screen readers.
  final String? description;

  /// Shown in the legend under the graph.
  final String? label;

  /// The curve's color; by default the next color of the palette.
  final Color? color;
  final bool dashed;
  final double? strokeWidth;
}

/// A polar curve r = f(θ) as θ goes from [from] to [to].
///
/// ```dart
/// PolarPlot('1 + cos(θ)', label: 'cardioid')
/// PolarPlot('2sin(3θ)', label: 'rose')
/// ```
class PolarPlot extends GraphElement {
  /// Plots a formula of `theta` (or `θ`), in the syntax of
  /// [MathExpression].
  ///
  /// Throws a [FormatException] when [expression] is not valid.
  PolarPlot(
    String expression, {
    Map<String, num> parameters = const {},
    this.from = 0,
    this.to = 2 * math.pi,
    this.label,
    this.color,
    this.dashed = false,
    this.strokeWidth,
  })  : radius = MathExpression.parse(
          expression,
          parameters: parameters,
          variable: 'theta',
        ).call,
        description = 'r = $expression';

  /// Plots a Dart function of θ.
  const PolarPlot.fn(
    this.radius, {
    this.from = 0,
    this.to = 2 * math.pi,
    this.description,
    this.label,
    this.color,
    this.dashed = false,
    this.strokeWidth,
  });

  /// The distance from the origin at angle θ, in radians.
  final double Function(double theta) radius;

  /// The first angle; 0 by default.
  final double from;

  /// The last angle; 2π by default.
  final double to;

  /// A text description of the curve, read by screen readers.
  final String? description;

  /// Shown in the legend under the graph.
  final String? label;

  /// The curve's color; by default the next color of the palette.
  final Color? color;
  final bool dashed;
  final double? strokeWidth;
}

/// The tangent to y = f(x) at x = [at], drawn across the view, with the
/// point of contact.
///
/// ```dart
/// FunctionPlot('x^2'),
/// TangentLine('x^2', at: 1, label: 'slope 2'),
/// ```
///
/// The slope is estimated numerically; nothing is drawn where the function
/// has no finite derivative.
class TangentLine extends GraphElement {
  /// The tangent to a formula in the syntax of [MathExpression].
  ///
  /// Throws a [FormatException] when [expression] is not valid.
  TangentLine(
    String expression, {
    required this.at,
    Map<String, num> parameters = const {},
    this.label,
    this.color,
    this.dashed = false,
    this.showPoint = true,
  }) : function = MathExpression.parse(expression, parameters: parameters).call;

  /// The tangent to a Dart function.
  const TangentLine.fn(
    this.function, {
    required this.at,
    this.label,
    this.color,
    this.dashed = false,
    this.showPoint = true,
  });

  final double Function(double x) function;

  /// Where the tangent touches the curve.
  final double at;

  /// Text drawn beside the point of contact, such as "slope 2".
  final String? label;

  /// By default the next color of the palette.
  final Color? color;
  final bool dashed;

  /// Marks the point of contact.
  final bool showPoint;

  /// The point of contact (at, f(at)).
  Offset get point => Offset(at, function(at));

  /// The slope of the tangent: NaN where the function has no finite
  /// derivative.
  double get slope => numericDerivative(function, at);
}

/// How a [RiemannSum] picks the height of each strip.
enum RiemannRule {
  /// The value at the left end of each strip.
  left,

  /// The value at the right end of each strip.
  right,

  /// The value in the middle of each strip.
  midpoint,

  /// Trapezoids joining the values at both ends.
  trapezoid,
}

/// Rectangles (or trapezoids) that approximate the area under y = f(x)
/// over [from]–[to] with [count] strips.
///
/// ```dart
/// final sum = RiemannSum('x^2', from: 0, to: 2, count: 8);
/// MathGraph(
///   elements: [sum, FunctionPlot('x^2')],
///   caption: 'Sum = ${sum.value.toStringAsFixed(3)}',
///   ...
/// )
/// ```
class RiemannSum extends GraphElement {
  /// Strips under a formula in the syntax of [MathExpression].
  ///
  /// Throws a [FormatException] when [expression] is not valid.
  RiemannSum(
    String expression, {
    required this.from,
    required this.to,
    this.count = 8,
    this.rule = RiemannRule.left,
    Map<String, num> parameters = const {},
    this.color,
    this.opacity = 0.25,
  })  : assert(count > 0),
        function =
            MathExpression.parse(expression, parameters: parameters).call;

  /// Strips under a Dart function.
  const RiemannSum.fn(
    this.function, {
    required this.from,
    required this.to,
    this.count = 8,
    this.rule = RiemannRule.left,
    this.color,
    this.opacity = 0.25,
  }) : assert(count > 0);

  final double Function(double x) function;
  final double from;
  final double to;

  /// The number of strips.
  final int count;
  final RiemannRule rule;

  /// By default the first color of the palette.
  final Color? color;
  final double opacity;

  /// The width of each strip.
  double get stripWidth => (to - from) / count;

  /// The heights at both ends of strip [i], following [rule]. Left and
  /// right rules give the same height twice.
  (double, double) heights(int i) {
    final a = from + i * stripWidth;
    final b = a + stripWidth;
    return switch (rule) {
      RiemannRule.left => (function(a), function(a)),
      RiemannRule.right => (function(b), function(b)),
      RiemannRule.midpoint => (function((a + b) / 2), function((a + b) / 2)),
      RiemannRule.trapezoid => (function(a), function(b)),
    };
  }

  /// The approximate area: the sum of the signed areas of the strips. NaN
  /// when the function is undefined at a sample point.
  double get value {
    var total = 0.0;
    for (var i = 0; i < count; i++) {
      final (l, r) = heights(i);
      total += (l + r) / 2 * stripWidth;
    }
    return total;
  }
}

/// Text placed anywhere on the graph, such as a region name or a formula.
class GraphText extends GraphElement {
  const GraphText(
    this.position,
    this.text, {
    this.color,
    this.style,
    this.labelPosition = LabelPosition.center,
  });

  /// The anchor, in graph units.
  final Offset position;
  final String text;

  /// By default the axis color.
  final Color? color;

  /// Merged over the graph's label style.
  final TextStyle? style;

  /// Where the text sits around [position]; centered on it by default.
  final LabelPosition labelPosition;
}

/// Straight segments through [points]: measured data or a piecewise-linear
/// graph.
class PolylinePlot extends GraphElement {
  const PolylinePlot(
    this.points, {
    this.label,
    this.color,
    this.dashed = false,
    this.strokeWidth,
  });

  final List<Offset> points;

  /// Shown in the legend under the graph.
  final String? label;

  /// The line's color; by default the next color of the palette.
  final Color? color;
  final bool dashed;
  final double? strokeWidth;
}

/// A marked point, optionally labelled.
class PointMarker extends GraphElement {
  const PointMarker(
    this.position, {
    this.label,
    this.color,
    this.open = false,
    this.radius = 5,
    this.labelPosition = LabelPosition.auto,
  });

  /// Where the point is, in graph units.
  final Offset position;

  /// Text drawn beside the point, such as "A" or "(2, 3)".
  final String? label;

  /// By default the first color of the palette.
  final Color? color;

  /// Draws a hollow circle: an excluded point, such as the open end of a
  /// piecewise function.
  final bool open;
  final double radius;
  final LabelPosition labelPosition;
}

/// A dashed reference line across the whole view: an asymptote, a mean, a
/// threshold.
class GuideLine extends GraphElement {
  /// The vertical line x = [value].
  const GuideLine.vertical(this.value, {this.label, this.color})
      : isVertical = true;

  /// The horizontal line y = [value].
  const GuideLine.horizontal(this.value, {this.label, this.color})
      : isVertical = false;

  final double value;
  final bool isVertical;

  /// Text drawn at the end of the line, such as "x = 2".
  final String? label;
  final Color? color;
}

/// The area between a function and the x-axis (or a second function) over
/// [from]–[to]: an integral, a probability under a density curve, the area
/// between two curves.
class ShadedArea extends GraphElement {
  /// The area between the formula [expression] and the x-axis.
  ShadedArea(
    String expression, {
    required this.from,
    required this.to,
    String? lowerExpression,
    Map<String, num> parameters = const {},
    this.color,
    this.opacity = 0.22,
  })  : upper = MathExpression.parse(expression, parameters: parameters).call,
        lower = lowerExpression == null
            ? null
            : MathExpression.parse(lowerExpression, parameters: parameters)
                .call;

  /// The area between the Dart function [upper] and the x-axis, or
  /// [lower] when given.
  const ShadedArea.fn(
    this.upper, {
    required this.from,
    required this.to,
    this.lower,
    this.color,
    this.opacity = 0.22,
  });

  final double Function(double x) upper;

  /// The other boundary; the x-axis (y = 0) when null.
  final double Function(double x)? lower;
  final double from;
  final double to;

  /// By default the first color of the palette.
  final Color? color;
  final double opacity;
}

/// A filled polygon: a feasible region, a triangle, a set.
class PolygonArea extends GraphElement {
  const PolygonArea(this.points, {this.color, this.opacity = 0.18});

  final List<Offset> points;

  /// By default the first color of the palette.
  final Color? color;
  final double opacity;
}

/// An arrow from [from] to [to]: a vector.
class VectorArrow extends GraphElement {
  const VectorArrow({
    required this.from,
    required this.to,
    this.label,
    this.color,
    this.dashed = false,
    this.labelPosition = LabelPosition.auto,
  });

  /// An arrow from the origin to [to].
  const VectorArrow.fromOrigin(
    this.to, {
    this.label,
    this.color,
    this.dashed = false,
    this.labelPosition = LabelPosition.auto,
  }) : from = Offset.zero;

  final Offset from;
  final Offset to;

  /// Text such as "u" or "u + v". With [LabelPosition.auto] it sits beside
  /// the middle of the arrow; any other position puts it at the tip.
  final String? label;

  /// By default the first color of the palette.
  final Color? color;
  final bool dashed;
  final LabelPosition labelPosition;
}

/// A vertical bar from zero to [height], centered on [x]: histograms and
/// probability distributions.
class BarMark extends GraphElement {
  const BarMark({
    required this.x,
    required this.height,
    this.width = 1,
    this.color,
  });

  final double x;
  final double height;
  final double width;

  /// By default the first color of the palette.
  final Color? color;
}

/// A custom axis label that replaces the automatic numbers on its axis,
/// such as "π/2" at 1.5708 or "Mon" at 1.
class AxisTick {
  const AxisTick(this.value, this.label);

  final double value;
  final String label;
}
