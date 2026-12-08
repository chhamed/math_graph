import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:math_graph/math_graph.dart';
import 'package:math_graph/src/painter.dart';

void main() {
  group('GraphViewport', () {
    const v = GraphViewport(xMin: -4, xMax: 6, yMin: 0, yMax: 5);

    test('size and center', () {
      expect(v.width, 10);
      expect(v.height, 5);
      expect(v.center, (x: 1.0, y: 2.5));
      expect(
        const GraphViewport.symmetric(3, 2),
        const GraphViewport(xMin: -3, xMax: 3, yMin: -2, yMax: 2),
      );
    });

    test('translate', () {
      expect(
        v.translate(1, -1),
        const GraphViewport(xMin: -3, xMax: 7, yMin: -1, yMax: 4),
      );
    });

    test('zoom keeps the focus point fixed', () {
      final z = v.zoom(2, focusX: -4, focusY: 0);
      expect(z, const GraphViewport(xMin: -4, xMax: 1, yMin: 0, yMax: 2.5));
      final around = v.zoom(0.5);
      expect(around.center, v.center);
      expect(around.width, 20);
    });
  });

  group('MathGraphController', () {
    test('zooms, pans and resets', () {
      final c = MathGraphController(const GraphViewport.symmetric(5));
      c.zoom(2);
      expect(c.viewport, const GraphViewport.symmetric(2.5));
      expect(c.zoomLevel, 2);
      c.pan(1, 0);
      expect(c.viewport.xMin, -1.5);
      c.reset();
      expect(c.viewport, const GraphViewport.symmetric(5));
      c.dispose();
    });
  });

  group('niceStep', () {
    test('is 1, 2 or 5 times a power of ten', () {
      expect(niceStep(10), 1);
      expect(niceStep(20), 2);
      expect(niceStep(50), 5);
      expect(niceStep(1), closeTo(0.1, 1e-12));
      expect(niceStep(0.03), closeTo(0.002, 1e-12));
      expect(niceStep(7000), 500);
    });
  });

  group('formatGraphNumber', () {
    test('trims zeros and noise and uses a true minus sign', () {
      expect(formatGraphNumber(3), '3');
      expect(formatGraphNumber(-2.5), '−2.5');
      expect(formatGraphNumber(0.1 + 0.2), '0.3');
      expect(formatGraphNumber(-0.0000001), '0');
    });

    test('shows as many decimals as the step needs', () {
      expect(formatGraphNumber(0.25, step: 0.25), '0.25');
      expect(formatGraphNumber(0.5, step: 0.5), '0.5');
      expect(formatGraphNumber(3 * 0.1, step: 0.1), '0.3');
      expect(formatGraphNumber(1500, step: 500), '1500');
    });
  });

  group('effectiveStep', () {
    test('keeps a sensible step and replaces a crowded one', () {
      expect(effectiveStep(1, 10, 300), 1);
      expect(effectiveStep(0.01, 10, 300), niceStep(10, targetCount: 300 / 70));
      expect(effectiveStep(null, 10, 700), 1);
    });
  });

  group('plotFunctionPath', () {
    const view = GraphViewport.symmetric(5);
    const size = 100.0;
    double px(double x) => (x - view.xMin) / view.width * size;
    double py(double y) => size - (y - view.yMin) / view.height * size;

    int pieces(Path path) => path.computeMetrics().length;

    Path plot(double Function(double) f, {double from = -5, double to = 5}) =>
        plotFunctionPath(f, from, to,
            samples: 200, px: px, py: py, viewport: view);

    test('a continuous function is one piece', () {
      expect(pieces(plot((x) => x * x - 4)), 1);
    });

    test('breaks at an asymptote', () {
      expect(pieces(plot((x) => 1 / (x - 0.013))), 2);
      // Sampled exactly at the pole too.
      expect(pieces(plot((x) => 1 / x)), 2);
    });

    test('reaches the exact edge of the domain', () {
      final semicircle = MathExpression.parse('sqrt(4 - x^2)');
      final path = plot(semicircle.call);
      expect(pieces(path), 1);
      final bounds = path.getBounds();
      expect(bounds.left, closeTo(px(-2), 0.01));
      expect(bounds.right, closeTo(px(2), 0.01));
    });

    test('draws nothing where the function is undefined', () {
      expect(pieces(plot((x) => double.nan)), 0);
    });
  });
}
