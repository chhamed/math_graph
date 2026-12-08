## 0.2.0

* `TangentLine`: the tangent to a curve at a point, with its `slope`.
* `RiemannSum`: left, right, midpoint and trapezoid strips under a curve, with their `value`.
* `ParametricPlot` and `PolarPlot` for curves such as ellipses, cycloids, cardioids and roses.
* `GraphText` places text anywhere on the graph.
* `MathGraph.trace`: hover with a mouse, or long-press on a touch screen, to read the value of every function plot.
* `MathGraph.onTap` reports the graph coordinates of a tap.
* Formulas accept textbook symbols: `π`, `θ`, `√`, `²`, `³`, `×`, `·`, `÷` and `−`, so `"√(9 − x²)"` works.
* `MathExpression.parse` takes a `variable` name, and `MathExpression.derivative` gives the slope at a point.
* New examples and a demo of the calculus features.

## 0.1.0

* Initial release.
* `MathGraph`: functions from text formulas or Dart functions, polylines, points, guide lines, shaded areas (under or between curves), polygons, vectors, bars and custom axis labels.
* Curves break at asymptotes and reach the exact edge of their domain.
* Pan and zoom by dragging, pinching, mouse wheel and trackpad, with zoom limits, double tap to reset and `MathGraphController`.
* Equal scale, automatic grid steps, light and dark mode, screen reader descriptions.
* `NumberLine` with points, intervals and rays.
* `MathExpression`: a zero-dependency formula parser with parameters.
* `MathGraphTheme` to style every graph below it. Colors follow light and dark mode from the surrounding text color; the package uses only `package:flutter/widgets.dart`.
