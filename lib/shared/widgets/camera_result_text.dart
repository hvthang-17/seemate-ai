import 'package:flutter/material.dart';

/// Shared typography and spacing for content below the camera preview.
class CameraResultText extends StatelessWidget {
  const CameraResultText(
    this.text, {
    super.key,
    this.heading = false,
    this.liveRegion = false,
    this.selectable = false,
  });

  final String text;
  final bool heading;
  final bool liveRegion;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = heading
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)
        : theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface,
          );
    return Semantics(
      header: heading,
      liveRegion: liveRegion,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: selectable
            ? SelectableText(text, style: style)
            : Text(text, style: style),
      ),
    );
  }
}
