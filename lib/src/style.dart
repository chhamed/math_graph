import 'package:flutter/widgets.dart';

/// Colors, text styles and spacing of a `MathGraph` or `NumberLine`.
///
/// Every value is optional. Values left null come from the nearest
/// [MathGraphTheme], and then from the surrounding [DefaultTextStyle]: its
/// color becomes the color of axes and labels, and tells whether the
/// background is light or dark. Material and Cupertino apps set that text
/// color from their theme, so graphs follow light and dark mode
/// automatically.
@immutable
class MathGraphStyle {
  const MathGraphStyle({
    this.palette,
    this.backgroundColor,
    this.axisColor,
    this.gridColor,
    this.labelColor,
    this.guideColor,
    this.borderColor,
    this.tickLabelStyle,
    this.labelStyle,
    this.strokeWidth,
    this.showGrid,
    this.borderRadius,
    this.border,
    this.padding,
  });

  /// Colors given in turn to elements without their own color. Curves and
  /// polylines take the next color; other elements use the first.
  final List<Color>? palette;

  /// The background of the graph. By default nothing is painted, so the
  /// graph shows whatever is behind it.
  final Color? backgroundColor;

  /// Axes and axis names; the text color by default.
  final Color? axisColor;

  /// Grid lines; a faint text color by default.
  final Color? gridColor;

  /// Tick numbers; a softer text color by default.
  final Color? labelColor;

  /// Dashed guide lines.
  final Color? guideColor;

  /// The thin frame around the graph.
  final Color? borderColor;

  /// Tick numbers; merged over a small default style.
  final TextStyle? tickLabelStyle;

  /// Point, arrow and guide labels; merged over a default style.
  final TextStyle? labelStyle;

  /// Default line thickness of curves and polylines; 2.5 by default.
  final double? strokeWidth;

  /// Draws grid lines at every step; true by default.
  final bool? showGrid;

  /// Corner radius of the frame; 14 by default.
  final double? borderRadius;

  /// Draws a frame around the graph; true by default.
  final bool? border;

  /// Space between the frame and the plot; 8 on every side by default.
  final EdgeInsetsGeometry? padding;

  /// The default palette for a light or dark background.
  static List<Color> defaultPalette({required bool dark}) => dark
      ? const [
          Color(0xFFB4C0FF),
          Color(0xFFFF8A65),
          Color(0xFF4DD0C0),
          Color(0xFFC8B6FF),
        ]
      : const [
          Color(0xFF4355B9),
          Color(0xFFE4572E),
          Color(0xFF2A9D8F),
          Color(0xFF8E6CEF),
        ];

  /// This style, with the values it leaves null taken from [other].
  MathGraphStyle withFallback(MathGraphStyle? other) {
    if (other == null) return this;
    return MathGraphStyle(
      palette: palette ?? other.palette,
      backgroundColor: backgroundColor ?? other.backgroundColor,
      axisColor: axisColor ?? other.axisColor,
      gridColor: gridColor ?? other.gridColor,
      labelColor: labelColor ?? other.labelColor,
      guideColor: guideColor ?? other.guideColor,
      borderColor: borderColor ?? other.borderColor,
      tickLabelStyle:
          other.tickLabelStyle?.merge(tickLabelStyle) ?? tickLabelStyle,
      labelStyle: other.labelStyle?.merge(labelStyle) ?? labelStyle,
      strokeWidth: strokeWidth ?? other.strokeWidth,
      showGrid: showGrid ?? other.showGrid,
      borderRadius: borderRadius ?? other.borderRadius,
      border: border ?? other.border,
      padding: padding ?? other.padding,
    );
  }

  /// This style with every value filled in, from the nearest
  /// [MathGraphTheme] and then from the [DefaultTextStyle] of [context].
  ResolvedGraphStyle resolve(BuildContext context) {
    final style = withFallback(MathGraphTheme.maybeOf(context));
    final text = DefaultTextStyle.of(context).style;
    final ink = style.axisColor ?? text.color ?? const Color(0xFF1C1B1F);
    final dark = ink.computeLuminance() > 0.5;
    final labelColor = style.labelColor ?? ink.withValues(alpha: 0.72);
    final palette = style.palette;
    return ResolvedGraphStyle(
      palette: (palette == null || palette.isEmpty)
          ? defaultPalette(dark: dark)
          : palette,
      backgroundColor: style.backgroundColor,
      haloColor: style.backgroundColor ??
          (dark ? const Color(0xFF141218) : const Color(0xFFFFFFFF)),
      axisColor: ink,
      gridColor: style.gridColor ?? ink.withValues(alpha: 0.10),
      labelColor: labelColor,
      guideColor: style.guideColor ?? ink.withValues(alpha: 0.5),
      borderColor: style.borderColor ?? ink.withValues(alpha: 0.16),
      tickLabelStyle: text
          .copyWith(
            fontSize: 10,
            color: labelColor,
            letterSpacing: 0,
            fontWeight: FontWeight.w400,
            decoration: TextDecoration.none,
          )
          .merge(style.tickLabelStyle),
      labelStyle: text
          .copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: ink,
            letterSpacing: 0,
            decoration: TextDecoration.none,
          )
          .merge(style.labelStyle),
      legendStyle: text.copyWith(
        fontSize: 12,
        color: ink,
        decoration: TextDecoration.none,
      ),
      strokeWidth: style.strokeWidth ?? 2.5,
      showGrid: style.showGrid ?? true,
      borderRadius: style.borderRadius ?? 14,
      border: style.border ?? true,
      padding: style.padding ?? const EdgeInsets.all(8),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MathGraphStyle &&
      _listEquals(other.palette, palette) &&
      other.backgroundColor == backgroundColor &&
      other.axisColor == axisColor &&
      other.gridColor == gridColor &&
      other.labelColor == labelColor &&
      other.guideColor == guideColor &&
      other.borderColor == borderColor &&
      other.tickLabelStyle == tickLabelStyle &&
      other.labelStyle == labelStyle &&
      other.strokeWidth == strokeWidth &&
      other.showGrid == showGrid &&
      other.borderRadius == borderRadius &&
      other.border == border &&
      other.padding == padding;

  @override
  int get hashCode => Object.hash(
        palette == null ? null : Object.hashAll(palette!),
        backgroundColor,
        axisColor,
        gridColor,
        labelColor,
        guideColor,
        borderColor,
        tickLabelStyle,
        labelStyle,
        strokeWidth,
        showGrid,
        borderRadius,
        border,
        padding,
      );
}

/// Gives every `MathGraph` and `NumberLine` below it a default [style].
///
/// ```dart
/// MathGraphTheme(
///   style: const MathGraphStyle(palette: [Colors.teal, Colors.orange]),
///   child: MyLessonPage(),
/// )
/// ```
///
/// A graph's own `style` wins over the theme for the values it sets.
class MathGraphTheme extends InheritedWidget {
  const MathGraphTheme({super.key, required this.style, required super.child});

  final MathGraphStyle style;

  /// The style of the nearest [MathGraphTheme] above [context], if any.
  static MathGraphStyle? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MathGraphTheme>()?.style;

  @override
  bool updateShouldNotify(MathGraphTheme oldWidget) => style != oldWidget.style;
}

bool _listEquals<T>(List<T>? a, List<T>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null || a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A [MathGraphStyle] with every value filled in.
@immutable
class ResolvedGraphStyle {
  const ResolvedGraphStyle({
    required this.palette,
    required this.backgroundColor,
    required this.haloColor,
    required this.axisColor,
    required this.gridColor,
    required this.labelColor,
    required this.guideColor,
    required this.borderColor,
    required this.tickLabelStyle,
    required this.labelStyle,
    required this.legendStyle,
    required this.strokeWidth,
    required this.showGrid,
    required this.borderRadius,
    required this.border,
    required this.padding,
  });

  final List<Color> palette;

  /// Painted behind the graph, or nothing when null.
  final Color? backgroundColor;

  /// Outlines text over curves and fills open points: the background
  /// color, or a guess from the brightness of the text.
  final Color haloColor;
  final Color axisColor;
  final Color gridColor;
  final Color labelColor;
  final Color guideColor;
  final Color borderColor;
  final TextStyle tickLabelStyle;
  final TextStyle labelStyle;
  final TextStyle legendStyle;
  final double strokeWidth;
  final bool showGrid;
  final double borderRadius;
  final bool border;
  final EdgeInsetsGeometry padding;

  @override
  bool operator ==(Object other) =>
      other is ResolvedGraphStyle &&
      _listEquals(other.palette, palette) &&
      other.backgroundColor == backgroundColor &&
      other.haloColor == haloColor &&
      other.axisColor == axisColor &&
      other.gridColor == gridColor &&
      other.labelColor == labelColor &&
      other.guideColor == guideColor &&
      other.borderColor == borderColor &&
      other.tickLabelStyle == tickLabelStyle &&
      other.labelStyle == labelStyle &&
      other.legendStyle == legendStyle &&
      other.strokeWidth == strokeWidth &&
      other.showGrid == showGrid &&
      other.borderRadius == borderRadius &&
      other.border == border &&
      other.padding == padding;

  @override
  int get hashCode => Object.hash(
        Object.hashAll(palette),
        backgroundColor,
        haloColor,
        axisColor,
        gridColor,
        labelColor,
        guideColor,
        borderColor,
        tickLabelStyle,
        labelStyle,
        legendStyle,
        strokeWidth,
        showGrid,
        borderRadius,
        border,
        padding,
      );
}
