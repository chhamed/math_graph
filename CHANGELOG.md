## 0.1.0

* Initial release.
* `MathGraph`: functions from text formulas or Dart functions, polylines, points, guide lines, shaded areas (under or between curves), polygons, vectors, bars and custom axis labels.
* Curves break at asymptotes and reach the exact edge of their domain.
* Pan and zoom by dragging, pinching, mouse wheel and trackpad, with zoom limits, double tap to reset and `MathGraphController`.
* Equal scale, automatic grid steps, light and dark mode, screen reader descriptions.
* `NumberLine` with points, intervals and rays.
* `MathExpression`: a zero-dependency formula parser with parameters.
* `MathGraphTheme` to style every graph below it. Colors follow light and dark mode from the surrounding text color; the package uses only `package:flutter/widgets.dart`.
