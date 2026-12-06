// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get homeTitle => 'SeeMate AI';

  @override
  String get usageGuideTitle => 'Usage guide';

  @override
  String get usageGuideListen => 'Listen in Vietnamese';

  @override
  String get usageGuideClose => 'Close guide';

  @override
  String get usageGuideText =>
      'Welcome to SeeMate AI. Choose Object recognition to hear what the camera sees, or Find object to select a supported item and hear its relative position. To read text, choose Read text, point the camera at the page, then choose Capture and read text. Choose Recognize banknotes to hear one Vietnamese note; a stable current denomination is announced again after about two seconds. This does not authenticate banknotes. Touch anywhere in the camera area to pause reading. Say Continue reading or choose an action to resume. Hold the microphone area, wait for vibration, speak and release to process. With TalkBack, activate once to start and again to finish; a Stop reading action is also available in its actions menu. SeeMate AI is not for navigation or obstacle avoidance.';

  @override
  String get chooseAssistanceMode => 'Choose an action';

  @override
  String get recognizeDescription => 'Hear what is in front of you';

  @override
  String get findDescription => 'Choose an object and hear its position';

  @override
  String get readDescription => 'Capture printed text and hear it aloud';

  @override
  String get detectionDetails => 'Detection details';

  @override
  String get retry => 'Retry';

  @override
  String get modeRecognize => 'Object recognition';

  @override
  String get modeFind => 'Find an object';

  @override
  String get modeRead => 'Read text';

  @override
  String cameraModeTitle(String mode) {
    return 'Mode: $mode';
  }

  @override
  String cameraFindingTarget(String target) {
    return 'Looking for $target...';
  }

  @override
  String cameraObjectPosition(String position) {
    return 'Position: $position';
  }

  @override
  String get cameraTextReady => 'Point the camera at text and capture it.';

  @override
  String get cameraReadingText => 'Reading text in the image.';

  @override
  String get cameraReadingPaused => 'Reading stopped';

  @override
  String get modeStop => 'Stop reading';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsDarkAppearance => 'Dark appearance';

  @override
  String get selectTargetTitle => 'Select object to find';

  @override
  String get cameraPermissionPrompt =>
      'SeeMate AI needs camera permission to recognize objects and read text.';

  @override
  String get cameraPermissionDeniedPermanent =>
      'Camera permission is permanently denied. Please grant permission in device Settings.';

  @override
  String get cameraOpening => 'Opening the camera.';

  @override
  String get cameraPreviewReady => 'Camera preview is ready.';

  @override
  String get captureText => 'Capture and read text';

  @override
  String get voiceListen => 'Speak a command';

  @override
  String get voicePreparing =>
      'Preparing microphone. Wait for vibration before speaking';

  @override
  String get voiceCancel => 'Listening. Tap to cancel';

  @override
  String get onlineDetectionUnavailable =>
      'Online object analysis is unavailable in this build.';

  @override
  String get voiceOfflineUnavailable =>
      'Offline Vietnamese command recognition is unavailable in this build.';

  @override
  String get voiceMicrophoneDenied =>
      'Microphone permission is required for voice commands. You can enable it in Android settings.';

  @override
  String get voiceNotUnderstood => 'Command not understood. Try again.';

  @override
  String get voiceCaptureRequiresTextMode =>
      'Open Read text before saying Capture.';

  @override
  String get ocrCaptureFailed =>
      'Could not capture an image. Hold the phone steady and try again.';

  @override
  String get ocrReadFailed =>
      'Could not read text from the image. Try again with clearer text.';

  @override
  String get offlineVoiceUnavailable =>
      'Offline Vietnamese speech is unavailable. Install a Vietnamese voice in your device\'s text-to-speech settings.';

  @override
  String get cameraDetectionReady => 'The camera is running.';

  @override
  String get detectionModelUnavailable =>
      'The local object detection model is unavailable in this build.';

  @override
  String get detectionInitializationFailed =>
      'The object detector could not start. Restart the app to try again.';

  @override
  String get detectionFailed =>
      'Object detection is temporarily unavailable. Try pointing the camera again.';

  @override
  String get detectionWaiting => 'Waiting for the first detection result.';

  @override
  String detectedScene(int count, String objects) {
    return 'There are $count objects. $objects.';
  }

  @override
  String detectionBounds(String label, String coordinates) {
    return 'Model label: $label. Frame box (left, top, right, bottom): $coordinates';
  }

  @override
  String get cameraPaused => 'The camera is paused.';

  @override
  String get cameraUnavailable =>
      'The camera is unavailable. Close other apps using it and try again.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get noDetectionFeedback =>
      'Cannot identify clearly. Please move closer or increase lighting.';

  @override
  String get unsupportedObject =>
      'This object is not currently supported for search.';

  @override
  String get ocrEmptyFeedback =>
      'No text detected in image. Please try again with clearer focus.';

  @override
  String get speechRateLabel => 'Speech rate';

  @override
  String get duplicateSuppressionLabel =>
      'Duplicate announcement suppression (seconds)';

  @override
  String get save => 'Save';

  @override
  String get savedSuccess => 'Settings saved successfully';

  @override
  String get saveError => 'Failed to save settings';

  @override
  String get settingsLoadError =>
      'Could not load saved settings. Try again or save the settings shown here.';

  @override
  String get banknoteEvalTitle => 'Banknote evaluation';

  @override
  String get banknoteEvalWarning =>
      'Evaluation only. One note at a time. Does not verify authenticity.';

  @override
  String get banknoteEvalStart => 'Start scanning';

  @override
  String get banknoteEvalStop => 'Stop reading';

  @override
  String get banknoteEvalContinue => 'Continue scanning';

  @override
  String get banknoteEvalRepeat => 'Read again';

  @override
  String get banknoteEvalWaiting =>
      'Hold one note flat in front of the camera.';

  @override
  String get banknoteEvalUnclear =>
      'No stable denomination yet. Adjust the note in the frame.';

  @override
  String get banknoteEvalMultiple => 'Show only one note at a time.';

  @override
  String get banknoteEvalPaused =>
      'Reading stopped. Continue to start a new scan.';

  @override
  String get banknoteEvalFailed => 'Recognition unavailable. Stop and retry.';

  @override
  String get banknoteEvalMissing =>
      'This evaluation build has no banknote model.';

  @override
  String get banknoteEvalCamera =>
      'Camera unavailable or permission denied. Check Android settings and retry.';

  @override
  String get banknoteEvalSettings => 'Open Android settings';

  @override
  String get banknoteEvalVoice =>
      'Offline Vietnamese voice unavailable. Results are still shown.';

  @override
  String get banknoteEvalVnd1000 => 'Recognized: one thousand dong';

  @override
  String get banknoteEvalVnd2000 => 'Recognized: two thousand dong';

  @override
  String get banknoteEvalVnd5000 => 'Recognized: five thousand dong';

  @override
  String get banknoteEvalVnd10000 => 'Recognized: ten thousand dong';

  @override
  String get banknoteEvalVnd20000 => 'Recognized: twenty thousand dong';

  @override
  String get banknoteEvalVnd50000 => 'Recognized: fifty thousand dong';

  @override
  String get banknoteEvalVnd100000 => 'Recognized: one hundred thousand dong';

  @override
  String get banknoteEvalVnd200000 => 'Recognized: two hundred thousand dong';

  @override
  String get banknoteEvalVnd500000 => 'Recognized: five hundred thousand dong';

  @override
  String get modeBanknote => 'Recognize banknotes';

  @override
  String get banknoteDescription =>
      'Hear the denomination of one Vietnamese banknote';

  @override
  String get banknoteWarning =>
      'Denomination recognition only; does not authenticate banknotes.';

  @override
  String get banknoteContinue => 'Continue reading';

  @override
  String get banknoteMissing =>
      'This build does not include the banknote model.';

  @override
  String get banknoteVoiceRequiresMode =>
      'Open banknote recognition to use this command.';

  @override
  String get banknoteNoFreshResult =>
      'There is no fresh result to repeat. Hold a banknote in front of the camera.';

  @override
  String get voiceHold => 'Hold to speak a command';

  @override
  String get voiceStart => 'Start voice command';

  @override
  String get voiceFinish => 'Finish voice command';

  @override
  String get voiceProcessing => 'Processing command';

  @override
  String get voiceAskTarget =>
      'What would you like to find? Hold the microphone and say its name.';

  @override
  String get voiceHelpCommands =>
      'Say Vietnamese commands: Nhận diện to recognize objects, Tìm followed by the object name to find it, Đọc then Chụp to read text, or Tiền to recognize money. You can also say Dừng, Tiếp tục, Đọc lại, Nhanh hơn, Chậm hơn, Sáng, Tối, or Đổi màu.';

  @override
  String get voiceHelpOnline =>
      'Say Online to analyze one image over the network.';

  @override
  String get voiceLightAppearanceApplied => 'Switched to light appearance.';

  @override
  String get voiceDarkAppearanceApplied => 'Switched to dark appearance.';

  @override
  String get speechSlower => 'Slower';

  @override
  String get speechFaster => 'Faster';

  @override
  String get speechRateDefault => 'Default';

  @override
  String get speechRateMinimum => 'Already at the slowest rate';

  @override
  String get speechRateMaximum => 'Already at the fastest rate';

  @override
  String get speechRateSample => 'Speech rate updated';

  @override
  String get speechRateIntro => 'Say read faster, read slower or default rate.';

  @override
  String get voiceNoFreshResult =>
      'No current result. Scan again or capture the text again.';

  @override
  String get voicePauseHint =>
      'Touch the camera area to pause; hold to speak. A Stop reading action is available in TalkBack.';

  @override
  String get onlineSettingsTitle => 'Allow online analysis';

  @override
  String get onlineSettingsSummary =>
      'Sends an image when you request online analysis or search.';

  @override
  String get onlineConsentTitle => 'Allow image uploads?';

  @override
  String get onlineConsentBody =>
      'Each online request sends one camera image to the SeeMate server and then Google Gemini. Search requests also send the object name. You can turn off uploads in Settings.';

  @override
  String get onlineConsentCancel => 'Cancel';

  @override
  String get onlineConsentAllow => 'Allow';

  @override
  String get onlineWifiOnly => 'Upload on Wi-Fi only';

  @override
  String get onlineAction => 'Analyze online';

  @override
  String get onlineContinue => 'Continue reading';

  @override
  String get onlineEnterTarget => 'Enter an object to find';

  @override
  String get onlineTargetLabel => 'Object name';

  @override
  String get onlineRequestAgain => 'Request again to check a new image.';

  @override
  String get onlineReturnToCamera =>
      'Return to the camera screen to use this command.';

  @override
  String get onlineInvalidTarget => 'The search target is invalid.';

  @override
  String get onlineImageError => 'Could not prepare an image for analysis.';

  @override
  String get onlineWifiNoInternet =>
      'Wi-Fi has no validated internet connection.';

  @override
  String get onlineNetworkError =>
      'A suitable network connection is unavailable.';

  @override
  String get onlineServerError => 'Could not reach the SeeMate server.';

  @override
  String get onlineTimeout => 'Online analysis timed out.';

  @override
  String get onlineLimit =>
      'The service is busy or its quota is exhausted. Try again later.';

  @override
  String get onlineServiceError =>
      'The online analysis service returned an error.';

  @override
  String get onlineCancelled => 'Online analysis stopped.';

  @override
  String get onlineUncertain => 'Could not identify the object in this image.';

  @override
  String get onlineWorking => 'Analyzing the image online.';

  @override
  String onlineObjectLeft(String name) {
    return '$name on the left';
  }

  @override
  String onlineObjectCenter(String name) {
    return '$name in the center';
  }

  @override
  String onlineObjectRight(String name) {
    return '$name on the right';
  }

  @override
  String onlineResult(String name) {
    return 'In the captured image: $name.';
  }
}
