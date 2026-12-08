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
