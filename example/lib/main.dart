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
                    'Type a formula, drag the sliders, '
                        'then pan and zoom the graph.',
                    Playground()),
                _Section('Area under a curve', null, AreaExample()),
                _Section('Asymptotes', null, AsymptoteExample()),
                _Section(
                    'Circles stay round', 'equalScale: true', CircleExample()),
                _Section('Vectors', null, VectorExample()),
                _Section('Trigonometry', 'Custom π ticks', TrigExample()),
                _Section('Statistics', 'Bars with a density curve',
                    StatisticsExample()),
                _Section('Number lines', null, NumberLineExample()),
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
            helperText: 'Use x, a, b, pi, e, sqrt, sin, ln, abs, ^ …',
          ),
        ),
        _slider('a', _a, (v) => setState(() => _a = v)),
        _slider('b', _b, (v) => setState(() => _b = v)),
        MathGraph(
          controller: _controller,
          interactive: true,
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

class AreaExample extends StatelessWidget {
  const AreaExample({super.key});

  @override
  Widget build(BuildContext context) => MathGraph(
        viewport: const GraphViewport(xMin: -1, xMax: 3, yMin: -1, yMax: 5),
        elements: [
          ShadedArea('x^2', from: 0, to: 2),
          FunctionPlot('x^2', label: 'y = x²'),
          const PointMarker(Offset(2, 4), label: '(2, 4)'),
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
