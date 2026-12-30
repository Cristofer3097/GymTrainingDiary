import 'package:flutter/material.dart';

import '../theme/app_themes.dart';

/// Reusable section title supporting headline and uppercase label variants.
class SectionTitle extends StatelessWidget {
  final String title;
  final EdgeInsetsGeometry padding;
  final bool uppercase;
  final Color? color;

  const SectionTitle.headline(
    this.title, {
    super.key,
    this.color,
    this.padding = const EdgeInsets.only(bottom: 12.0, top: 8.0),
  }) : uppercase = false;

  const SectionTitle.label(
    this.title, {
    super.key,
    this.color,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 12),
  }) : uppercase = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color effectiveColor = color ?? AppThemes.accentTextColor(context);
    final TextStyle? style = uppercase
        ? theme.textTheme.labelLarge?.copyWith(
            color: effectiveColor,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          )
        : theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: effectiveColor,
          );

    return Padding(
      padding: padding,
      child: Text(
        uppercase ? title.toUpperCase() : title,
        style: style,
      ),
    );
  }
}
