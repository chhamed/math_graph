import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:math_graph/math_graph.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  var _mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
          colorSchemeSeed: const Color(0xFF3D5AFE),
          brightness: brightness,
        );
    return MaterialApp(
      title: 'math_graph',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: _mode,
      home: Scaffold(
        appBar: AppBar(
          title: const Text('math_graph'),
          actions: [
            IconButton(
              tooltip: 'Toggle dark mode',
              icon: Icon(
                _mode == ThemeMode.light ? Icons.dark_mode : Icons.light_mode,
              ),
              onPressed: () => setState(
                () => _mode =
                    _mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light,
              ),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                _Section(
                    'Playground',
                    'Type a formula, drag the sliders, then pan and zoom. '
                        'Hover (or long-press) to read values.',
                    Playground()),
                _Section('Tangent line', 'Move the point of contact',
                    TangentExample()),
                _Section('Riemann sums', 'More strips, better estimate',
                    RiemannExample()),
                _Section('Area under a curve', null, AreaExample()),
                _Section('Asymptotes', null, AsymptoteExample()),
                _Section(
                    'Circles stay round', 'equalScale: true', CircleExample()),
                _Section('Polar and parametric curves', null, CurvesExample()),
                _Section('Vectors', null, VectorExample()),
                _Section('Trigonometry', 'Custom π ticks', TrigExample()),
                _Section('Statistics', 'Bars with a density curve',
                    StatisticsExample()),
                _Section('Number lines', null, NumberLineExample()),
                _Section('Tap to place points', null, TapExample()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.subtitle, this.child);

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleLarge),
          if (subtitle != null) Text(subtitle!, style: text.bodyMedium),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// A formula field, two parameter sliders and an interactive graph.
class Playground extends StatefulWidget {
  const Playground({super.key});

  @override
  State<Playground> createState() => _PlaygroundState();
}

class _PlaygroundState extends State<Playground> {
  final _controller = MathGraphController(const GraphViewport.symmetric(6, 4));
  final _formula = TextEditingController(text: 'a sin(b x)');
  double _a = 2;
  double _b = 1;

  @override
  void dispose() {
    _controller.dispose();
    _formula.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parameters = {'a': _a, 'b': _b};
    final valid =
        MathExpression.tryParse(_formula.text, parameters: parameters) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _formula,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'y =',
            border: const OutlineInputBorder(),
            errorText: valid ? null : 'Not a valid formula',
            helperText: 'Use x, a, b, π, √, ², sin, ln, abs, ^ …',
          ),
        ),
        _slider('a', _a, (v) => setState(() => _a = v)),
        _slider('b', _b, (v) => setState(() => _b = v)),
        MathGraph(
          controller: _controller,
          interactive: true,
          trace: true,
          elements: [
            if (valid)
              FunctionPlot(
                _formula.text,
                parameters: parameters,
                label: 'y = ${_formula.text}',
              ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _controller.reset,
            icon: const Icon(Icons.center_focus_strong),
            label: const Text('Reset view'),
          ),
        ),
      ],
    );
  }

  Widget _slider(String name, double value, ValueChanged<double> onChanged) =>
      Row(
        children: [
          SizedBox(
              width: 72, child: Text('$name = ${value.toStringAsFixed(1)}')),
          Expanded(
            child: Slider(value: value, min: -5, max: 5, onChanged: onChanged),
          ),
        ],
      );
}

class TangentExample extends StatefulWidget {
  const TangentExample({super.key});

  @override
  State<TangentExample> createState() => _TangentExampleState();
}

class _TangentExampleState extends State<TangentExample> {
  double _a = -1.5;

  @override
  Widget build(BuildContext context) {
    final tangent = TangentLine('x³ − 3x', at: _a);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MathGraph(
          viewport: const GraphViewport.symmetric(3, 4),
          trace: true,
          elements: [
            FunctionPlot('x³ − 3x', label: 'f(x) = x³ − 3x'),
            tangent,
          ],
          caption: 'f′(${_a.toStringAsFixed(2)}) = '
              '${tangent.slope.toStringAsFixed(2)}',
        ),
        Slider(
          value: _a,
          min: -2.5,
          max: 2.5,
          onChanged: (v) => setState(() => _a = v),
        ),
      ],
    );
  }
}

class RiemannExample extends StatefulWidget {
  const RiemannExample({super.key});

  @override
  State<RiemannExample> createState() => _RiemannExampleState();
}

class _RiemannExampleState extends State<RiemannExample> {
  double _count = 4;
  var _rule = RiemannRule.left;

  @override
  Widget build(BuildContext context) {
    final sum = RiemannSum(
      'x²/2 + 1',
      from: 0,
      to: 3,
      count: _count.round(),
      rule: _rule,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<RiemannRule>(
          segments: [
            for (final rule in RiemannRule.values)
              ButtonSegment(value: rule, label: Text(rule.name)),
          ],
          selected: {_rule},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _rule = s.first),
        ),
        const SizedBox(height: 12),
        MathGraph(
          viewport:
              const GraphViewport(xMin: -0.5, xMax: 3.5, yMin: -0.5, yMax: 6),
          elements: [
            sum,
            FunctionPlot('x²/2 + 1', label: 'y = x²/2 + 1'),
          ],
          caption: '${_count.round()} strips: '
              '${sum.value.toStringAsFixed(4)}   exact area: 7.5',
        ),
        Slider(
          value: _count,
          min: 1,
          max: 40,
          divisions: 39,
          label: '${_count.round()}',
          onChanged: (v) => setState(() => _count = v),
        ),
      ],
    );
  }
}

class AreaExample extends StatelessWidget {
  const AreaExample({super.key});

  @override
  Widget build(BuildContext context) => MathGraph(
        viewport: const GraphViewport(xMin: -1, xMax: 3, yMin: -1, yMax: 5),
        elements: [
          ShadedArea('x^2', from: 0, to: 2),
          FunctionPlot('x^2', label: 'y = x²'),
          const PointMarker(Offset(2, 4), label: '(2, 4)'),
          const GraphText(Offset(1.45, 0.8), 'A = 8/3'),
        ],
        caption: 'The shaded area is ∫₀² x² dx = 8/3.',
      );
}

class AsymptoteExample extends StatelessWidget {
  const AsymptoteExample({super.key});

  @override
  Widget build(BuildContext context) => MathGraph(
        viewport: const GraphViewport.symmetric(5),
        interactive: true,
        elements: [
          const GuideLine.vertical(1, label: 'x = 1'),
          const GuideLine.horizontal(2, label: 'y = 2'),
          FunctionPlot('2 + 1/(x - 1)', label: 'y = 2 + 1/(x − 1)'),
        ],
      );
}

class CircleExample extends StatelessWidget {
  const CircleExample({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return MathGraph(
      viewport: const GraphViewport.symmetric(4),
      equalScale: true,
      elements: [
        FunctionPlot('sqrt(9 - x^2)', color: color, label: 'x² + y² = 9'),
        FunctionPlot('-sqrt(9 - x^2)', color: color),
        const PointMarker(Offset(0, 0), label: 'O'),
        const VectorArrow.fromOrigin(Offset(2.1213, 2.1213), label: 'r = 3'),
      ],
    );
  }
}

class CurvesExample extends StatelessWidget {
  const CurvesExample({super.key});

  @override
  Widget build(BuildContext context) => MathGraph(
        viewport: const GraphViewport.symmetric(3.5, 2.5),
        equalScale: true,
        elements: [
          ParametricPlot('3cos(t)', '2sin(t)',
              label: 'x = 3 cos t, y = 2 sin t'),
          PolarPlot('2sin(3θ)', from: 0, to: math.pi, label: 'r = 2 sin 3θ'),
        ],
      );
}

class VectorExample extends StatelessWidget {
  const VectorExample({super.key});

  @override
  Widget build(BuildContext context) => const MathGraph(
        viewport: GraphViewport(xMin: -1, xMax: 6, yMin: -1, yMax: 5),
        equalScale: true,
        elements: [
          PolygonArea([Offset(0, 0), Offset(3, 1), Offset(4, 4), Offset(1, 3)]),
          VectorArrow.fromOrigin(Offset(3, 1), label: 'u'),
          VectorArrow.fromOrigin(Offset(1, 3), label: 'v'),
          VectorArrow.fromOrigin(
            Offset(4, 4),
            label: 'u + v',
            color: Color(0xFFE4572E),
          ),
          VectorArrow(from: Offset(3, 1), to: Offset(4, 4), dashed: true),
          VectorArrow(from: Offset(1, 3), to: Offset(4, 4), dashed: true),
        ],
      );
}

class TrigExample extends StatelessWidget {
  const TrigExample({super.key});

  @override
  Widget build(BuildContext context) => MathGraph(
        viewport: const GraphViewport(
          xMin: -0.5,
          xMax: 2 * math.pi + 0.5,
          yMin: -1.5,
          yMax: 1.5,
        ),
        xTicks: const [
          AxisTick(math.pi / 2, 'π/2'),
          AxisTick(math.pi, 'π'),
          AxisTick(3 * math.pi / 2, '3π/2'),
          AxisTick(2 * math.pi, '2π'),
        ],
        elements: [
          FunctionPlot('sin(x)', label: 'sin x'),
          FunctionPlot('cos(x)', label: 'cos x', dashed: true),
          const PointMarker(Offset(math.pi / 4, 0.7071), label: 'sin = cos'),
        ],
      );
}

class StatisticsExample extends StatelessWidget {
  const StatisticsExample({super.key});

  static double _binomial(int n, int k, double p) {
    var c = 1.0;
    for (var i = 0; i < k; i++) {
      c = c * (n - i) / (i + 1);
    }
    return c * math.pow(p, k) * math.pow(1 - p, n - k);
  }

  @override
  Widget build(BuildContext context) {
    const n = 10, p = 0.5;
    final mean = n * p, sd = math.sqrt(n * p * (1 - p));
    return MathGraph(
      viewport: const GraphViewport(xMin: -0.5, xMax: 10.5, yMin: 0, yMax: 0.3),
      xStep: 1,
      yStep: 0.05,
      xLabel: 'k',
      yLabel: 'P',
      elements: [
        for (var k = 0; k <= n; k++)
          BarMark(x: k.toDouble(), height: _binomial(n, k, p), width: 0.8),
        FunctionPlot.fn(
          (x) =>
              math.exp(-math.pow(x - mean, 2) / (2 * sd * sd)) /
              (sd * math.sqrt(2 * math.pi)),
          description: 'normal density',
          label: 'Normal approximation',
          color: const Color(0xFFE4572E),
        ),
        GuideLine.vertical(mean, label: 'μ = 5'),
      ],
    );
  }
}

class NumberLineExample extends StatelessWidget {
  const NumberLineExample({super.key});

  @override
  Widget build(BuildContext context) => const Column(
        children: [
          NumberLine(
            min: -5,
            max: 5,
            intervals: [NumberLineInterval(-2, 3, includeTo: false)],
            caption: '−2 ≤ x < 3',
          ),
          SizedBox(height: 16),
          NumberLine(
            min: -5,
            max: 5,
            intervals: [
              NumberLineInterval.below(-1, inclusive: false, label: 'x < −1'),
              NumberLineInterval.above(2, label: 'x ≥ 2'),
            ],
            points: [NumberLinePoint(0, label: '0')],
          ),
        ],
      );
}

class TapExample extends StatefulWidget {
  const TapExample({super.key});

  @override
  State<TapExample> createState() => _TapExampleState();
}

class _TapExampleState extends State<TapExample> {
  final _points = <Offset>[];

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MathGraph(
            viewport: const GraphViewport.symmetric(5),
            onTap: (p) => setState(() => _points.add(
                  Offset(p.dx.roundToDouble(), p.dy.roundToDouble()),
                )),
            elements: [
              if (_points.length >= 3) PolygonArea(_points),
              for (final (i, p) in _points.indexed)
                PointMarker(p, label: String.fromCharCode(65 + i % 26)),
            ],
            caption: _points.isEmpty
                ? 'Tap the graph: points snap to whole numbers.'
                : _points
                    .map((p) => '(${p.dx.round()}, ${p.dy.round()})')
                    .join('  '),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _points.isEmpty ? null : () => setState(_points.clear),
              child: const Text('Clear'),
            ),
          ),
        ],
      );
}
