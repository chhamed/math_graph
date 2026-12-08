/// Interactive math graphs and number lines for Flutter: plot functions
/// from plain-text formulas, shade areas, mark points and vectors, and let
/// users pan and zoom.
library;

export 'src/controller.dart' show MathGraphController;
export 'src/elements.dart';
export 'src/expression.dart' show MathExpression;
export 'src/math_graph.dart' show MathGraph;
export 'src/number_line.dart'
    show NumberLine, NumberLineInterval, NumberLinePoint;
export 'src/style.dart' show MathGraphStyle, MathGraphTheme, ResolvedGraphStyle;
export 'src/viewport.dart' show GraphViewport, formatGraphNumber, niceStep;
