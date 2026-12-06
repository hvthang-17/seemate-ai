import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/assistance_contracts/assistance_contracts.dart';
import '../../../shared/i18n/i18n.dart';
import '../../../shared/i18n/generated/app_localizations.dart';
import '../../online_detection/domain/online_detection.dart';
import '../../online_detection/presentation/online_detection_provider.dart';
import '../../settings/presentation/assistance_preferences_provider.dart';
import '../../settings/presentation/online_settings_section.dart';
import '../domain/models/assistance_state.dart';
import '../domain/object_search_route.dart';
import 'assistance_camera_providers.dart';
import 'assistance_providers.dart';

/// Common online action for touch and recognized speech.
Future<void> runOnlineAction(
  BuildContext context,
  WidgetRef ref,
  OnlineTask task, {
  String? target,
}) async {
  final strings = context.l10n;
  final camera = ref.read(cameraSessionProvider);
  if (ref.read(onlineDetectionRepositoryProvider) == null || camera == null) {
    showOnlineMessage(context, ref, strings.onlineDetectionUnavailable);
    return;
  }
  final notifier = ref.read(assistanceNotifierProvider.notifier);
  final epoch = notifier.interactionEpoch;
  final prefs = await ref
      .read(assistancePreferencesProvider.future)
      .then(
        (value) => value,
        onError: (Object _) => const AssistancePreferences(),
      );
  if (!context.mounted ||
      ModalRoute.isCurrentOf(context) == false ||
      !identical(epoch, notifier.interactionEpoch)) {
    return;
  }
  if (!prefs.onlineEnabled) {
    final speech = ref.read(speechCoordinatorProvider);
    if (!MediaQuery.accessibleNavigationOf(context)) {
      unawaited(
        speech.speak(strings.onlineConsentBody, priority: SpeechPriority.high),
      );
    }
    final approved = await showOnlineConsent(context);
    unawaited(speech.stop());
    if (!context.mounted || approved != true) return;
    final saved = await ref
        .read(assistancePreferencesProvider.notifier)
        .saveOnlinePolicy(enabled: true);
    if (!context.mounted) return;
    showOnlineMessage(
      context,
      ref,
      saved ? strings.onlineRequestAgain : strings.saveError,
    );
    return;
  }

  if (notifier.hasVoiceInput) return;
  final state = ref.read(onlineDetectionProvider);
  if (state.isBusy &&
      state.request?.task == task &&
      state.request?.target == target?.trim()) {
    return;
  }
  final route = ModalRoute.of(context);
  notifier.selectMode(AssistanceMode.onlineDetection);
  unawaited(
    notifier.startOnlineDetection(
      camera: camera,
      task: task,
      target: target,
      // Keep the route guard valid if the camera replaces the micro widget.
      maySend: () => route?.isCurrent ?? true,
    ),
  );
}

/// Returns false when the caller should prompt for a missing target.
Future<bool> runSearchAction(
  BuildContext context,
  WidgetRef ref,
  CommandResult result,
) async {
  switch (routeObjectSearch(result)) {
    case ObjectSearchRoute.askForTarget:
      return false;
    case ObjectSearchRoute.local:
      ref
          .read(assistanceNotifierProvider.notifier)
          .setTargetObject(result.targetKey!);
      showOnlineMessage(context, ref, context.l10n.modeFind);
    case ObjectSearchRoute.online:
      final target = result.targetName ?? result.targetKey?.vietnameseLabel;
      if (target == null ||
          target.runes.length > 80 ||
          RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(target)) {
        showOnlineMessage(context, ref, context.l10n.onlineInvalidTarget);
      } else {
        await runOnlineAction(context, ref, OnlineTask.find, target: target);
      }
  }
  return true;
}

Future<void> repeatOnlineAction(BuildContext context, WidgetRef ref) async {
  final request = ref.read(onlineDetectionProvider).request;
  if (request == null) return;
  await runOnlineAction(context, ref, request.task, target: request.target);
}

void showOnlineMessage(BuildContext context, WidgetRef ref, String text) {
  if (!MediaQuery.accessibleNavigationOf(context) &&
      !ref.read(assistanceNotifierProvider.notifier).hasVoiceInput) {
    unawaited(
      ref
          .read(speechCoordinatorProvider)
          .speak(text, priority: SpeechPriority.high),
    );
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

String describeOnlineState(AppLocalizations strings, OnlineState state) {
  final error = switch (state.failure) {
    OnlineFailure.unavailable => strings.onlineDetectionUnavailable,
    OnlineFailure.notAllowed => strings.onlineSettingsTitle,
    OnlineFailure.capture ||
    OnlineFailure.invalidImage => strings.onlineImageError,
    OnlineFailure.wifiRequired => strings.onlineWifiOnly,
    OnlineFailure.wifiNoInternet => strings.onlineWifiNoInternet,
    OnlineFailure.network => strings.onlineNetworkError,
    OnlineFailure.serverUnreachable => strings.onlineServerError,
    OnlineFailure.timeout => strings.onlineTimeout,
    OnlineFailure.quota || OnlineFailure.busy => strings.onlineLimit,
    OnlineFailure.invalidResponse ||
    OnlineFailure.upstream => strings.onlineServiceError,
    OnlineFailure.cancelled => strings.onlineCancelled,
    null => null,
  };
  if (error != null) return error;
  final result = state.result;
  if (result != null) {
    if (result.status != OnlineStatus.recognized) {
      return strings.onlineUncertain;
    }
    final labels = result.objects.map(
      (object) => switch (object.position) {
        OnlinePosition.left => strings.onlineObjectLeft(object.name),
        OnlinePosition.center => strings.onlineObjectCenter(object.name),
        OnlinePosition.right => strings.onlineObjectRight(object.name),
        OnlinePosition.unknown => object.name,
      },
    );
    return strings.onlineResult(labels.join(', '));
  }
  if (state.isBusy) return strings.onlineWorking;
  if (state.phase == OnlinePhase.cancelled) return strings.onlineCancelled;
  return strings.onlineAction;
}
