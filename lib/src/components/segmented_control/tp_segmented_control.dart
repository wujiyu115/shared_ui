import 'package:flutter/material.dart';

import '../../theme/tp_theme.dart';

/// Compact pill height for preference-row segmented controls.
const tpSegmentedControlMinHeight = 32.0;

/// Default corner radius for [TpSegmentedControl].
const tpSegmentedControlCornerRadius = 30.0;

/// Content-driven floor for short labels.
const tpSegmentedControlMinSegmentWidth = 72.0;

/// Segment horizontal padding; kept in sync with the old ToggleSwitch layout.
const _segmentHorizontalPadding = 20.0;

/// Icon → label gap when an icon is present.
const _segmentIconTextGap = 5.0;

/// Extra width so CJK / custom UI fonts are not ellipsized at the edge.
const _segmentWidthSlack = 12.0;

typedef OnToggle = void Function(int? index);

/// Per-segment widths from [labels], [fontSize], and optional [icons].
List<double> computeTpSegmentedControlWidths({
  required List<String> labels,
  required double fontSize,
  required double iconSize,
  required TextStyle textStyle,
  List<IconData?>? icons,
  double minSegmentWidth = tpSegmentedControlMinSegmentWidth,
}) {
  final iconList = icons;
  final hasIcons = iconList != null && iconList.isNotEmpty;
  return List.generate(labels.length, (i) {
    final label = labels[i];
    final hasIcon = hasIcons && i < iconList.length && iconList[i] != null;
    final painter = TextPainter(
      text: TextSpan(text: label, style: textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final iconPart = hasIcon ? iconSize + _segmentIconTextGap : 0.0;
    final width =
        _segmentHorizontalPadding +
        iconPart +
        painter.width +
        _segmentWidthSlack;
    return width < minSegmentWidth ? minSegmentWidth : width.ceilToDouble();
  });
}

/// Pill multi-segment control styled from [ColorScheme] + [TpTheme] tokens.
///
/// This is **not** a binary on/off switch. [TpSegmentedPicker] wraps it for
/// preference rows and falls back to a compact select on narrow viewports.
///
/// Lays out at the full content width ([customWidths] sum) so segments cannot
/// shrink labels into ellipsis. Narrow parents should scroll (see
/// [TpSegmentedPicker]), not scale down with a FittedBox.
class TpSegmentedControl extends StatefulWidget {
  const TpSegmentedControl({
    super.key,
    required this.totalSwitches,
    required this.initialLabelIndex,
    required this.labels,
    required this.onToggle,
    this.icons,
    this.minWidth,
    this.customWidths,
    this.minHeight,
    this.cornerRadius = tpSegmentedControlCornerRadius,
  });

  final int totalSwitches;
  final int initialLabelIndex;
  final List<String> labels;
  final List<IconData?>? icons;
  final OnToggle? onToggle;
  final double? minWidth;
  final List<double>? customWidths;

  /// Track height. Defaults to [tpSegmentedControlMinHeight].
  final double? minHeight;
  final double cornerRadius;

  @override
  State<TpSegmentedControl> createState() => _TpSegmentedControlState();
}

class _TpSegmentedControlState extends State<TpSegmentedControl> {
  int? _selected;

  @override
  void initState() {
    super.initState();
    _selected = _validIndex(widget.initialLabelIndex);
  }

  @override
  void didUpdateWidget(covariant TpSegmentedControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialLabelIndex != widget.initialLabelIndex ||
        oldWidget.totalSwitches != widget.totalSwitches) {
      _selected = _validIndex(widget.initialLabelIndex);
    }
  }

  int? _validIndex(int? index) {
    if (index == null || index < 0 || index >= widget.totalSwitches) {
      return null;
    }
    return index;
  }

  void _select(int index) {
    if (index != _selected) setState(() => _selected = index);
    widget.onToggle?.call(index);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.totalSwitches;
    if (count <= 0) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final tp = context.tpTheme;
    final textStyle =
        (theme.textTheme.labelLarge ??
                theme.textTheme.bodyMedium ??
                TextStyle(fontSize: tp.typography.bodySize))
            .copyWith(height: 1.0);
    final textBase = cs.onSurface;
    final inactiveFg = textBase.withValues(alpha: 0.72);
    final resolvedMinHeight = widget.minHeight ?? tpSegmentedControlMinHeight;
    final resolvedMinWidth =
        widget.minWidth ?? tpSegmentedControlMinSegmentWidth;
    final fontSize = textStyle.fontSize ?? tp.typography.bodySize;
    final iconSize = context.tpIconSizes.sm;
    final labels = List<String>.generate(
      count,
      (i) => i < widget.labels.length ? widget.labels[i] : '',
    );
    final computed =
        widget.customWidths ??
        computeTpSegmentedControlWidths(
          labels: labels,
          fontSize: fontSize,
          iconSize: iconSize,
          icons: widget.icons,
          minSegmentWidth: resolvedMinWidth,
          textStyle: textStyle,
        );
    final widths = List<double>.generate(count, (i) {
      if (i < computed.length) return computed[i];
      return resolvedMinWidth;
    });
    final totalWidth = widths.fold<double>(0, (a, b) => a + b);
    final icons = widget.icons;
    final active = _validIndex(_selected);

    return SizedBox(
      width: totalWidth,
      height: resolvedMinHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(widget.cornerRadius),
        ),
        child: Row(
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(
                width: widths[i],
                height: resolvedMinHeight,
                child: _segment(
                  context,
                  index: i,
                  label: labels[i],
                  icon: icons != null && i < icons.length ? icons[i] : null,
                  active: active == i,
                  foreground: active == i ? cs.onPrimary : inactiveFg,
                  textStyle: textStyle,
                  iconSize: iconSize,
                  width: widths[i],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _segment(
    BuildContext context, {
    required int index,
    required String label,
    required IconData? icon,
    required bool active,
    required Color foreground,
    required TextStyle textStyle,
    required double iconSize,
    required double width,
  }) {
    final cs = Theme.of(context).colorScheme;
    final displayedIconSize = iconSize > width / 3 ? width / 3 : iconSize;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(index),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: active ? cs.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(widget.cornerRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: displayedIconSize, color: foreground),
                  const SizedBox(width: _segmentIconTextGap),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textStyle.copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
