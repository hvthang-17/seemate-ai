import 'dart:async';

import 'package:flutter/material.dart' hide ObjectKey;
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/camera/camera_session_controller.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../shared/assistance_contracts/assistance_contracts.dart';
import '../../../shared/i18n/i18n.dart';
import '../../online_detection/domain/online_detection.dart';
import '../../online_detection/presentation/online_detection_provider.dart';
import 'online_assistance_actions.dart';
import '../domain/object_search_route.dart';
import '../../banknote_recognition/presentation/banknote_recognition_provider.dart';
import '../../banknote_recognition/presentation/banknote_description.dart';
import '../domain/models/assistance_state.dart';
import 'assistance_camera_providers.dart';
import 'assistance_providers.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../settings/presentation/assistance_preferences_provider.dart';

part 'voice_command_dispatch.dart';

class VoiceCommandButton extends ConsumerStatefulWidget {
  const VoiceCommandButton({
    super.key,
    this.showLabel = false,
    this.overlay = false,
    this.expanded = false,
    this.settingsContext = false,
  });

  final bool showLabel;
  final bool overlay;
  final bool expanded;
  final bool settingsContext;

  @override
  ConsumerState<VoiceCommandButton> createState() => _VoiceCommandButtonState();
}

class _VoiceCommandButtonState extends ConsumerState<VoiceCommandButton> {
  late final AppLifecycleListener _lifecycle;
  VoiceCommandContract? _activeService;
  Object? _request;
  bool _listening = false;
  bool _recordingRequested = false;
  bool _stopping = false;
  bool _processing = false;
  bool _awaitingTarget = false;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused ||
            (state == AppLifecycleState.inactive && _recordingRequested)) {
          _cancel();
        }
      },
    );
  }

  void _cancel() {
    final service = _activeService;
    if (service == null) return;
    _processing = false;
    _request = null;
    _activeService = null;
    _recordingRequested = false;
    setState(() {
      _listening = false;
      _stopping = true;
    });
    unawaited(_stop(service));
  }

  Future<void> _stop(VoiceCommandContract service) async {
    try {
      await service.stopListening();
    } on Exception {
      // The session token has already been invalidated.
    } finally {
      if (mounted) setState(() => _stopping = false);
    }
  }

  @override
  void dispose() {
    _request = null;
    final service = _activeService;
    if (service != null) unawaited(service.stopListening());
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(voiceCommandProvider);

    if (ModalRoute.isCurrentOf(context) == false && _request != null) {
      scheduleMicrotask(() {
        if (mounted && ModalRoute.isCurrentOf(context) == false) _cancel();
      });
    }
    ref.listen(
      assistanceNotifierProvider.select(
        (state) => (state.mode, state.targetKey),
      ),
      (_, _) => _cancel(),
    );
    final l10n = context.l10n;
    final accessible = MediaQuery.accessibleNavigationOf(context);
    final label = _processing
        ? l10n.voiceProcessing
        : _listening
        ? l10n.voiceFinish
        : _request != null
        ? l10n.voicePreparing
        : accessible
        ? l10n.voiceStart
        : l10n.voiceHold;
    void activate() {
      if (_processing || _stopping) return;
      if (_request == null) {
        unawaited(_listen(service));
      } else {
        _finish();
      }
    }

    final colors = Theme.of(context).colorScheme;
    final engaged = _holding || (_request != null && !_processing);
    final accent = _listening ? colors.error : colors.primary;
    final microphoneColor = widget.overlay && engaged
        ? (_listening ? colors.onError : colors.onPrimary)
        : accent;
    final glyph = Icon(
      Icons.mic,
      size: widget.overlay ? 74 : 30,
      color: microphoneColor,
    );
    final icon = widget.overlay
        ? DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: engaged ? accent : colors.surface,
              border: Border.all(color: accent, width: 2),
            ),
            child: Padding(padding: const EdgeInsets.all(10), child: glyph),
          )
        : glyph;
    return FocusableActionDetector(
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            activate();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        label: label,
        hint: l10n.voicePauseHint,
        customSemanticsActions: {
          CustomSemanticsAction(label: l10n.modeStop): () {
            _cancel();
            unawaited(
              ref.read(assistanceNotifierProvider.notifier).stopReading(),
            );
          },
        },
        onTap: activate,
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) {
              if (_request == null) {
                unawaited(
                  ref
                      .read(assistanceNotifierProvider.notifier)
                      .pauseForMicrophone(),
                );
              }
            },
            excludeFromSemantics: true,
            onLongPressDown:
                accessible || !widget.overlay || _processing || _stopping
                ? null
                : (_) => setState(() => _holding = true),
            onLongPressStart: accessible || _processing || _stopping
                ? null
                : (_) => unawaited(_listen(service)),
            onLongPressEnd: accessible
                ? null
                : (_) {
                    _clearHold();
                    _finish();
                  },
            onLongPressCancel: accessible
                ? null
                : () {
                    _clearHold();
                    _cancel();
                  },
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 100),
              width: widget.expanded ? double.infinity : null,
              height: widget.expanded ? double.infinity : null,
              decoration: widget.overlay && widget.expanded
                  ? BoxDecoration(
                      color: accent.withValues(alpha: engaged ? 0.16 : 0),
                      border: Border.all(
                        color: engaged ? accent : Colors.transparent,
                        width: 4,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    )
                  : null,
              child: Center(
                child: ExcludeSemantics(
                  child: TextButton(
                    onPressed: accessible ? activate : null,
                    style: TextButton.styleFrom(
                      minimumSize: Size.square(widget.overlay ? 120 : 64),
                      padding: const EdgeInsets.all(8),
                      backgroundColor: Colors.transparent,
                    ),
                    child: widget.showLabel
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [icon, Text(label)],
                          )
                        : icon,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _clearHold() {
    if (_holding) setState(() => _holding = false);
  }

  void _finish() {
    if (_request == null || _processing) return;
    if (!_listening) {
      _cancel();
      return;
    }
    setState(() {
      _processing = true;
      _listening = false;
    });
    unawaited(_finishService(_activeService!));
  }

  Future<void> _finishService(VoiceCommandContract service) async {
    try {
      await service.finishListening();
    } on Exception {
      if (mounted) {
        _cancel();
        _show(context.l10n.voiceNotUnderstood);
      }
    }
  }

  bool _isCurrent(Object request) =>
      mounted &&
      identical(_request, request) &&
      (ModalRoute.isCurrentOf(context) ?? true);

  Future<void> _listen(VoiceCommandContract? service) async {
    if (_request != null || _stopping || _processing) return;
    final request = Object();
    setState(() => _request = request);
    _activeService = service;
    final notifier = ref.read(assistanceNotifierProvider.notifier);
    var pausedSpeech = false;
    try {
      pausedSpeech = true;
      await notifier.beginVoiceInput(request);
      if (!mounted ||
          !_isCurrent(request) ||
          !notifier.isVoiceInputCurrent(request)) {
        return;
      }
      if (service == null) {
        _show(context.l10n.voiceOfflineUnavailable);
        return;
      }
      final available = await service.isOfflineAvailable();
      if (!mounted || !_isCurrent(request)) return;
      if (!available) {
        _show(context.l10n.voiceOfflineUnavailable);
        return;
      }

      final permissions = ref.read(cameraPermissionProvider);
      var status = await permissions.check(AppPermission.microphone);
      if (!_isCurrent(request)) return;
      if (status == AppPermissionStatus.denied) {
        status = await permissions.request(AppPermission.microphone);
      }
      if (!_isCurrent(request)) return;
      if (!mounted) return;
      if (status != AppPermissionStatus.granted) {
        _show(context.l10n.voiceMicrophoneDenied);
        return;
      }

      _recordingRequested = true;
      final result = await service.listenForCommand(
        timeout: const Duration(seconds: 10),
        targetOnly: _awaitingTarget,
        onListening: () {
          if (!_isCurrent(request)) return;
          setState(() => _listening = true);
          unawaited(HapticFeedback.selectionClick());
        },
      );
      if (!_isCurrent(request)) return;
      _activeService = null;
      _request = null;
      _recordingRequested = false;
      setState(() {
        _listening = false;
        _processing = false;
      });
      notifier.endVoiceInput(request);
      pausedSpeech = false;
      setState(() => _processing = true);
      try {
        await _dispatch(notifier, result);
      } finally {
        if (mounted) setState(() => _processing = false);
      }
    } on Exception {
      if (mounted && _isCurrent(request)) {
        _show(context.l10n.voiceNotUnderstood);
      }
    } finally {
      if (pausedSpeech) notifier.endVoiceInput(request);
      if (identical(_request, request)) {
        _request = null;
        _activeService = null;
        _recordingRequested = false;
        if (mounted) {
          setState(() {
            _listening = false;
            _processing = false;
          });
        }
      }
    }
  }

  void _show(String text) {
    unawaited(
      ref
          .read(speechCoordinatorProvider)
          .speak(text, priority: SpeechPriority.high),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }
}
