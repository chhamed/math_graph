import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:math_graph/math_graph.dart';

const _lightInk = Color(0xFF1C1B1F);
const _darkInk = Color(0xFFE6E1E5);

/// A minimal app without Material: text color decides light or dark.
Widget app(Widget child, {Color ink = _lightInk}) => Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(size: Size(800, 600)),
        child: DefaultTextStyle(
          style: TextStyle(color: ink, fontSize: 14),
          child: Center(child: SizedBox(width: 400, child: child)),
        ),
      ),
    );

/// The screen position of the graph point (0, 0) when the viewport is
/// symmetric: the middle of the plot, inside the axis margins.
Offset plotCenter(WidgetTester tester) {
  final paint = tester.getRect(find
      .descendant(
        of: find.byType(MathGraph),
        matching: find.byType(CustomPaint),
      )
      .first);
  return Offset(
    paint.left + 34 + (paint.width - 50) / 2,
    paint.top + 12 + (paint.height - 34) / 2,
  );
}

ResolvedGraphStyle resolvedStyleOf(WidgetTester tester) {
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(
        of: find.byType(MathGraph),
        matching: find.byType(CustomPaint),
      ))
      .map((p) => p.painter)
      .whereType<CustomPainter>()
      .first as dynamic;
  return painter.style as ResolvedGraphStyle;
}

void main() {
  testWidgets('draws every kind of element without errors', (tester) async {
    await tester.pumpWidget(app(MathGraph(
      viewport: const GraphViewport.symmetric(5),
      elements: [
        FunctionPlot('x^2 - 4', label: 'parabola'),
        FunctionPlot('1/x', dashed: true),
        FunctionPlot.fn((x) => -x,
            label: 'line', color: const Color(0xFF00AA00)),
        ShadedArea('x^2 - 4', from: -2, to: 2),
        ShadedArea.fn((x) => 1, from: 1, to: 3, lower: (x) => -1),
        const PolylinePlot([Offset(-4, -4), Offset(0, 1), Offset(4, -4)]),
        const PolygonArea([Offset(1, 1), Offset(3, 1), Offset(2, 3)]),
        const VectorArrow.fromOrigin(Offset(3, 2), label: 'u'),
        const VectorArrow(
          from: Offset(-1, -1),
          to: Offset(-3, 2),
          label: 'v',
          labelPosition: LabelPosition.above,
        ),
        const GuideLine.vertical(2, label: 'x = 2'),
        const GuideLine.horizontal(-4),
        const PointMarker(Offset(2, 0), label: 'A'),
        const PointMarker(Offset(-2, 0), open: true),
        const PointMarker(Offset(50, 50), label: 'off screen'),
      ],
      xTicks: const [AxisTick(3.14159, 'π')],
      caption: 'A caption',
    )));
    expect(tester.takeException(), isNull);
    expect(find.text('parabola'), findsOneWidget);
    expect(find.text('line'), findsOneWidget);
    expect(find.text('A caption'), findsOneWidget);
  });

  testWidgets('describes itself to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app(MathGraph(
      viewport: const GraphViewport(xMin: -1, xMax: 3, yMin: -2, yMax: 2),
      elements: [
        FunctionPlot('x^2'),
        const PointMarker(Offset(1, 1), label: 'P'),
      ],
    )));
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Graph, x from −1 to 3, y from −2 to 2, y = x\^2, point P$'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('works in dark mode and with bars', (tester) async {
    await tester.pumpWidget(app(
      const MathGraph(
        viewport: GraphViewport(xMin: 0, xMax: 6, yMin: 0, yMax: 0.5),
        elements: [
          BarMark(x: 1, height: 0.1),
          BarMark(x: 2, height: 0.3),
          BarMark(x: 3, height: 0.4),
        ],
      ),
      ink: _darkInk,
    ));
    expect(tester.takeException(), isNull);
    final style = resolvedStyleOf(tester);
    expect(style.palette, MathGraphStyle.defaultPalette(dark: true));
    expect(style.axisColor, _darkInk);
  });

  testWidgets('MathGraphTheme styles graphs below it, the graph style wins',
      (tester) async {
    const teal = Color(0xFF009688);
    const orange = Color(0xFFFF9800);
    await tester.pumpWidget(app(const MathGraphTheme(
      style: MathGraphStyle(palette: [teal], strokeWidth: 4, showGrid: false),
      child: MathGraph(
        viewport: GraphViewport.symmetric(5),
        style: MathGraphStyle(palette: [orange]),
      ),
    )));
    final style = resolvedStyleOf(tester);
    expect(style.palette, [orange]);
    expect(style.strokeWidth, 4);
    expect(style.showGrid, isFalse);
  });

  testWidgets('light text gives the light palette and default values',
      (tester) async {
    await tester.pumpWidget(app(const MathGraph(
      viewport: GraphViewport.symmetric(5),
    )));
    final style = resolvedStyleOf(tester);
    expect(style.palette, MathGraphStyle.defaultPalette(dark: false));
    expect(style.strokeWidth, 2.5);
    expect(style.backgroundColor, isNull);
    expect(style.haloColor, const Color(0xFFFFFFFF));
  });

  testWidgets('equalScale keeps one unit the same length on both axes',
      (tester) async {
    await tester.pumpWidget(app(const MathGraph(
      viewport: GraphViewport(xMin: -2, xMax: 2, yMin: -4, yMax: 4),
      equalScale: true,
    )));
    final size = tester.getSize(find
        .descendant(
            of: find.byType(MathGraph), matching: find.byType(CustomPaint))
        .first);
    // 34 + 16 horizontal and 12 + 22 vertical are the insets.
    expect((size.height - 34) / (size.width - 50), closeTo(2, 0.01));
  });

  group('interactive', () {
    Future<MathGraphController> pumpInteractive(WidgetTester tester) async {
      final controller = MathGraphController(const GraphViewport.symmetric(5));
      addTearDown(controller.dispose);
      await tester.pumpWidget(app(MathGraph(
        controller: controller,
        interactive: true,
        elements: [FunctionPlot('sin(x)')],
      )));
      return controller;
    }

    testWidgets('dragging pans the view', (tester) async {
      final controller = await pumpInteractive(tester);
      await tester.drag(
          find.byType(GestureDetector).first, const Offset(-100, 0));
      await tester.pump(const Duration(seconds: 1));
      expect(controller.viewport.xMin, greaterThan(-5));
      expect(controller.viewport.width, closeTo(10, 1e-9));
    });

    testWidgets('the mouse wheel zooms around the pointer', (tester) async {
      final controller = await pumpInteractive(tester);
      final center = tester.getCenter(find.byType(GestureDetector).first);
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(pointer.hover(center));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, -200)));
      await tester.pump();
      expect(controller.zoomLevel, greaterThan(1));
    });

    testWidgets('pinching zooms and double tap resets', (tester) async {
      final controller = await pumpInteractive(tester);
      final center = tester.getCenter(find.byType(GestureDetector).first);
      final a =
          await tester.startGesture(center - const Offset(20, 0), pointer: 11);
      final b =
          await tester.startGesture(center + const Offset(20, 0), pointer: 12);
      await tester.pump();
      await a.moveBy(const Offset(-40, 0));
      await b.moveBy(const Offset(40, 0));
      await tester.pump();
      await a.up();
      await b.up();
      await tester.pump(const Duration(seconds: 1));
      expect(controller.zoomLevel, greaterThan(1.2));

      await tester.tap(find.byType(GestureDetector).first);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byType(GestureDetector).first);
      await tester.pumpAndSettle();
      expect(controller.viewport, const GraphViewport.symmetric(5));
    });

    testWidgets('double-clicking with a mouse resets', (tester) async {
      final controller = await pumpInteractive(tester);
      controller.zoom(3);
      await tester.pump();
      final center = tester.getCenter(find.byType(GestureDetector).first);
      for (var i = 0; i < 2; i++) {
        final g = await tester.startGesture(center,
            kind: PointerDeviceKind.mouse, pointer: 30 + i);
        await tester.pump(const Duration(milliseconds: 40));
        await g.up();
        await tester.pump(const Duration(milliseconds: 90));
      }
      await tester.pump(const Duration(seconds: 1));
      expect(controller.viewport, const GraphViewport.symmetric(5));
    });

    testWidgets('zoom stops at maxZoom', (tester) async {
      final controller = MathGraphController(const GraphViewport.symmetric(5));
      addTearDown(controller.dispose);
      await tester.pumpWidget(app(MathGraph(
        controller: controller,
        interactive: true,
        maxZoom: 4,
      )));
      final center = tester.getCenter(find.byType(GestureDetector).first);
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(pointer.hover(center));
      for (var i = 0; i < 10; i++) {
        await tester.sendEventToBinding(pointer.scroll(const Offset(0, -500)));
      }
      await tester.pump();
      expect(controller.zoomLevel, closeTo(4, 1e-9));
    });
  });

  testWidgets('a new viewport replaces the view of an uncontrolled graph',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app(const MathGraph(
      viewport: GraphViewport.symmetric(5),
    )));
    await tester.pumpWidget(app(const MathGraph(
      viewport: GraphViewport.symmetric(2),
    )));
    expect(find.bySemanticsLabel(RegExp('x from −2 to 2')), findsOneWidget);
    handle.dispose();
  });

  group('NumberLine', () {
    testWidgets('draws points, intervals and rays', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(app(const NumberLine(
        min: -5,
        max: 5,
        points: [NumberLinePoint(0, label: 'O')],
        intervals: [
          NumberLineInterval(-2, 3, includeTo: false, label: 'A'),
          NumberLineInterval.above(4, inclusive: false),
          NumberLineInterval.below(-4),
        ],
        caption: 'Solutions',
      )));
      expect(tester.takeException(), isNull);
      expect(find.text('Solutions'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(
          'Number line from −5 to 5, point O, interval from −2 included to 3 '
          'excluded, all numbers above 4, all numbers up to and including −4',
        )),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('a crowded step is replaced by a readable one', (tester) async {
      await tester
          .pumpWidget(app(const NumberLine(min: 0, max: 1000, step: 0.1)));
      expect(tester.takeException(), isNull);
    });
  });

  test('an invalid formula fails when the element is created', () {
    expect(() => FunctionPlot('x^^2'), throwsFormatException);
  });

  group('new elements', () {
    testWidgets('draw without errors and are described', (tester) async {
      await tester.pumpWidget(app(MathGraph(
        viewport: const GraphViewport.symmetric(4),
        elements: [
          ParametricPlot('3cos(t)', '2sin(t)', label: 'ellipse'),
          PolarPlot('1 + cos(θ)', label: 'cardioid'),
          PolarPlot.fn((t) => 1 / math.cos(t)),
          FunctionPlot('x^2'),
          TangentLine('x^2', at: 1, label: 'T'),
          TangentLine('sqrt(x)', at: -1),
          RiemannSum('x^2', from: 0, to: 2, count: 4),
          const GraphText(Offset(-2, 3), 'Region A'),
        ],
      )));
      expect(tester.takeException(), isNull);
      expect(find.text('ellipse'), findsOneWidget);
      expect(find.text('cardioid'), findsOneWidget);
      final label = tester
          .getSemantics(find.byType(CustomPaint).first)
          .getSemanticsData()
          .label;
      expect(label, contains('x = 3cos(t), y = 2sin(t)'));
      expect(label, contains('r = 1 + cos(θ)'));
      expect(label, contains('tangent at x = 1 with slope 2'));
      expect(label, contains('4 strips from x = 0 to 2'));
      expect(label, contains('Region A'));
    });

    test('tangent slope and point', () {
      final t = TangentLine('x^2 + 1', at: 2);
      expect(t.point, const Offset(2, 5));
      expect(t.slope, closeTo(4, 1e-4));
    });

    test('Riemann sums', () {
      RiemannSum sum(RiemannRule rule) =>
          RiemannSum('x^2', from: 0, to: 2, count: 4, rule: rule);
      // Strips of width 0.5 at 0, 0.5, 1, 1.5.
      expect(sum(RiemannRule.left).value, closeTo(1.75, 1e-12));
      expect(sum(RiemannRule.right).value, closeTo(3.75, 1e-12));
      expect(sum(RiemannRule.midpoint).value, closeTo(2.625, 1e-12));
      expect(sum(RiemannRule.trapezoid).value, closeTo(2.75, 1e-12));
      expect(
        RiemannSum('x^2',
                from: 0, to: 2, count: 2000, rule: RiemannRule.midpoint)
            .value,
        closeTo(8 / 3, 1e-6),
      );
    });

    test('parametric and polar formulas use t and θ', () {
      final p = ParametricPlot('cos(t)', 'sin(t)');
      expect(p.x(0), 1);
      expect(p.y(math.pi / 2), closeTo(1, 1e-12));
      expect(PolarPlot('2θ').radius(1), 2);
      expect(() => ParametricPlot('x', 't'), throwsFormatException);
    });
  });

  group('trace', () {
    Widget graph({bool trace = true}) => app(MathGraph(
          viewport: const GraphViewport.symmetric(5),
          trace: trace,
          elements: [FunctionPlot('x^2 - 4')],
        ));

    Finder painted() => find.descendant(
          of: find.byType(MathGraph),
          matching: find.byType(CustomPaint),
        );

    bool tracing(WidgetTester tester) => tester
        .widgetList<CustomPaint>(painted())
        .any((p) => p.foregroundPainter != null);

    testWidgets('follows a hovering mouse', (tester) async {
      await tester.pumpWidget(graph());
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(plotCenter(tester));
      await tester.pump();
      expect(tracing(tester), isTrue);
      final x = (tester
              .widgetList<CustomPaint>(painted())
              .firstWhere((p) => p.foregroundPainter != null)
              .foregroundPainter as dynamic)
          .x as double;
      expect(x, closeTo(0, 1e-6));
      await mouse.moveTo(const Offset(1, 1));
      await tester.pump();
      expect(tracing(tester), isFalse);
    });

    testWidgets('long press traces on touch', (tester) async {
      await tester.pumpWidget(graph());
      final center = tester.getCenter(find.byType(MathGraph));
      final finger = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 600));
      expect(tracing(tester), isTrue);
      await finger.up();
      await tester.pump();
      expect(tracing(tester), isFalse);
    });

    testWidgets('is off by default', (tester) async {
      await tester.pumpWidget(graph(trace: false));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.byType(MathGraph)));
      await tester.pump();
      expect(tracing(tester), isFalse);
    });
  });

  testWidgets('onTap reports graph coordinates', (tester) async {
    Offset? tapped;
    await tester.pumpWidget(app(MathGraph(
      viewport: const GraphViewport.symmetric(5),
      onTap: (p) => tapped = p,
    )));
    await tester.tapAt(plotCenter(tester));
    await tester.pump();
    expect(tapped, isNotNull);
    expect(tapped!.dx, closeTo(0, 1e-6));
    expect(tapped!.dy, closeTo(0, 1e-6));
  });
}
