import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/i18n/i18n.dart';
import 'assistance_preferences_provider.dart';

/// Touch-accessible opt-in. Closing the dialog leaves preferences untouched.
class OnlineSettingsSection extends ConsumerWidget {
  const OnlineSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(assistancePreferencesProvider).asData?.value;
    final saving = ref.watch(onlinePolicySavingProvider);
    final strings = context.l10n;

    Future<void> save({bool? enabled, bool? wifiOnly}) async {
      final saved = await ref
          .read(assistancePreferencesProvider.notifier)
          .saveOnlinePolicy(enabled: enabled, wifiOnly: wifiOnly);
      if (!context.mounted || saved) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.saveError)));
    }

    return Column(
      children: [
        SwitchListTile(
          title: Text(strings.onlineSettingsTitle),
          subtitle: Text(strings.onlineSettingsSummary),
          value: preferences?.onlineEnabled ?? false,
          onChanged: preferences == null || saving
              ? null
              : (enabled) async {
                  if (enabled) {
                    final approved = await showOnlineConsent(context);
                    if (!context.mounted || approved != true) return;
                  }
                  await save(enabled: enabled);
                },
        ),
        SwitchListTile(
          title: Text(strings.onlineWifiOnly),
          value: preferences?.onlineWifiOnly ?? true,
          onChanged: preferences == null || saving
              ? null
              : (value) => save(wifiOnly: value),
        ),
      ],
    );
  }
}

Future<bool?> showOnlineConsent(BuildContext context) {
  final strings = context.l10n;
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(strings.onlineConsentTitle),
      scrollable: true,
      content: Text(strings.onlineConsentBody),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(strings.onlineConsentCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(strings.onlineConsentAllow),
        ),
      ],
    ),
  );
}
