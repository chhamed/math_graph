import 'package:flutter/foundation.dart';

import 'viewport.dart';

/// Controls the visible part of an interactive `MathGraph`, and reports
/// it as the user pans and zooms.
///
/// ```dart
/// final controller = MathGraphController(const GraphViewport.symmetric(5));
///
/// MathGraph(controller: controller, interactive: true, elements: [...]);
///
/// controller.zoom(2);   // zoom in around the center
/// controller.reset();   // back to the initial view
/// controller.addListener(() => print(controller.value));
/// ```
class MathGraphController extends ValueNotifier<GraphViewport> {
  /// Creates a controller showing [initialViewport].
  MathGraphController(this.initialViewport) : super(initialViewport);

  /// The view [reset] returns to.
  GraphViewport initialViewport;

  /// Shows [viewport].
  set viewport(GraphViewport viewport) => value = viewport;

  /// The visible part of the plane.
  GraphViewport get viewport => value;

  /// Returns to [initialViewport].
  void reset() => value = initialViewport;

  /// Zooms by [factor] (above 1 zooms in) around ([focusX], [focusY]),
  /// the center of the view by default.
  void zoom(double factor, {double? focusX, double? focusY}) =>
      value = value.zoom(factor, focusX: focusX, focusY: focusY);

  /// Moves the view by [dx] and [dy] graph units.
  void pan(double dx, double dy) => value = value.translate(dx, dy);

  /// How far the view is zoomed in compared with [initialViewport]:
  /// 2 means twice as close.
  double get zoomLevel => initialViewport.width / value.width;
}
