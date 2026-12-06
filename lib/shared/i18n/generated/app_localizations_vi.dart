// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get homeTitle => 'SeeMate AI';

  @override
  String get usageGuideTitle => 'Hướng dẫn sử dụng';

  @override
  String get usageGuideListen => 'Nghe hướng dẫn';

  @override
  String get usageGuideClose => 'Đóng hướng dẫn';

  @override
  String get usageGuideText =>
      'Để nghe mệnh giá, chọn Nhận diện tiền rồi đưa từng tờ tiền phẳng vào camera. Mệnh giá được đọc lại khoảng hai giây khi tờ tiền vẫn được nhận diện ổn định. Chức năng không kiểm tra tiền thật hay giả. Chào mừng bạn đến với SeeMate AI. Chọn Nhận diện đồ vật để nghe tên những vật trong khung hình. Chọn Tìm đồ vật và chọn vật bạn muốn tìm để nghe vị trí của vật trong khung hình.\n\nĐể nghe đọc chữ in, chọn Đọc văn bản, hướng máy ảnh vào trang giấy rồi chọn Chụp và đọc văn bản. Chạm vào bất kỳ vị trí nào trong khung camera để dừng đọc. Nói Tiếp tục đọc hoặc chọn lại chức năng để đọc tiếp.\n\nNếu bản cài hỗ trợ lệnh giọng nói, giữ micro, đợi máy rung rồi nói và thả tay để xử lý. Khi bật TalkBack, kích hoạt micro để bắt đầu, kích hoạt lần nữa để kết thúc. SeeMate AI không dùng để dẫn đường hoặc tránh chướng ngại vật.';

  @override
  String get chooseAssistanceMode => 'Bạn muốn làm gì?';

  @override
  String get recognizeDescription => 'Nghe tên đồ vật trước mặt';

  @override
  String get findDescription => 'Chọn một đồ vật và nghe vị trí';

  @override
  String get readDescription => 'Chụp văn bản để nghe đọc';

  @override
  String get detectionDetails => 'Chi tiết nhận diện';

  @override
  String get retry => 'Thử lại';

  @override
  String get modeRecognize => 'Nhận diện đồ vật';

  @override
  String get modeFind => 'Tìm đồ vật';

  @override
  String get modeRead => 'Đọc văn bản';

  @override
  String cameraModeTitle(String mode) {
    return 'Chế độ: $mode';
  }

  @override
  String cameraFindingTarget(String target) {
    return 'Đang tìm $target...';
  }

  @override
  String cameraObjectPosition(String position) {
    return 'Vị trí: $position';
  }

  @override
  String get cameraTextReady => 'Hướng camera vào văn bản rồi chụp.';

  @override
  String get cameraReadingText => 'Đang đọc văn bản trong ảnh.';

  @override
  String get cameraReadingPaused => 'Đã dừng đọc';

  @override
  String get modeStop => 'Dừng đọc';

  @override
  String get settingsTitle => 'Cài đặt';

  @override
  String get settingsDarkAppearance => 'Giao diện tối';

  @override
  String get selectTargetTitle => 'Chọn đồ vật muốn tìm';

  @override
  String get cameraPermissionPrompt =>
      'SeeMate AI cần quyền máy ảnh để nhận diện đồ vật và đọc chữ.';

  @override
  String get cameraPermissionDeniedPermanent =>
      'Quyền máy ảnh đã bị từ chối vĩnh viễn. Vui lòng mở Cài đặt thiết bị để cấp quyền.';

  @override
  String get cameraOpening => 'Đang mở máy ảnh.';

  @override
  String get cameraPreviewReady => 'Đã mở máy ảnh.';

  @override
  String get captureText => 'Chụp và đọc văn bản';

  @override
  String get voiceListen => 'Nói lệnh';

  @override
  String get voicePreparing => 'Đang chuẩn bị micro. Đợi rung trước khi nói';

  @override
  String get voiceCancel => 'Đang nghe. Chạm để hủy';

  @override
  String get onlineDetectionUnavailable =>
      'Bản này chưa hỗ trợ phân tích đồ vật online.';

  @override
  String get voiceOfflineUnavailable =>
      'Bản này chưa có bộ nhận lệnh tiếng Việt ngoại tuyến.';

  @override
  String get voiceMicrophoneDenied =>
      'Cần quyền micro để nhận lệnh. Bạn có thể cấp quyền trong Cài đặt Android.';

  @override
  String get voiceNotUnderstood => 'Chưa hiểu lệnh. Hãy thử lại.';

  @override
  String get voiceCaptureRequiresTextMode =>
      'Hãy mở chế độ Đọc văn bản trước khi nói Chụp.';

  @override
  String get ocrCaptureFailed =>
      'Không lấy được ảnh. Hãy giữ máy ổn định và thử lại.';

  @override
  String get ocrReadFailed =>
      'Không đọc được văn bản trong ảnh. Hãy thử lại với chữ rõ hơn.';

  @override
  String get offlineVoiceUnavailable =>
      'Chưa có giọng tiếng Việt ngoại tuyến. Hãy cài giọng tiếng Việt trong phần cài đặt chuyển văn bản thành giọng nói của thiết bị.';

  @override
  String get cameraDetectionReady => 'Máy ảnh đang hoạt động.';

  @override
  String get detectionModelUnavailable =>
      'Bản này chưa có mô hình nhận diện đồ vật trên thiết bị.';

  @override
  String get detectionInitializationFailed =>
      'Không khởi động được bộ nhận diện. Hãy mở lại ứng dụng để thử lại.';

  @override
  String get detectionFailed =>
      'Chưa thể nhận diện đồ vật. Hãy thử hướng lại máy ảnh.';

  @override
  String get detectionWaiting => 'Đang chờ kết quả nhận diện đầu tiên.';

  @override
  String detectedScene(int count, String objects) {
    return 'Có $count đồ vật. $objects.';
  }

  @override
  String detectionBounds(String label, String coordinates) {
    return 'Nhãn mô hình: $label. Khung vật thể (trái, trên, phải, dưới): $coordinates';
  }

  @override
  String get cameraPaused => 'Máy ảnh đang tạm dừng.';

  @override
  String get cameraUnavailable =>
      'Không mở được máy ảnh. Hãy đóng ứng dụng khác đang dùng máy ảnh rồi thử lại.';

  @override
  String get openSettings => 'Mở cài đặt';

  @override
  String get noDetectionFeedback =>
      'Không nhận diện rõ. Hãy đưa máy gần hơn hoặc tăng ánh sáng.';

  @override
  String get unsupportedObject => 'Vật thể này hiện chưa được hỗ trợ tìm kiếm.';

  @override
  String get ocrEmptyFeedback =>
      'Không tìm thấy văn bản nào trong ảnh. Hãy thử lại rõ nét hơn.';

  @override
  String get speechRateLabel => 'Tốc độ đọc giọng nói';

  @override
  String get duplicateSuppressionLabel =>
      'Khoảng thời gian chống lặp thông báo (giây)';

  @override
  String get save => 'Lưu';

  @override
  String get savedSuccess => 'Đã lưu cài đặt thành công';

  @override
  String get saveError => 'Không thể lưu cài đặt';

  @override
  String get settingsLoadError =>
      'Không thể tải cài đặt đã lưu. Hãy thử lại hoặc lưu cài đặt đang hiển thị.';

  @override
  String get banknoteEvalTitle => 'Đánh giá nhận diện tiền';

  @override
  String get banknoteEvalWarning =>
      'Bản đánh giá. Đưa từng tờ tiền vào camera. Không kiểm tra tiền thật/giả.';

  @override
  String get banknoteEvalStart => 'Bắt đầu quét';

  @override
  String get banknoteEvalStop => 'Dừng đọc';

  @override
  String get banknoteEvalContinue => 'Tiếp tục quét';

  @override
  String get banknoteEvalRepeat => 'Nghe lại';

  @override
  String get banknoteEvalWaiting =>
      'Đưa một tờ tiền phẳng trước camera và giữ máy ổn định.';

  @override
  String get banknoteEvalUnclear =>
      'Chưa nhận diện ổn định. Hãy điều chỉnh tờ tiền trong khung hình.';

  @override
  String get banknoteEvalMultiple => 'Hãy đưa từng tờ tiền vào camera.';

  @override
  String get banknoteEvalPaused => 'Đã dừng đọc. Chọn Tiếp tục để quét lại.';

  @override
  String get banknoteEvalFailed => 'Không thể nhận diện. Hãy dừng và thử lại.';

  @override
  String get banknoteEvalMissing => 'Bản đánh giá này chưa có model tiền.';

  @override
  String get banknoteEvalCamera =>
      'Camera chưa sẵn sàng hoặc bị từ chối quyền. Kiểm tra Cài đặt Android rồi thử lại.';

  @override
  String get banknoteEvalSettings => 'Mở Cài đặt Android';

  @override
  String get banknoteEvalVoice =>
      'Chưa có giọng Việt ngoại tuyến. Kết quả vẫn được hiển thị.';

  @override
  String get banknoteEvalVnd1000 => 'Nhận diện được: một nghìn đồng';

  @override
  String get banknoteEvalVnd2000 => 'Nhận diện được: hai nghìn đồng';

  @override
  String get banknoteEvalVnd5000 => 'Nhận diện được: năm nghìn đồng';

  @override
  String get banknoteEvalVnd10000 => 'Nhận diện được: mười nghìn đồng';

  @override
  String get banknoteEvalVnd20000 => 'Nhận diện được: hai mươi nghìn đồng';

  @override
  String get banknoteEvalVnd50000 => 'Nhận diện được: năm mươi nghìn đồng';

  @override
  String get banknoteEvalVnd100000 => 'Nhận diện được: một trăm nghìn đồng';

  @override
  String get banknoteEvalVnd200000 => 'Nhận diện được: hai trăm nghìn đồng';

  @override
  String get banknoteEvalVnd500000 => 'Nhận diện được: năm trăm nghìn đồng';

  @override
  String get modeBanknote => 'Nhận diện tiền';

  @override
  String get banknoteDescription => 'Nghe mệnh giá một tờ tiền Việt Nam';

  @override
  String get banknoteWarning =>
      'Chỉ nhận diện mệnh giá, không kiểm tra tiền thật/giả.';

  @override
  String get banknoteContinue => 'Tiếp tục đọc';

  @override
  String get banknoteMissing =>
      'Bản ứng dụng này chưa có model nhận diện tiền.';

  @override
  String get banknoteVoiceRequiresMode =>
      'Hãy mở Nhận diện tiền để dùng lệnh này.';

  @override
  String get banknoteNoFreshResult =>
      'Chưa có kết quả mới để đọc lại. Hãy giữ tờ tiền trước camera.';

  @override
  String get voiceHold => 'Giữ để nói lệnh';

  @override
  String get voiceStart => 'Bắt đầu nói lệnh';

  @override
  String get voiceFinish => 'Kết thúc nói lệnh';

  @override
  String get voiceProcessing => 'Đang xử lý lệnh';

  @override
  String get voiceAskTarget => 'Bạn muốn tìm vật gì? Giữ micro để nói tên vật.';

  @override
  String get voiceHelpCommands =>
      'Nói Nhận diện để quét đồ vật, Tìm rồi nói tên vật, Đọc rồi Chụp để đọc văn bản, hoặc Tiền để nghe mệnh giá. Bạn cũng có thể nói Dừng, Tiếp tục, Đọc lại, Nhanh hơn, Chậm hơn, Sáng, Tối hoặc Đổi màu.';

  @override
  String get voiceHelpOnline => 'Nói Online để phân tích một ảnh qua mạng.';

  @override
  String get voiceLightAppearanceApplied => 'Đã chuyển sang giao diện sáng.';

  @override
  String get voiceDarkAppearanceApplied => 'Đã chuyển sang giao diện tối.';

  @override
  String get speechSlower => 'Chậm hơn';

  @override
  String get speechFaster => 'Nhanh hơn';

  @override
  String get speechRateDefault => 'Mặc định';

  @override
  String get speechRateMinimum => 'Đã ở tốc độ chậm nhất';

  @override
  String get speechRateMaximum => 'Đã ở tốc độ nhanh nhất';

  @override
  String get speechRateSample => 'Đã cập nhật tốc độ đọc';

  @override
  String get speechRateIntro =>
      'Bạn có thể nói Đọc nhanh hơn, Đọc chậm hơn hoặc Tốc độ mặc định.';

  @override
  String get voiceNoFreshResult =>
      'Chưa có kết quả còn hiệu lực. Hãy quét lại hoặc chụp lại văn bản.';

  @override
  String get voicePauseHint =>
      'Chạm vùng camera để dừng đọc, giữ để nói lệnh. Có thao tác Dừng đọc trong menu TalkBack.';

  @override
  String get onlineSettingsTitle => 'Cho phép phân tích online';

  @override
  String get onlineSettingsSummary =>
      'Chỉ gửi ảnh khi bạn yêu cầu phân tích hoặc tìm vật online.';

  @override
  String get onlineConsentTitle => 'Cho phép gửi ảnh?';

  @override
  String get onlineConsentBody =>
      'Mỗi yêu cầu online gửi một ảnh camera đến máy chủ SeeMate, rồi đến Google Gemini. Khi tìm vật, tên vật bạn yêu cầu cũng được gửi. Bạn có thể tắt quyền gửi ảnh trong Cài đặt.';

  @override
  String get onlineConsentCancel => 'Hủy';

  @override
  String get onlineConsentAllow => 'Đồng ý';

  @override
  String get onlineWifiOnly => 'Chỉ gửi qua Wi-Fi';

  @override
  String get onlineAction => 'Phân tích online';

  @override
  String get onlineContinue => 'Tiếp tục đọc';

  @override
  String get onlineEnterTarget => 'Nhập tên vật cần tìm';

  @override
  String get onlineTargetLabel => 'Tên đồ vật';

  @override
  String get onlineRequestAgain => 'Hãy yêu cầu lại để kiểm tra ảnh mới.';

  @override
  String get onlineReturnToCamera =>
      'Hãy quay lại màn hình camera để dùng lệnh này.';

  @override
  String get onlineInvalidTarget => 'Tên vật cần tìm không hợp lệ.';

  @override
  String get onlineImageError => 'Không lấy được ảnh để phân tích.';

  @override
  String get onlineWifiNoInternet =>
      'Wi-Fi chưa có kết nối Internet được xác nhận.';

  @override
  String get onlineNetworkError => 'Chưa có kết nối mạng phù hợp.';

  @override
  String get onlineServerError => 'Không kết nối được máy chủ SeeMate.';

  @override
  String get onlineTimeout => 'Quá thời gian chờ phân tích online.';

  @override
  String get onlineLimit =>
      'Dịch vụ đang bận hoặc đã hết hạn mức. Hãy thử lại sau.';

  @override
  String get onlineServiceError => 'Dịch vụ phân tích online đang gặp lỗi.';

  @override
  String get onlineCancelled => 'Đã dừng phân tích online.';

  @override
  String get onlineUncertain => 'Chưa xác định được vật trong ảnh này.';

  @override
  String get onlineWorking => 'Đang phân tích ảnh qua mạng.';

  @override
  String onlineObjectLeft(String name) {
    return '$name ở bên trái';
  }

  @override
  String onlineObjectCenter(String name) {
    return '$name ở giữa';
  }

  @override
  String onlineObjectRight(String name) {
    return '$name ở bên phải';
  }

  @override
  String onlineResult(String name) {
    return 'Trong ảnh vừa chụp: $name.';
  }
}
