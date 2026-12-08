import 'package:flutter/material.dart';

/// Colors, text styles and spacing of a `MathGraph` or `NumberLine`.
///
/// Every value is optional: anything left null is taken from the ambient
/// [Theme], so graphs follow light and dark mode automatically.
@immutable
class MathGraphStyle {
  const MathGraphStyle({
    this.palette,
    this.backgroundColor,
    this.axisColor,
    this.gridColor,
    this.labelColor,
    this.guideColor,
    this.tickLabelStyle,
    this.labelStyle,
    this.strokeWidth = 2.5,
    this.showGrid = true,
    this.borderRadius = 14,
    this.border = true,
    this.padding = const EdgeInsets.all(8),
  });

  /// Colors given in turn to elements without their own color. Curves and
  /// polylines take the next color; other elements use the first.
  final List<Color>? palette;

  /// Background behind the plot; [ColorScheme.surface] by default.
  final Color? backgroundColor;

  /// Axes, arrows on the axes, and axis names.
  final Color? axisColor;

  /// Grid lines.
  final Color? gridColor;

  /// Tick numbers.
  final Color? labelColor;

  /// Dashed guide lines.
  final Color? guideColor;

  /// Tick numbers; merged over a small default style.
  final TextStyle? tickLabelStyle;

  /// Point, arrow and guide labels; merged over a default style.
  final TextStyle? labelStyle;

  /// Default line thickness of curves and polylines.
  final double strokeWidth;

  /// Draws grid lines at every step.
  final bool showGrid;

  /// Corner radius of the frame around the graph.
  final double borderRadius;

  /// Draws a thin border around the graph.
  final bool border;

  /// Space between the frame and the plot.
  final EdgeInsetsGeometry padding;

  /// The default palette: the theme's primary color, then three colors
  /// that stay readable in light and dark mode.
  static List<Color> defaultPalette(ColorScheme scheme) => [
        scheme.primary,
        const Color(0xFFE4572E),
        const Color(0xFF2A9D8F),
        const Color(0xFF8E6CEF),
      ];

  /// This style with every null value filled in from [context]'s theme.
  ResolvedGraphStyle resolve(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final labelColor = this.labelColor ?? scheme.onSurfaceVariant;
    final axisColor = this.axisColor ?? scheme.onSurface;
    final base = theme.textTheme.bodySmall ?? const TextStyle();
    return ResolvedGraphStyle(
      palette: (palette == null || palette!.isEmpty)
          ? defaultPalette(scheme)
          : palette!,
      backgroundColor: backgroundColor ?? scheme.surface,
      axisColor: axisColor,
      gridColor: gridColor ?? scheme.outlineVariant.withValues(alpha: 0.6),
      labelColor: labelColor,
      guideColor: guideColor ?? scheme.outline,
      borderColor: scheme.outlineVariant,
      tickLabelStyle: base
          .copyWith(fontSize: 10, color: labelColor, letterSpacing: 0)
          .merge(tickLabelStyle),
      labelStyle: base
          .copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: axisColor,
            letterSpacing: 0,
          )
          .merge(labelStyle),
      legendStyle: base,
      strokeWidth: strokeWidth,
      showGrid: showGrid,
      borderRadius: borderRadius,
      border: border,
      padding: padding,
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
        tickLabelStyle,
        labelStyle,
        strokeWidth,
        showGrid,
        borderRadius,
        border,
        padding,
      );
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
  final Color backgroundColor;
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
