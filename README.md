# math_graph

[![pub package](https://img.shields.io/pub/v/math_graph.svg)](https://pub.dev/packages/math_graph)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/chhamed/math_graph/blob/main/LICENSE)

Interactive math graphs for Flutter. Plot functions from plain-text formulas like `"x² − 4"`, draw tangents, Riemann sums, polar and parametric curves, vectors and number lines, and let users pan, zoom and trace values.

Made for education apps, calculators and anything that needs to show **math**, not just data.

**[Try the live demo](https://chhamed.github.io/math_graph/)**: every example runs in your browser.

| Web: type, slide, zoom, pan | Android: pinch to zoom |
| :---: | :---: |
| <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/doc/demo/web_playground.gif" alt="Web demo: changing a and b with sliders, typing a new formula, zooming with the mouse wheel, panning and double-clicking to reset" width="460"> | <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/doc/demo/android_playground.gif" alt="Android demo: sliders, typing a formula, pinch to zoom, pan and double tap to reset" width="260"> |
| **Web: every example, light and dark** | **Android: every example, light and dark** |
| <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/doc/demo/web_gallery.gif" alt="Scrolling through all examples on web, then switching to dark mode" width="460"> | <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/doc/demo/android_gallery.gif" alt="Scrolling through all examples on Android, then switching to dark mode" width="260"> |

<p align="center">
  <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/doc/demo/web_calculus.gif" alt="Moving a tangent line, tracing values with the mouse, changing the number of Riemann strips and tapping to place points" width="460">
  <br>
  <em>Tangent lines, tracing, Riemann sums and tap to place points</em>
</p>

| Tangent line and trace | Riemann sums | Polar and parametric |
| :---: | :---: | :---: |
| <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/screenshots/tangent.png" alt="Tangent to x cubed minus 3x, with the trace box showing x and y" width="260"> | <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/screenshots/riemann_sums.png" alt="Twelve midpoint rectangles under a parabola" width="260"> | <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/screenshots/polar_parametric.png" alt="An ellipse drawn parametrically and a three-petal rose drawn in polar coordinates" width="260"> |
| **Asymptotes** | **Area under a curve** | **Circles stay round** |
| :---: | :---: | :---: |
| <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/screenshots/asymptotes.png" alt="Graph of 2 + 1/(x - 1) with dashed asymptotes" width="260"> | <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/screenshots/area.png" alt="Shaded area under y = x squared from 0 to 2" width="260"> | <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/screenshots/circle.png" alt="A circle of radius 3 drawn with equal scale" width="260"> |
| **Vectors** | **Statistics** | **Number lines** |
| <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/screenshots/vectors.png" alt="Vectors u, v and u + v with a parallelogram" width="260"> | <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/screenshots/statistics.png" alt="Binomial bars with a normal curve" width="260"> | <img src="https://raw.githubusercontent.com/chhamed/math_graph/main/screenshots/number_lines.png" alt="Number lines showing intervals and rays" width="260"> |

## Features

- **Formulas as text**: `"2x^2 - 3x + 1"`, `"√(9 − x²)"`, `"a sin(b x)"`, with implicit multiplication, parameters, 20 functions and textbook symbols (π, θ, √, ², ×, −). Or pass a Dart function.
- **Correct math rendering**: curves break at asymptotes (`1/x` never draws a false vertical line) and reach the exact edge of their domain.
- **Calculus**: tangent lines with their slope, and Riemann sums (left, right, midpoint, trapezoid) with their value.
- **Polar and parametric curves**: `PolarPlot('2sin(3θ)')`, `ParametricPlot('3cos(t)', '2sin(t)')`.
- **Pan, zoom and trace**: drag, pinch, mouse wheel and trackpad, with zoom limits and double tap to reset. Hover (or long-press) to read the value of every curve. A controller drives the view from code.
- **Tap to place**: `onTap` gives you the graph coordinates of a tap, so students can place points.
- **Everything a lesson needs**: curves, points (filled or open), shaded areas (under or between curves), polygons, vectors, guide lines, bars, free text and custom axis labels like π/2.
- **Equal scale** so circles stay circles.
- **Number lines** with intervals, open and closed endpoints, and rays.
- **Light and dark mode** out of the box, with every color customizable.
- **Accessible**: each graph describes itself to screen readers.
- **Zero dependencies**, no WebView and no Material dependency: pure Flutter painting on Android, iOS, web, macOS, Windows and Linux.

## Installation

```bash
flutter pub add math_graph
```

## Quick start

```dart
import 'package:math_graph/math_graph.dart';

MathGraph(
  viewport: const GraphViewport.symmetric(5),
  interactive: true,
  elements: [
    FunctionPlot('x^2 - 4', label: 'y = x² − 4'),
    const PointMarker(Offset(2, 0), label: 'A'),
  ],
)
```

`GraphViewport.symmetric(5)` shows x and y from −5 to 5. Coordinates are graph units, written as `Offset(x, y)`.

## Examples

### Area under a curve

```dart
MathGraph(
  viewport: const GraphViewport(xMin: -1, xMax: 3, yMin: -1, yMax: 5),
  elements: [
    ShadedArea('x^2', from: 0, to: 2),
    FunctionPlot('x^2', label: 'y = x²'),
  ],
  caption: '∫₀² x² dx = 8/3',
)
```

Shade between two curves with `lowerExpression: 'x'`, or use `ShadedArea.fn` with Dart functions.

### Asymptotes

```dart
MathGraph(
  viewport: const GraphViewport.symmetric(5),
  elements: [
    const GuideLine.vertical(1, label: 'x = 1'),
    const GuideLine.horizontal(2, label: 'y = 2'),
    FunctionPlot('2 + 1/(x - 1)'),
  ],
)
```

### Tangent lines

```dart
MathGraph(
  viewport: const GraphViewport.symmetric(3, 4),
  trace: true,
  elements: [
    FunctionPlot('x³ − 3x'),
    TangentLine('x³ − 3x', at: a, label: 'P'),
  ],
)
```

`TangentLine(...).slope` gives the slope, for a caption such as `f′(a) = 3.75`.

### Riemann sums

```dart
final sum = RiemannSum('x²/2 + 1', from: 0, to: 3, count: 12, rule: RiemannRule.midpoint);

MathGraph(
  viewport: const GraphViewport(xMin: -0.5, xMax: 3.5, yMin: -0.5, yMax: 6),
  elements: [sum, FunctionPlot('x²/2 + 1')],
  caption: 'Estimate: ${sum.value.toStringAsFixed(4)}',
)
```

### Polar and parametric curves

```dart
MathGraph(
  viewport: const GraphViewport.symmetric(3.5, 2.5),
  equalScale: true,
  elements: [
    ParametricPlot('3cos(t)', '2sin(t)', label: 'ellipse'),
    PolarPlot('2sin(3θ)', to: math.pi, label: 'rose'),
  ],
)
```

Parametric formulas use `t`, polar formulas use `θ` (or `theta`). Both run from 0 to 2π unless you set `from` and `to`.

### Tracing and tapping

```dart
MathGraph(
  viewport: const GraphViewport.symmetric(5),
  trace: true,                              // hover or long-press to read values
  onTap: (point) => setState(() => points.add(point)),
  elements: [
    FunctionPlot('x^2 - 4'),
    for (final p in points) PointMarker(p),
  ],
)
```

### Parameters

Great for sliders: the formula stays the same and only the values change.

```dart
FunctionPlot('a sin(b x)', parameters: {'a': amplitude, 'b': frequency})
```

### A circle with equal scale

```dart
MathGraph(
  viewport: const GraphViewport.symmetric(4),
  equalScale: true,
  elements: [
    FunctionPlot('sqrt(9 - x^2)', color: Colors.indigo),
    FunctionPlot('-sqrt(9 - x^2)', color: Colors.indigo),
  ],
)
```

### Vectors

```dart
const MathGraph(
  viewport: GraphViewport(xMin: -1, xMax: 6, yMin: -1, yMax: 5),
  elements: [
    VectorArrow.fromOrigin(Offset(3, 1), label: 'u'),
    VectorArrow.fromOrigin(Offset(1, 3), label: 'v'),
    VectorArrow.fromOrigin(Offset(4, 4), label: 'u + v'),
  ],
)
```

### Custom axis labels

```dart
MathGraph(
  viewport: const GraphViewport(xMin: -0.5, xMax: 6.8, yMin: -1.5, yMax: 1.5),
  xTicks: const [AxisTick(math.pi / 2, 'π/2'), AxisTick(math.pi, 'π')],
  elements: [FunctionPlot('sin(x)')],
)
```

### Controlling the view

```dart
final controller = MathGraphController(const GraphViewport.symmetric(5));

MathGraph(controller: controller, interactive: true, elements: [...]);

controller.zoom(2);     // zoom in around the center
controller.pan(1, 0);   // move right by one unit
controller.reset();     // back to the initial view
controller.addListener(() => print(controller.viewport));
```

### Number lines

```dart
const NumberLine(
  min: -5,
  max: 5,
  intervals: [
    NumberLineInterval(-2, 3, includeTo: false), // −2 ≤ x < 3
    NumberLineInterval.above(4, inclusive: false), // x > 4
  ],
  points: [NumberLinePoint(0, label: 'O')],
)
```

A complete app with all of these is in the [`example`](https://github.com/chhamed/math_graph/tree/main/example) folder.

## Formula syntax

| Write | Meaning |
| --- | --- |
| `x` | the variable |
| `2.5`, `3e-4` | numbers |
| `pi`, `e` | constants |
| `+ - * / ^` | operators; `^` is right-associative, and `-x^2` means `-(x^2)` |
| `π` `θ` `√` `²` `³` `×` `·` `÷` `−` | textbook symbols: `"√(9 − x²)"` is `"sqrt(9 - x^2)"` |
| `2x`, `3(x + 1)`, `(x + 1)(x - 1)` | implicit multiplication |
| `sqrt` `cbrt` `abs` `exp` `ln` `log` `log2` | roots, absolute value, logarithms (`log` is base 10) |
| `sin` `cos` `tan` `asin` `acos` `atan` | trigonometry, in radians |
| `sinh` `cosh` `tanh` | hyperbolic functions |
| `floor` `ceil` `round` `sign` | rounding and sign |
| `a`, `k`, `v0` … | parameters, given in `parameters:` |

You can also use the parser on its own:

```dart
final f = MathExpression.parse('2x^2 - 3x + 1');
f(2); // 3.0

MathExpression.tryParse('2 +'); // null instead of an exception

MathExpression.parse('2t + 1', variable: 't'); // another variable name
f.derivative(2); // 5.0, the slope at x = 2
```

## Elements

| Element | Draws |
| --- | --- |
| `FunctionPlot` / `FunctionPlot.fn` | y = f(x), optionally on `from`–`to`, solid or dashed |
| `PolylinePlot` | straight segments through points |
| `PointMarker` | a filled or open point with an optional label |
| `GuideLine.vertical` / `.horizontal` | a dashed reference line |
| `ShadedArea` / `ShadedArea.fn` | the area under a curve or between two curves |
| `PolygonArea` | a filled polygon |
| `VectorArrow` / `.fromOrigin` | an arrow with an optional label |
| `BarMark` | a bar from zero, for histograms and distributions |
| `ParametricPlot` / `.fn` | the curve (x(t), y(t)) |
| `PolarPlot` / `.fn` | the polar curve r = f(θ) |
| `TangentLine` / `.fn` | the tangent to y = f(x) at a point, with the point of contact |
| `RiemannSum` / `.fn` | left, right, midpoint or trapezoid strips under a curve |
| `GraphText` | text anywhere on the graph |

## Styling

Graphs follow your app's light or dark mode automatically: they take their colors from the surrounding text color, which Material and Cupertino apps set from their theme. Override any value per graph:

```dart
MathGraph(
  viewport: const GraphViewport.symmetric(5),
  style: const MathGraphStyle(
    palette: [Colors.teal, Colors.orange],
    showGrid: false,
    strokeWidth: 3,
    border: false,
  ),
  elements: [...],
)
```

Or style every graph on a page at once with `MathGraphTheme`:

```dart
MathGraphTheme(
  style: MathGraphStyle(palette: [Theme.of(context).colorScheme.primary]),
  child: const MyLessonPage(),
)
```

The package uses only Flutter's core widgets library: it does not depend on Material, so it works in any Flutter app.

## Contributing

Issues and pull requests are welcome! If you find a bug or have an idea, please [open an issue](https://github.com/chhamed/math_graph/issues).

## License

MIT. See [LICENSE](https://github.com/chhamed/math_graph/blob/main/LICENSE).
