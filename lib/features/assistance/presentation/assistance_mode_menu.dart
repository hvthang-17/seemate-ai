import 'package:flutter/material.dart';

import '../../../shared/i18n/i18n.dart';
import '../domain/models/assistance_state.dart';

class AssistanceModeMenu extends StatelessWidget {
  const AssistanceModeMenu({
    super.key,
    required this.onRecognize,
    required this.onFind,
    required this.onRead,
    required this.onBanknote,
    this.onOnline,
    this.selectedMode = AssistanceMode.idle,
  });

  final VoidCallback onRecognize;
  final VoidCallback? onOnline;
  final VoidCallback onFind;
  final VoidCallback onRead;
  final VoidCallback onBanknote;
  final AssistanceMode selectedMode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final online = onOnline;

    Widget modeButton(
      AssistanceMode mode,
      String label,
      IconData icon,
      VoidCallback onPressed,
    ) {
      final selected = selectedMode == mode;
      return Semantics(
        selected: selected,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            backgroundColor: selected
                ? colors.primaryContainer
                : colors.surfaceContainerLow,
            foregroundColor: selected
                ? colors.onPrimaryContainer
                : colors.primary,
            side: BorderSide(
              color: selected ? colors.primary : colors.outline,
              width: selected ? 2 : 1,
            ),
          ),
          onPressed: onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 18)),
              const SizedBox(width: 6),
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          ),
        ),
      );
    }

    final actions = [
      (
        AssistanceMode.objectRecognition,
        l10n.modeRecognize,
        Icons.center_focus_weak_rounded,
        onRecognize,
      ),
      (
        AssistanceMode.targetSearch,
        l10n.modeFind,
        Icons.search_rounded,
        onFind,
      ),
      (
        AssistanceMode.textReading,
        l10n.modeRead,
        Icons.menu_book_rounded,
        onRead,
      ),
      (
        AssistanceMode.banknoteRecognition,
        l10n.modeBanknote,
        Icons.payments_outlined,
        onBanknote,
      ),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          for (var row = 0; row < 2; row++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var column = 0; column < 2; column++) ...[
                    if (column > 0) const SizedBox(width: 8),
                    Expanded(
                      child: modeButton(
                        actions[row * 2 + column].$1,
                        actions[row * 2 + column].$2,
                        actions[row * 2 + column].$3,
                        actions[row * 2 + column].$4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (online != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: modeButton(
                AssistanceMode.onlineDetection,
                l10n.onlineAction,
                Icons.cloud_outlined,
                online,
              ),
            ),
        ],
      ),
    );
  }
}
