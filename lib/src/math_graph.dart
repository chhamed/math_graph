import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'controller.dart';
import 'elements.dart';
import 'painter.dart';
import 'style.dart';
import 'viewport.dart';

/// A coordinate plane with plotted functions, points, areas, vectors and
/// more, optionally pannable and zoomable.
///
/// ```dart
/// MathGraph(
///   viewport: const GraphViewport.symmetric(5),
///   interactive: true,
///   elements: [
///     FunctionPlot('x^2 - 4', label: 'y = x² − 4'),
///     ShadedArea('x^2 - 4', from: -2, to: 2),
///     const PointMarker(Offset(2, 0), label: 'A'),
///   ],
/// )
/// ```
class MathGraph extends StatefulWidget {
  /// Creates a graph showing [viewport], or the view of [controller].
  const MathGraph({
    super.key,
    this.viewport,
    this.controller,
    this.elements = const [],
    this.xStep,
    this.yStep,
    this.xLabel = 'x',
    this.yLabel = 'y',
    this.xTicks = const [],
    this.yTicks = const [],
    this.equalScale = false,
    this.interactive = false,
    this.doubleTapToReset = true,
    this.minZoom = 0.05,
    this.maxZoom = 100,
    this.height,
    this.showLegend = true,
    this.caption,
    this.style = const MathGraphStyle(),
    this.semanticLabel,
  })  : assert(
          viewport != null || controller != null,
          'Provide a viewport or a controller',
        ),
        assert(minZoom > 0 && maxZoom >= minZoom);

  /// The visible part of the plane. Ignored when [controller] is given.
  final GraphViewport? viewport;

  /// Controls and reports the visible part of the plane.
  final MathGraphController? controller;

  /// What to draw, in order: later elements are drawn over earlier ones of
  /// the same kind.
  final List<GraphElement> elements;

  /// Distance between vertical grid lines. By default a readable step
  /// (1, 2 or 5 times a power of ten) that adapts while zooming.
  final double? xStep;

  /// Distance between horizontal grid lines. Adapts like [xStep].
  final double? yStep;

  /// Name of the horizontal axis, such as "x" or "t (s)".
  final String xLabel;

  /// Name of the vertical axis.
  final String yLabel;

  /// Custom labels that replace the numbers on the x-axis, such as π/2.
  final List<AxisTick> xTicks;

  /// Custom labels that replace the numbers on the y-axis.
  final List<AxisTick> yTicks;

  /// Draws one unit on the x-axis as long as one unit on the y-axis, so
  /// circles stay round. The plot narrows rather than squashing.
  final bool equalScale;

  /// Lets the user pan by dragging and zoom by pinching, with the mouse
  /// wheel or with a trackpad.
  final bool interactive;

  /// When [interactive], a double tap returns to the initial view.
  final bool doubleTapToReset;

  /// How far the user can zoom out, relative to the initial view (0.05 is
  /// twenty times wider).
  final double minZoom;

  /// How far the user can zoom in, relative to the initial view.
  final double maxZoom;

  /// The height of the graph, axes included. By default it follows the
  /// shape of the initial viewport, between 160 and 360 pixels of plot.
  final double? height;

  /// Shows the labels of curves and polylines under the graph.
  final bool showLegend;

  /// Text under the graph.
  final String? caption;

  /// Colors, text styles and spacing.
  final MathGraphStyle style;

  /// Replaces the description read by screen readers.
  final String? semanticLabel;

  @override
  State<MathGraph> createState() => _MathGraphState();
}

class _MathGraphState extends State<MathGraph> {
  MathGraphController? _internalController;
  Rect _plot = Rect.zero;
  GraphViewport? _gestureStart;
  Offset _gestureFocal = Offset.zero;

  MathGraphController get _controller =>
      widget.controller ??
      (_internalController ??= MathGraphController(widget.viewport!));

  @override
  void didUpdateWidget(MathGraph old) {
    super.didUpdateWidget(old);
    final internal = _internalController;
    if (widget.controller == null &&
        internal != null &&
        widget.viewport != null &&
        widget.viewport != old.viewport) {
      internal
        ..initialViewport = widget.viewport!
        ..value = widget.viewport!;
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  double _clampZoomFactor(GraphViewport current, double factor) {
    final initialWidth = _controller.initialViewport.width;
    final level = initialWidth * factor / current.width;
    final clamped = level.clamp(widget.minZoom, widget.maxZoom);
    return clamped * current.width / initialWidth;
  }

  ({double x, double y}) _toGraph(Offset local, GraphViewport v) => (
        x: v.xMin + (local.dx - _plot.left) / _plot.width * v.width,
        y: v.yMax - (local.dy - _plot.top) / _plot.height * v.height,
      );

  void _zoomAt(Offset local, double factor) {
    if (_plot.isEmpty) return;
    final v = _controller.value;
    final f = _clampZoomFactor(v, factor);
    final focus = _toGraph(local, v);
    _controller.value = v.zoom(f, focusX: focus.x, focusY: focus.y);
  }

  void _onScaleStart(ScaleStartDetails details) {
    _gestureStart = _controller.value;
    _gestureFocal = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final start = _gestureStart;
    if (start == null || _plot.isEmpty) return;
    final scale = _clampZoomFactor(start, details.scale);
    // The graph point that was under the fingers stays under them.
    final anchor = _toGraph(_gestureFocal, start);
    final w = start.width / scale;
    final h = start.height / scale;
    final xMin =
        anchor.x - (details.localFocalPoint.dx - _plot.left) / _plot.width * w;
    final yMax =
        anchor.y + (details.localFocalPoint.dy - _plot.top) / _plot.height * h;
    _controller.value = GraphViewport(
      xMin: xMin,
      xMax: xMin + w,
      yMin: yMax - h,
      yMax: yMax,
    );
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      GestureBinding.instance.pointerSignalResolver.register(event, (e) {
        final scroll = e as PointerScrollEvent;
        _zoomAt(scroll.localPosition, math.exp(-scroll.scrollDelta.dy / 400));
      });
    } else if (event is PointerScaleEvent) {
      _zoomAt(event.localPosition, event.scale);
    }
  }

  String _describe(GraphViewport v) {
    String f(double n) => formatGraphNumber(n, step: niceStep(v.width) / 10);
    final bars = widget.elements.whereType<BarMark>().length;
    return [
      'Graph, ${widget.xLabel} from ${f(v.xMin)} to ${f(v.xMax)}, '
          '${widget.yLabel} from ${f(v.yMin)} to ${f(v.yMax)}',
      for (final e in widget.elements)
        if (switch (e) {
          FunctionPlot(:final description, :final label) =>
            description ?? label ?? 'a curve',
          PolylinePlot(:final label, :final points) =>
            label ?? 'line through ${points.length} points',
          PointMarker(:final label, :final position) =>
            'point ${label ?? '(${f(position.dx)}, ${f(position.dy)})'}',
          GuideLine(:final label, :final value, :final isVertical) => label ??
              (isVertical ? 'line x = ${f(value)}' : 'line y = ${f(value)}'),
          ShadedArea(:final from, :final to) =>
            'shaded area from x = ${f(from)} to ${f(to)}',
          PolygonArea() => 'shaded region',
          VectorArrow(:final label, :final from, :final to) =>
            'arrow ${label ?? ''} from (${f(from.dx)}, ${f(from.dy)}) '
                'to (${f(to.dx)}, ${f(to.dy)})',
          BarMark() => null,
        }
            case final text?)
          text,
      if (bars > 0) '$bars bars',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style.resolve(context);
    final colors = elementColors(
      widget.elements,
      style.palette,
      guideColor: style.guideColor,
    );
    final legend = [
      for (final (i, e) in widget.elements.indexed)
        if (switch (e) {
          FunctionPlot(:final label?, :final dashed) => (label, dashed),
          PolylinePlot(:final label?, :final dashed) => (label, dashed),
          _ => null,
        }
            case (final String label, final bool dashed))
          (label: label, dashed: dashed, color: colors[i]),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: style.backgroundColor,
            borderRadius: BorderRadius.circular(style.borderRadius),
            border: style.border ? Border.all(color: style.borderColor) : null,
          ),
          child: Padding(
            padding: style.padding,
            child: LayoutBuilder(builder: _buildPlot(style)),
          ),
        ),
        if (widget.showLegend && legend.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              for (final entry in legend)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomPaint(
                      size: const Size(20, 10),
                      painter: _SwatchPainter(entry.color, entry.dashed),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                        child: Text(entry.label, style: style.legendStyle)),
                  ],
                ),
            ],
          ),
        ],
        if (widget.caption != null) ...[
          const SizedBox(height: 6),
          Text(widget.caption!, style: style.legendStyle),
        ],
      ],
    );
  }

  Widget Function(BuildContext, BoxConstraints) _buildPlot(
    ResolvedGraphStyle style,
  ) =>
      (context, constraints) {
        final width =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
        // Size from the initial view, so zooming never resizes the widget.
        final initial = _controller.initialViewport;
        final ratio = initial.height / initial.width;
        var plotWidth = math.max(0.0, width - graphInsets.horizontal);
        var plotHeight = widget.height != null
            ? math.max(0.0, widget.height! - graphInsets.vertical)
            : (plotWidth * ratio).clamp(160.0, 360.0);
        if (widget.equalScale) {
          if (plotWidth * ratio > plotHeight) {
            plotWidth = plotHeight / ratio;
          } else {
            plotHeight = plotWidth * ratio;
          }
        }
        final size = Size(
          plotWidth + graphInsets.horizontal,
          plotHeight + graphInsets.vertical,
        );
        _plot = graphInsets.deflateRect(Offset.zero & size);

        Widget graph = ValueListenableBuilder<GraphViewport>(
          valueListenable: _controller,
          builder: (context, viewport, _) => Semantics(
            label: widget.semanticLabel ?? _describe(viewport),
            image: true,
            child: CustomPaint(
              size: size,
              painter: GraphPainter(
                viewport: viewport,
                elements: widget.elements,
                style: style,
                xLabel: widget.xLabel,
                yLabel: widget.yLabel,
                xStep: widget.xStep,
                yStep: widget.yStep,
                xTicks: widget.xTicks,
                yTicks: widget.yTicks,
              ),
            ),
          ),
        );
        if (widget.interactive) {
          graph = MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Listener(
              onPointerSignal: _onPointerSignal,
              child: GestureDetector(
                onScaleStart: _onScaleStart,
                onScaleUpdate: _onScaleUpdate,
                onScaleEnd: (_) => _gestureStart = null,
                onDoubleTap: widget.doubleTapToReset ? _controller.reset : null,
                child: graph,
              ),
            ),
          );
        }
        return Center(child: graph);
      };
}

class _SwatchPainter extends CustomPainter {
  _SwatchPainter(this.color, this.dashed);

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height / 2)
      ..lineTo(size.width, size.height / 2);
    canvas.drawPath(
      dashed ? dashPath(path, dash: 5, gap: 3) : path,
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.dashed != dashed;
}
