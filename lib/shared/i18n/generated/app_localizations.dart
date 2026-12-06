import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'SeeMate AI'**
  String get homeTitle;

  /// No description provided for @usageGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage guide'**
  String get usageGuideTitle;

  /// No description provided for @usageGuideListen.
  ///
  /// In en, this message translates to:
  /// **'Listen in Vietnamese'**
  String get usageGuideListen;

  /// No description provided for @usageGuideClose.
  ///
  /// In en, this message translates to:
  /// **'Close guide'**
  String get usageGuideClose;

  /// No description provided for @usageGuideText.
  ///
  /// In en, this message translates to:
  /// **'Welcome to SeeMate AI. Choose Object recognition to hear what the camera sees, or Find object to select a supported item and hear its relative position. To read text, choose Read text, point the camera at the page, then choose Capture and read text. Choose Recognize banknotes to hear one Vietnamese note; a stable current denomination is announced again after about two seconds. This does not authenticate banknotes. Touch anywhere in the camera area to pause reading. Say Continue reading or choose an action to resume. Hold the microphone area, wait for vibration, speak and release to process. With TalkBack, activate once to start and again to finish; a Stop reading action is also available in its actions menu. SeeMate AI is not for navigation or obstacle avoidance.'**
  String get usageGuideText;

  /// No description provided for @chooseAssistanceMode.
  ///
  /// In en, this message translates to:
  /// **'Choose an action'**
  String get chooseAssistanceMode;

  /// No description provided for @recognizeDescription.
  ///
  /// In en, this message translates to:
  /// **'Hear what is in front of you'**
  String get recognizeDescription;

  /// No description provided for @findDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose an object and hear its position'**
  String get findDescription;

  /// No description provided for @readDescription.
  ///
  /// In en, this message translates to:
  /// **'Capture printed text and hear it aloud'**
  String get readDescription;

  /// No description provided for @detectionDetails.
  ///
  /// In en, this message translates to:
  /// **'Detection details'**
  String get detectionDetails;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @modeRecognize.
  ///
  /// In en, this message translates to:
  /// **'Object recognition'**
  String get modeRecognize;

  /// No description provided for @modeFind.
  ///
  /// In en, this message translates to:
  /// **'Find an object'**
  String get modeFind;

  /// No description provided for @modeRead.
  ///
  /// In en, this message translates to:
  /// **'Read text'**
  String get modeRead;

  /// No description provided for @cameraModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Mode: {mode}'**
  String cameraModeTitle(String mode);

  /// No description provided for @cameraFindingTarget.
  ///
  /// In en, this message translates to:
  /// **'Looking for {target}...'**
  String cameraFindingTarget(String target);

  /// No description provided for @cameraObjectPosition.
  ///
  /// In en, this message translates to:
  /// **'Position: {position}'**
  String cameraObjectPosition(String position);

  /// No description provided for @cameraTextReady.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at text and capture it.'**
  String get cameraTextReady;

  /// No description provided for @cameraReadingText.
  ///
  /// In en, this message translates to:
  /// **'Reading text in the image.'**
  String get cameraReadingText;

  /// No description provided for @cameraReadingPaused.
  ///
  /// In en, this message translates to:
  /// **'Reading stopped'**
  String get cameraReadingPaused;

  /// No description provided for @modeStop.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get modeStop;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsDarkAppearance.
  ///
  /// In en, this message translates to:
  /// **'Dark appearance'**
  String get settingsDarkAppearance;

  /// No description provided for @selectTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'Select object to find'**
  String get selectTargetTitle;

  /// No description provided for @cameraPermissionPrompt.
  ///
  /// In en, this message translates to:
  /// **'SeeMate AI needs camera permission to recognize objects and read text.'**
  String get cameraPermissionPrompt;

  /// No description provided for @cameraPermissionDeniedPermanent.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is permanently denied. Please grant permission in device Settings.'**
  String get cameraPermissionDeniedPermanent;

  /// No description provided for @cameraOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening the camera.'**
  String get cameraOpening;

  /// No description provided for @cameraPreviewReady.
  ///
  /// In en, this message translates to:
  /// **'Camera preview is ready.'**
  String get cameraPreviewReady;

  /// No description provided for @captureText.
  ///
  /// In en, this message translates to:
  /// **'Capture and read text'**
  String get captureText;

  /// No description provided for @voiceListen.
  ///
  /// In en, this message translates to:
  /// **'Speak a command'**
  String get voiceListen;

  /// No description provided for @voicePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing microphone. Wait for vibration before speaking'**
  String get voicePreparing;

  /// No description provided for @voiceCancel.
  ///
  /// In en, this message translates to:
  /// **'Listening. Tap to cancel'**
  String get voiceCancel;

  /// No description provided for @onlineDetectionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Online object analysis is unavailable in this build.'**
  String get onlineDetectionUnavailable;

  /// No description provided for @voiceOfflineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Offline Vietnamese command recognition is unavailable in this build.'**
  String get voiceOfflineUnavailable;

  /// No description provided for @voiceMicrophoneDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required for voice commands. You can enable it in Android settings.'**
  String get voiceMicrophoneDenied;

  /// No description provided for @voiceNotUnderstood.
  ///
  /// In en, this message translates to:
  /// **'Command not understood. Try again.'**
  String get voiceNotUnderstood;

  /// No description provided for @voiceCaptureRequiresTextMode.
  ///
  /// In en, this message translates to:
  /// **'Open Read text before saying Capture.'**
  String get voiceCaptureRequiresTextMode;

  /// No description provided for @ocrCaptureFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not capture an image. Hold the phone steady and try again.'**
  String get ocrCaptureFailed;

  /// No description provided for @ocrReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read text from the image. Try again with clearer text.'**
  String get ocrReadFailed;

  /// No description provided for @offlineVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Offline Vietnamese speech is unavailable. Install a Vietnamese voice in your device\'s text-to-speech settings.'**
  String get offlineVoiceUnavailable;

  /// No description provided for @cameraDetectionReady.
  ///
  /// In en, this message translates to:
  /// **'The camera is running.'**
  String get cameraDetectionReady;

  /// No description provided for @detectionModelUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The local object detection model is unavailable in this build.'**
  String get detectionModelUnavailable;

  /// No description provided for @detectionInitializationFailed.
  ///
  /// In en, this message translates to:
  /// **'The object detector could not start. Restart the app to try again.'**
  String get detectionInitializationFailed;

  /// No description provided for @detectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Object detection is temporarily unavailable. Try pointing the camera again.'**
  String get detectionFailed;

  /// No description provided for @detectionWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the first detection result.'**
  String get detectionWaiting;

  /// No description provided for @detectedScene.
  ///
  /// In en, this message translates to:
  /// **'There are {count} objects. {objects}.'**
  String detectedScene(int count, String objects);

  /// No description provided for @detectionBounds.
  ///
  /// In en, this message translates to:
  /// **'Model label: {label}. Frame box (left, top, right, bottom): {coordinates}'**
  String detectionBounds(String label, String coordinates);

  /// No description provided for @cameraPaused.
  ///
  /// In en, this message translates to:
  /// **'The camera is paused.'**
  String get cameraPaused;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The camera is unavailable. Close other apps using it and try again.'**
  String get cameraUnavailable;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// No description provided for @noDetectionFeedback.
  ///
  /// In en, this message translates to:
  /// **'Cannot identify clearly. Please move closer or increase lighting.'**
  String get noDetectionFeedback;

  /// No description provided for @unsupportedObject.
  ///
  /// In en, this message translates to:
  /// **'This object is not currently supported for search.'**
  String get unsupportedObject;

  /// No description provided for @ocrEmptyFeedback.
  ///
  /// In en, this message translates to:
  /// **'No text detected in image. Please try again with clearer focus.'**
  String get ocrEmptyFeedback;

  /// No description provided for @speechRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Speech rate'**
  String get speechRateLabel;

  /// No description provided for @duplicateSuppressionLabel.
  ///
  /// In en, this message translates to:
  /// **'Duplicate announcement suppression (seconds)'**
  String get duplicateSuppressionLabel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @savedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Settings saved successfully'**
  String get savedSuccess;

  /// No description provided for @saveError.
  ///
  /// In en, this message translates to:
  /// **'Failed to save settings'**
  String get saveError;

  /// No description provided for @settingsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load saved settings. Try again or save the settings shown here.'**
  String get settingsLoadError;

  /// No description provided for @banknoteEvalTitle.
  ///
  /// In en, this message translates to:
  /// **'Banknote evaluation'**
  String get banknoteEvalTitle;

  /// No description provided for @banknoteEvalWarning.
  ///
  /// In en, this message translates to:
  /// **'Evaluation only. One note at a time. Does not verify authenticity.'**
  String get banknoteEvalWarning;

  /// No description provided for @banknoteEvalStart.
  ///
  /// In en, this message translates to:
  /// **'Start scanning'**
  String get banknoteEvalStart;

  /// No description provided for @banknoteEvalStop.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get banknoteEvalStop;

  /// No description provided for @banknoteEvalContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue scanning'**
  String get banknoteEvalContinue;

  /// No description provided for @banknoteEvalRepeat.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get banknoteEvalRepeat;

  /// No description provided for @banknoteEvalWaiting.
  ///
  /// In en, this message translates to:
  /// **'Hold one note flat in front of the camera.'**
  String get banknoteEvalWaiting;

  /// No description provided for @banknoteEvalUnclear.
  ///
  /// In en, this message translates to:
  /// **'No stable denomination yet. Adjust the note in the frame.'**
  String get banknoteEvalUnclear;

  /// No description provided for @banknoteEvalMultiple.
  ///
  /// In en, this message translates to:
  /// **'Show only one note at a time.'**
  String get banknoteEvalMultiple;

  /// No description provided for @banknoteEvalPaused.
  ///
  /// In en, this message translates to:
  /// **'Reading stopped. Continue to start a new scan.'**
  String get banknoteEvalPaused;

  /// No description provided for @banknoteEvalFailed.
  ///
  /// In en, this message translates to:
  /// **'Recognition unavailable. Stop and retry.'**
  String get banknoteEvalFailed;

  /// No description provided for @banknoteEvalMissing.
  ///
  /// In en, this message translates to:
  /// **'This evaluation build has no banknote model.'**
  String get banknoteEvalMissing;

  /// No description provided for @banknoteEvalCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable or permission denied. Check Android settings and retry.'**
  String get banknoteEvalCamera;

  /// No description provided for @banknoteEvalSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Android settings'**
  String get banknoteEvalSettings;

  /// No description provided for @banknoteEvalVoice.
  ///
  /// In en, this message translates to:
  /// **'Offline Vietnamese voice unavailable. Results are still shown.'**
  String get banknoteEvalVoice;

  /// No description provided for @banknoteEvalVnd1000.
  ///
  /// In en, this message translates to:
  /// **'Recognized: one thousand dong'**
  String get banknoteEvalVnd1000;

  /// No description provided for @banknoteEvalVnd2000.
  ///
  /// In en, this message translates to:
  /// **'Recognized: two thousand dong'**
  String get banknoteEvalVnd2000;

  /// No description provided for @banknoteEvalVnd5000.
  ///
  /// In en, this message translates to:
  /// **'Recognized: five thousand dong'**
  String get banknoteEvalVnd5000;

  /// No description provided for @banknoteEvalVnd10000.
  ///
  /// In en, this message translates to:
  /// **'Recognized: ten thousand dong'**
  String get banknoteEvalVnd10000;

  /// No description provided for @banknoteEvalVnd20000.
  ///
  /// In en, this message translates to:
  /// **'Recognized: twenty thousand dong'**
  String get banknoteEvalVnd20000;

  /// No description provided for @banknoteEvalVnd50000.
  ///
  /// In en, this message translates to:
  /// **'Recognized: fifty thousand dong'**
  String get banknoteEvalVnd50000;

  /// No description provided for @banknoteEvalVnd100000.
  ///
  /// In en, this message translates to:
  /// **'Recognized: one hundred thousand dong'**
  String get banknoteEvalVnd100000;

  /// No description provided for @banknoteEvalVnd200000.
  ///
  /// In en, this message translates to:
  /// **'Recognized: two hundred thousand dong'**
  String get banknoteEvalVnd200000;

  /// No description provided for @banknoteEvalVnd500000.
  ///
  /// In en, this message translates to:
  /// **'Recognized: five hundred thousand dong'**
  String get banknoteEvalVnd500000;

  /// No description provided for @modeBanknote.
  ///
  /// In en, this message translates to:
  /// **'Recognize banknotes'**
  String get modeBanknote;

  /// No description provided for @banknoteDescription.
  ///
  /// In en, this message translates to:
  /// **'Hear the denomination of one Vietnamese banknote'**
  String get banknoteDescription;

  /// No description provided for @banknoteWarning.
  ///
  /// In en, this message translates to:
  /// **'Denomination recognition only; does not authenticate banknotes.'**
  String get banknoteWarning;

  /// No description provided for @banknoteContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get banknoteContinue;

  /// No description provided for @banknoteMissing.
  ///
  /// In en, this message translates to:
  /// **'This build does not include the banknote model.'**
  String get banknoteMissing;

  /// No description provided for @banknoteVoiceRequiresMode.
  ///
  /// In en, this message translates to:
  /// **'Open banknote recognition to use this command.'**
  String get banknoteVoiceRequiresMode;

  /// No description provided for @banknoteNoFreshResult.
  ///
  /// In en, this message translates to:
  /// **'There is no fresh result to repeat. Hold a banknote in front of the camera.'**
  String get banknoteNoFreshResult;

  /// No description provided for @voiceHold.
  ///
  /// In en, this message translates to:
  /// **'Hold to speak a command'**
  String get voiceHold;

  /// No description provided for @voiceStart.
  ///
  /// In en, this message translates to:
  /// **'Start voice command'**
  String get voiceStart;

  /// No description provided for @voiceFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish voice command'**
  String get voiceFinish;

  /// No description provided for @voiceProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing command'**
  String get voiceProcessing;

  /// No description provided for @voiceAskTarget.
  ///
  /// In en, this message translates to:
  /// **'What would you like to find? Hold the microphone and say its name.'**
  String get voiceAskTarget;

  /// No description provided for @voiceHelpCommands.
  ///
  /// In en, this message translates to:
  /// **'Say Vietnamese commands: Nhận diện to recognize objects, Tìm followed by the object name to find it, Đọc then Chụp to read text, or Tiền to recognize money. You can also say Dừng, Tiếp tục, Đọc lại, Nhanh hơn, Chậm hơn, Sáng, Tối, or Đổi màu.'**
  String get voiceHelpCommands;

  /// No description provided for @voiceHelpOnline.
  ///
  /// In en, this message translates to:
  /// **'Say Online to analyze one image over the network.'**
  String get voiceHelpOnline;

  /// No description provided for @voiceLightAppearanceApplied.
  ///
  /// In en, this message translates to:
  /// **'Switched to light appearance.'**
  String get voiceLightAppearanceApplied;

  /// No description provided for @voiceDarkAppearanceApplied.
  ///
  /// In en, this message translates to:
  /// **'Switched to dark appearance.'**
  String get voiceDarkAppearanceApplied;

  /// No description provided for @speechSlower.
  ///
  /// In en, this message translates to:
  /// **'Slower'**
  String get speechSlower;

  /// No description provided for @speechFaster.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get speechFaster;

  /// No description provided for @speechRateDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get speechRateDefault;

  /// No description provided for @speechRateMinimum.
  ///
  /// In en, this message translates to:
  /// **'Already at the slowest rate'**
  String get speechRateMinimum;

  /// No description provided for @speechRateMaximum.
  ///
  /// In en, this message translates to:
  /// **'Already at the fastest rate'**
  String get speechRateMaximum;

  /// No description provided for @speechRateSample.
  ///
  /// In en, this message translates to:
  /// **'Speech rate updated'**
  String get speechRateSample;

  /// No description provided for @speechRateIntro.
  ///
  /// In en, this message translates to:
  /// **'Say read faster, read slower or default rate.'**
  String get speechRateIntro;

  /// No description provided for @voiceNoFreshResult.
  ///
  /// In en, this message translates to:
  /// **'No current result. Scan again or capture the text again.'**
  String get voiceNoFreshResult;

  /// No description provided for @voicePauseHint.
  ///
  /// In en, this message translates to:
  /// **'Touch the camera area to pause; hold to speak. A Stop reading action is available in TalkBack.'**
  String get voicePauseHint;

  /// No description provided for @onlineSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow online analysis'**
  String get onlineSettingsTitle;

  /// No description provided for @onlineSettingsSummary.
  ///
  /// In en, this message translates to:
  /// **'Sends an image when you request online analysis or search.'**
  String get onlineSettingsSummary;

  /// No description provided for @onlineConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow image uploads?'**
  String get onlineConsentTitle;

  /// No description provided for @onlineConsentBody.
  ///
  /// In en, this message translates to:
  /// **'Each online request sends one camera image to the SeeMate server and then Google Gemini. Search requests also send the object name. You can turn off uploads in Settings.'**
  String get onlineConsentBody;

  /// No description provided for @onlineConsentCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get onlineConsentCancel;

  /// No description provided for @onlineConsentAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get onlineConsentAllow;

  /// No description provided for @onlineWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Upload on Wi-Fi only'**
  String get onlineWifiOnly;

  /// No description provided for @onlineAction.
  ///
  /// In en, this message translates to:
  /// **'Analyze online'**
  String get onlineAction;

  /// No description provided for @onlineContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get onlineContinue;

  /// No description provided for @onlineEnterTarget.
  ///
  /// In en, this message translates to:
  /// **'Enter an object to find'**
  String get onlineEnterTarget;

  /// No description provided for @onlineTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Object name'**
  String get onlineTargetLabel;

  /// No description provided for @onlineRequestAgain.
  ///
  /// In en, this message translates to:
  /// **'Request again to check a new image.'**
  String get onlineRequestAgain;

  /// No description provided for @onlineReturnToCamera.
  ///
  /// In en, this message translates to:
  /// **'Return to the camera screen to use this command.'**
  String get onlineReturnToCamera;

  /// No description provided for @onlineInvalidTarget.
  ///
  /// In en, this message translates to:
  /// **'The search target is invalid.'**
  String get onlineInvalidTarget;

  /// No description provided for @onlineImageError.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare an image for analysis.'**
  String get onlineImageError;

  /// No description provided for @onlineWifiNoInternet.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi has no validated internet connection.'**
  String get onlineWifiNoInternet;

  /// No description provided for @onlineNetworkError.
  ///
  /// In en, this message translates to:
  /// **'A suitable network connection is unavailable.'**
  String get onlineNetworkError;

  /// No description provided for @onlineServerError.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the SeeMate server.'**
  String get onlineServerError;

  /// No description provided for @onlineTimeout.
  ///
  /// In en, this message translates to:
  /// **'Online analysis timed out.'**
  String get onlineTimeout;

  /// No description provided for @onlineLimit.
  ///
  /// In en, this message translates to:
  /// **'The service is busy or its quota is exhausted. Try again later.'**
  String get onlineLimit;

  /// No description provided for @onlineServiceError.
  ///
  /// In en, this message translates to:
  /// **'The online analysis service returned an error.'**
  String get onlineServiceError;

  /// No description provided for @onlineCancelled.
  ///
  /// In en, this message translates to:
  /// **'Online analysis stopped.'**
  String get onlineCancelled;

  /// No description provided for @onlineUncertain.
  ///
  /// In en, this message translates to:
  /// **'Could not identify the object in this image.'**
  String get onlineUncertain;

  /// No description provided for @onlineWorking.
  ///
  /// In en, this message translates to:
  /// **'Analyzing the image online.'**
  String get onlineWorking;

  /// No description provided for @onlineObjectLeft.
  ///
  /// In en, this message translates to:
  /// **'{name} on the left'**
  String onlineObjectLeft(String name);

  /// No description provided for @onlineObjectCenter.
  ///
  /// In en, this message translates to:
  /// **'{name} in the center'**
  String onlineObjectCenter(String name);

  /// No description provided for @onlineObjectRight.
  ///
  /// In en, this message translates to:
  /// **'{name} on the right'**
  String onlineObjectRight(String name);

  /// No description provided for @onlineResult.
  ///
  /// In en, this message translates to:
  /// **'In the captured image: {name}.'**
  String onlineResult(String name);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
