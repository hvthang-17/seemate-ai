import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/camera/camera_session_controller.dart';
import '../../../core/camera/flutter_camera_driver.dart';
import '../../../core/permissions/permission_handler_impl.dart';
import '../../../shared/assistance_contracts/frame_session_contract.dart';
import '../../../shared/i18n/generated/app_localizations.dart';
import '../../../shared/i18n/i18n.dart';
import '../domain/banknote_recognition.dart';
import 'banknote_evaluation_provider.dart';

class BanknoteEvaluationScreen extends ConsumerStatefulWidget {
  const BanknoteEvaluationScreen({super.key});
  @override
  ConsumerState<BanknoteEvaluationScreen> createState() =>
      _BanknoteEvaluationScreenState();
}

class _BanknoteEvaluationScreenState
    extends ConsumerState<BanknoteEvaluationScreen> {
  final _driver = FlutterCameraDriver();
  final _permissions = PermissionHandlerImpl();
  late final CameraSessionController _camera;
  late final AppLifecycleListener _lifecycle;
  late final BanknoteEvaluationNotifier _notifier;
  StreamSubscription<CameraSessionStatus>? _statusSubscription;
  bool _wanted = false;
  bool _foreground = true;
  int _generation = 0;
  bool _opening = false;
  bool _voiceUnavailable = false;

  @override
  void initState() {
    super.initState();
    _notifier = ref.read(banknoteEvaluationProvider.notifier);
    _camera = CameraSessionController(
      permissionService: _permissions,
      driverAdapter: _driver,
      onFrame: (frame) async {
        if (!mounted) return;
        final l10n = context.l10n;
        await _notifier.process(
          frame,
          (result) => describeBanknote(l10n, result),
        );
      },
    );
    _statusSubscription = _camera.statusStream.listen((_) {
      if (mounted) setState(() {});
    });
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.resumed) {
          _foreground = true;
          if (_wanted) unawaited(_start());
        } else if (state != AppLifecycleState.resumed &&
            !(state == AppLifecycleState.inactive && _opening)) {
          _foreground = false;
          _generation++;
          _notifier.stop();
          unawaited(_camera.pauseSession());
        }
      },
    );
  }

  Future<void> _start() async {
    if (_opening) return;
    if (!_foreground) return;
    _wanted = true;
    final generation = ++_generation;
    bool current() =>
        mounted && _wanted && _foreground && generation == _generation;
    setState(() => _opening = true);
    _notifier.start();
    try {
      await ref.read(evaluationSpeechProvider).stop();
      if (!current()) return;
      await _camera.stopSession();
      if (!current()) return;
      await _camera.startSession();
      if (!current()) return;
      final voice = await ref
          .read(evaluationSpeechProvider)
          .checkVoiceReadiness();
      if (!current()) return;
      setState(
        () => _voiceUnavailable = !voice.isAvailable || !voice.isOffline,
      );
    } finally {
      if (mounted) {
        setState(() => _opening = false);
        if (_wanted && _foreground && generation != _generation) {
          scheduleMicrotask(() {
            if (mounted && _wanted && _foreground) unawaited(_start());
          });
        }
      }
    }
  }

  void _stop() {
    _generation++;
    _wanted = false;
    _notifier.stop();
    unawaited(_camera.pauseSession());
    setState(() {});
  }

  @override
  void dispose() {
    _wanted = false;
    _lifecycle.dispose();
    unawaited(_statusSubscription?.cancel());
    unawaited(_camera.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = ref.watch(banknoteEvaluationProvider);
    final preview = _driver.previewController;
    final cameraReady = _camera.status == CameraSessionStatus.streaming;
    final cameraError =
        _camera.status == CameraSessionStatus.permissionDenied ||
        _camera.status == CameraSessionStatus.error;
    final message = switch (result) {
      AsyncData(:final value) => describeBanknote(l10n, value),
      AsyncError(:final error) =>
        error == BanknoteFailure.missingModel
            ? l10n.banknoteEvalMissing
            : l10n.banknoteEvalFailed,
      _ => l10n.banknoteEvalWaiting,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.banknoteEvalTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(l10n.banknoteEvalWarning),
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                if (_voiceUnavailable) Text(l10n.banknoteEvalVoice),
                if (cameraError) ...[
                  Text(l10n.banknoteEvalCamera),
                  TextButton(
                    onPressed: () => _permissions.openSettings(),
                    child: Text(l10n.banknoteEvalSettings),
                  ),
                ],
                const SizedBox(height: 16),
                if (cameraReady && preview != null)
                  ExcludeSemantics(
                    child: SizedBox(
                      height: 300,
                      child: ClipRect(child: CameraPreview(preview)),
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _opening ? null : _start,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 56),
                  ),
                  child: Text(
                    _wanted
                        ? l10n.banknoteEvalContinue
                        : l10n.banknoteEvalStart,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed:
                      result.asData?.value.status == BanknoteStatus.recognized
                      ? () => _notifier.repeat((r) => describeBanknote(l10n, r))
                      : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 56),
                  ),
                  child: Text(l10n.banknoteEvalRepeat),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: _stop,
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 56),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(l10n.banknoteEvalStop),
        ),
      ),
    );
  }
}

String describeBanknote(AppLocalizations l10n, BanknoteRecognition result) =>
    switch (result.status) {
      BanknoteStatus.paused => l10n.banknoteEvalPaused,
      BanknoteStatus.multipleNotes => l10n.banknoteEvalMultiple,
      BanknoteStatus.noNote => l10n.banknoteEvalWaiting,
      BanknoteStatus.stabilizing => l10n.banknoteEvalUnclear,
      BanknoteStatus.recognized => switch (result.detection?.denomination) {
        BanknoteDenomination.vnd1000 => l10n.banknoteEvalVnd1000,
        BanknoteDenomination.vnd2000 => l10n.banknoteEvalVnd2000,
        BanknoteDenomination.vnd5000 => l10n.banknoteEvalVnd5000,
        BanknoteDenomination.vnd10000 => l10n.banknoteEvalVnd10000,
        BanknoteDenomination.vnd20000 => l10n.banknoteEvalVnd20000,
        BanknoteDenomination.vnd50000 => l10n.banknoteEvalVnd50000,
        BanknoteDenomination.vnd100000 => l10n.banknoteEvalVnd100000,
        BanknoteDenomination.vnd200000 => l10n.banknoteEvalVnd200000,
        BanknoteDenomination.vnd500000 => l10n.banknoteEvalVnd500000,
        null => l10n.banknoteEvalUnclear,
      },
    };
