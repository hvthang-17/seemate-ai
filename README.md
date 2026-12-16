# SeeMate AI

**Ứng dụng Android hỗ trợ người khiếm thị và người thị lực yếu sử dụng tiếng Việt**, kết hợp camera, AI chạy trên thiết bị và phản hồi bằng giọng nói để nhận diện đồ vật, tìm vật, đọc văn bản và nhận diện mệnh giá tiền Việt Nam.

Dự án phát triển từ **Flutter Agentic Starter** của tsnAnh, sử dụng Flutter/Dart, Riverpod và các bộ xử lý Android native. Mục tiêu là giảm thao tác nhìn và bấm chọn, giúp người dùng điều khiển bằng lệnh nói hoặc các vùng chạm ổn định.

> Đây là ứng dụng hỗ trợ nhận biết thông tin. Không dùng để dẫn đường, tránh chướng ngại vật, xác định khoảng cách an toàn hoặc kiểm tra tiền thật/giả.

## Mục lục

- [Trạng thái dự án](#trạng-thái-dự-án)
- [Chức năng hiện tại](#chức-năng-hiện-tại)
- [Cách sử dụng](#cách-sử-dụng)
- [Các lệnh nói](#các-lệnh-nói)
- [Công nghệ và model](#công-nghệ-và-model)
- [Kiến trúc và cấu trúc](#kiến-trúc-và-cấu-trúc)
- [Cài đặt môi trường](#cài-đặt-môi-trường)
- [Chạy và build APK](#chạy-và-build-apk)
- [Kiểm thử](#kiểm-thử)
- [Dữ liệu và quyền riêng tư](#dữ-liệu-và-quyền-riêng-tư)
- [Hạn chế hiện tại](#hạn-chế-hiện-tại)
- [Tài liệu và phát triển tiếp](#tài-liệu-và-phát-triển-tiếp)
- [Giấy phép](#giấy-phép)

## Trạng thái dự án

Mô tả được đối chiếu với mã nguồn ngày **16/12/2026**. Các lần thử thiết bị và triển khai có ngày riêng trong hồ sơ đánh giá.

| Hạng mục | Trạng thái |
| --- | --- |
| Chức năng hỗ trợ | Bốn chế độ trên thiết bị và Phân tích online trong bản có cấu hình backend |
| Demo HTTPS | Render Oregon đã trả HTTP 200 cho ảnh mẫu chìa khóa. APK tích hợp đã build, còn chờ thử Android ngoài LAN |
| Camera, OCR, TTS, STT và cài đặt cục bộ | Có adapter Android và luồng điều phối |
| Nhận diện tiền | Có trong bản nội bộ đóng gói model; người dùng đã xác nhận nhận diện được trong thử nghiệm trước |
| UX sau phản hồi thiết bị | Đã sửa vùng chạm micro, tỷ lệ preview, bỏ thanh Dừng đọc và rút gọn chế độ tiền |
| Kiểm thử đã ghi nhận | 203 test Flutter và analyzer sạch ở đợt đồng bộ giao diện; 14 test backend ON10 gồm PostgreSQL cục bộ |
| Kiểm chứng thực tế | Cần thử lại bản UX mới, TalkBack, toàn bộ mệnh giá/hai mặt và mức chính xác trên thiết bị mục tiêu |
| Phát hành chính thức | Chưa hoàn tất kiểm chứng chất lượng, ký phát hành và rà soát giấy phép model/runtime |

Các kết quả trên là bằng chứng của lần kiểm tra đã ghi nhận, không thay thế việc chạy lại kiểm tra trên checkout hoặc môi trường khác. Bản clone mới **không tự có đủ model/AAR**. Build mặc định và build nội bộ đầy đủ model có khả năng khác nhau.

Các luồng AI trên thiết bị chạy độc lập với backend. Bản demo HTTPS có thêm nhận diện qua Gemini, với khóa API đặt trên Render.

## Chức năng hiện tại

### 1. Nhận diện đồ vật

- Quét camera liên tục, lọc kết quả theo độ tin cậy và tính ổn định.
- Hiển thị tên và độ tin cậy. Đọc các vật đã nhận diện ổn định theo thứ tự **trái → giữa → phải trong khung hình**.
- Chỉ đọc khi vật ổn định qua ít nhất 2 trong 3 khung hình đã xử lý. Hạn chế đọc lại khi tập hợp vật và vị trí không đổi.
- Phạm vi hiện được ứng dụng công bố là **16 lớp**:

| Nhóm | Đồ vật |
| --- | --- |
| Đồ dùng cá nhân | Điện thoại, ba lô |
| Đồ uống và thực phẩm | Chai nước, cốc, quả táo, quả chuối |
| Đồ dùng gia đình | Ghế, bàn ăn, sách, điều khiển |
| Thiết bị điện tử | Máy tính xách tay, bàn phím, chuột máy tính |
| Đồ dùng khác | Đồng hồ, kéo, dù |

Danh mục thực tế nằm trong [v1_detection_catalog.dart](lib/features/object_detection/domain/v1_detection_catalog.dart). Các khóa như ví tiền, chìa khóa hoặc bánh mì có thể tồn tại trong domain để mở rộng sau, nhưng **không thuộc 16 lớp model hiện được hỗ trợ**.

### 2. Tìm đồ vật

- Chọn vật trong danh sách hoặc nói câu như **“Tìm chai nước”**.
- Khi tìm trên máy, chỉ thông báo khi mục tiêu ổn định ở cùng vùng trong 3 khung hình đã xử lý liên tiếp. Xem [quy tắc ổn định](tasks/prd-seemate-ai.md#93-confidence-threshold-and-duplicate-suppression).
- Hỗ trợ luồng hỏi tên vật: nói “Tìm vật”, nghe hướng dẫn rồi giữ micro để trả lời.
- Tìm trong 16 lớp bằng model trên thiết bị. Trên bản có backend, mục tiêu ngoài danh mục có thể được tìm qua Gemini sau khi người dùng đồng ý và đủ điều kiện mạng.

### 3. Đọc văn bản

- Mở preview, hướng camera vào chữ in rồi bấm chụp hoặc nói **“Chụp”**.
- OCR xử lý một khung hình và chuyển nội dung nhận dạng được sang giọng nói.
- Có thể dừng bằng vùng micro và yêu cầu đọc lại nội dung đã chụp.
- Bản hiện tại dùng ML Kit Text Recognition với bộ nhận dạng Latin; độ chính xác chữ Việt có dấu, bố cục phức tạp và chữ nhỏ vẫn cần đánh giá riêng.
- “Tiếp tục đọc” trong OCR đọc lại nội dung đã nhận dạng; chưa có tiếp tục chính xác từ câu bị ngắt.

### 4. Nhận diện tiền Việt Nam

- Nhận diện **một tờ tiền mỗi lần**, chạy trên thiết bị.
- Hỗ trợ 9 mệnh giá: **1.000, 2.000, 5.000, 10.000, 20.000, 50.000, 100.000, 200.000 và 500.000 đồng**.
- Chỉ đọc khi bằng chứng qua các khung hình đủ ổn định.
- Cùng mệnh giá có thể được đọc lại sau khoảng **2 giây**, khi các khung hình mới vẫn xác nhận tờ tiền ổn định; không dùng timer để phát lại kết quả cũ.
- Màn hình chính rút gọn còn kết quả/trạng thái cần thiết và lỗi quan trọng; đã bỏ các nút Nghe lại/Tiếp tục và chi tiết kỹ thuật riêng trong panel tiền.
- Không đếm số tờ, không cộng tổng tiền, không xác thực tiền thật/giả.

### 5. Phân tích online

- Mặc định **Phân tích online** tắt và **Chỉ Wi-Fi** bật. Nếu vừa đồng ý bật tính năng, hãy chọn hoặc nói lại lệnh. Hộp thoại chỉ lưu lựa chọn.
- Bản có backend cho phép chọn **Tìm đồ vật → Nhập tên vật cần tìm**. Vật trong danh mục vẫn được tìm trên máy. Mỗi yêu cầu online được phép gửi một JPEG mới và tên vật nếu có.
- Trong chế độ online, “Tiếp tục đọc” khi còn yêu cầu trước sẽ chụp và gửi ảnh mới sau khi kiểm tra lại điều kiện. “Nghe lại” chỉ nhắc cách yêu cầu lại.
- Bản HTTPS demo dùng proxy Python trên Render, PostgreSQL cho bộ đếm hạn mức và Gemini 3.1 Flash Lite. [Deploy Render và build APK HTTPS](docs/evaluation/online/render-free-deployment.md)

### 6. Giọng nói, cài đặt và khả năng tiếp cận

- Nhận lệnh tiếng Việt ngoại tuyến bằng Zipformer khi bản cài có đủ tài nguyên.
- Phát giọng đọc bằng Android TTS; kiểm tra giọng Việt ngoại tuyến sẵn có trên máy.
- Cài đặt tốc độ **0,5–2,0×**, bước **0,1×**, mặc định **1,0×**.
- Có điều chỉnh tốc độ bằng giọng nói hoặc nút/slider; lưu lựa chọn cục bộ.
- Có bật/tắt phản hồi tự động và chỉnh khoảng hạn chế lặp khi tìm vật. Khoảng lặp mệnh giá 2 giây thuộc cấu hình ổn định tiền riêng.
- Giao diện có bản địa hóa Việt/Anh, theme tối mặc định (đổi sang sáng trong Cài đặt hoặc qua micro), nhãn semantics, hỗ trợ tăng cỡ chữ và cách kích hoạt micro cho TalkBack. Vẫn còn một số chuỗi tiếng Việt trong code; chưa coi là bản địa hóa hoàn chỉnh.

## Cách sử dụng

1. Mở ứng dụng, nghe hoặc xem hướng dẫn lần đầu.
2. Chọn chức năng bằng nút chạm hoặc lệnh nói. Bản có backend hiển thị thêm nút **Phân tích online**.
3. Cấp quyền camera khi cần; cấp quyền micro khi muốn ra lệnh.
4. Hướng camera vào vật, văn bản hoặc một tờ tiền.

**Vùng micro phủ toàn bộ khung camera**, còn icon nét viền ở giữa giữ kích thước nhỏ hơn:

- **Chạm nhanh:** dừng tiếng đọc và giữ phản hồi tự động ở trạng thái tạm dừng, không cần nói lệnh hay cấp quyền ghi âm.
- **Giữ:** chuẩn bị ghi âm; đợi rung báo micro thực sự sẵn sàng rồi nói.
- **Thả:** kết thúc ghi âm và xử lý lệnh. Thả khi còn chuẩn bị sẽ hủy lượt nghe.
- **Đọc tiếp:** nói “Tiếp tục đọc”, chọn lại một chức năng hoặc chủ động chụp OCR. Thả micro/câu không hiểu không tự bật lại phản hồi.
- **TalkBack:** kích hoạt một lần để bắt đầu, lần nữa để kết thúc. Menu thao tác của micro có hành động Dừng đọc riêng.

Thanh Dừng đọc riêng dưới màn hình đã được bỏ theo phản hồi thử thiết bị. Khung camera và micro giữ vị trí khi đổi chế độ. Preview phủ kín khung bằng cách giữ tỷ lệ ảnh và cắt phần rìa khi cần. Bốn nút chức năng luôn có trong màn hình hỗ trợ; bố cục điều chỉnh theo kích thước cửa sổ.

## Các lệnh nói

Lệnh được khớp theo danh sách đã định nghĩa, không phải trợ lý hội thoại tổng quát. Có chuẩn hóa chữ hoa/thường, khoảng trắng và dấu câu cuối thông dụng.

| Mục đích | Lệnh và cách nói được hỗ trợ |
| --- | --- |
| Nhận diện đồ vật | “Nhận diện đồ vật”, “Nhận diện”, “Đồ vật”, “Xem phía trước” |
| Tìm mục tiêu | “Tìm [tên vật]”, ví dụ “Tìm ghế” hoặc “Tìm chìa khóa” |
| Phân tích một ảnh qua Gemini | “Online”, “Phân tích online” trên bản có backend và đã đồng ý gửi ảnh |
| Hỏi tên vật cần tìm | “Tìm”, “Tìm đồ vật”, “Tìm vật” |
| Chuyển sang OCR | “Đọc”, “Đọc chữ”, “Đọc văn bản” |
| Chụp OCR | “Chụp”, “Chụp ảnh”, “Chụp văn bản”, “Chụp và đọc văn bản”; chỉ thực hiện trong chế độ OCR |
| Nhận diện tiền | “Tiền”, “Nhận diện tiền”, “Đọc tiền”, “Đọc mệnh giá” |
| Dừng tiếng đọc | “Dừng”, “Dừng đọc”, “Ngừng đọc”, “Ngừng phát âm”, “Im lặng” |
| Tiếp tục phản hồi | “Tiếp tục”, “Tiếp tục đọc”, “Đọc tiếp” |
| Đọc lại | “Đọc lại”, “Nghe lại”, “Nhắc lại”; phụ thuộc chế độ và hiệu lực kết quả |
| Hướng dẫn | “Hướng dẫn”, “Tôi có thể nói gì” |
| Mở cài đặt | “Cài đặt”, “Cài đặt tốc độ đọc” |
| Điều chỉnh tốc độ | “Nhanh hơn”, “Chậm hơn”, “Đọc nhanh hơn”, “Đọc chậm hơn”, “Tốc độ mặc định”, “Tốc độ hiện tại” |
| Đổi giao diện | “Sáng”, “Tối”, “Giao diện sáng”, “Giao diện tối”, “Đổi màu” hoặc “Đổi màu ứng dụng” để chuyển qua lại |
| Trở về | “Quay lại”, “Về màn hình chính”; xử lý theo màn hình đang mở |

“Quay lại” trong cài đặt đóng màn hình cài đặt; tại màn hình hỗ trợ trở về chế độ chờ. Kết quả đồ vật trực tiếp không được đọc lại như một quan sát mới: ứng dụng yêu cầu quét lại. Tiền có kiểm tra độ mới; OCR dùng tài liệu đã chụp. Xem [bộ phân tích lệnh](lib/shared/assistance_contracts/voice_command_contract.dart) và [task cải tiến](tasks/tasks-seemate-ux-improvements.md) để biết chi tiết.

## Công nghệ và model

| Thành phần | Công nghệ đang dùng |
| --- | --- |
| Giao diện | Flutter, Material, font Be Vietnam Pro |
| Trạng thái | Riverpod 2, Notifier/AsyncNotifier, AsyncValue |
| DI và routing | GetIt, Injectable, GoRouter |
| Camera | Package camera và controller phiên camera dùng chung |
| Đồ vật | EfficientDet-Lite0 dạng TFLite qua MediaPipe Tasks Vision trên Android |
| Văn bản | ML Kit Text Recognition đóng gói |
| Lệnh nói | Zipformer Vietnamese 30M int8 qua Sherpa-ONNX 2.0.1 |
| Giọng đọc | Android TextToSpeech qua MethodChannel |
| Tiền | YOLO26 Vietnamese Money, best.onnx qua ONNX Runtime |
| Lưu cài đặt | SharedPreferences; dữ liệu hạ tầng cache/queue dùng Hive |
| Model/wire sinh mã | Freezed, json_serializable, build_runner |
| Bản địa hóa | ARB và flutter gen-l10n |

Model tiền được chọn từ **DangKhoa09/yolo26-vietnamese-money**; bản đánh giá ghim revision và SHA-256 trong [hồ sơ audit](docs/evaluation/banknote/README.md). Artifact nhận input float32 `[1,3,640,640]`, output `[1,13,8400]`; cần lọc điểm và NMS. Mapping class lấy từ metadata, không dựa vào thứ tự tăng dần mệnh giá.

Zipformer và ONNX tiền cùng mang thư viện native ONNX Runtime. Bản tích hợp kiểm tra hash/runtime theo ABI và tạo AAR Java/JNI dùng chung, thay vì giải quyết xung đột bằng chọn ngẫu nhiên một thư viện. Xem [tài liệu tích hợp nội bộ](docs/evaluation/banknote/integrated-test.md).

## Kiến trúc và cấu trúc

Luồng hỗ trợ chính:

```mermaid
flowchart TD
    UI[Màn hình hỗ trợ / cài đặt] --> STATE[Riverpod notifier / provider]
    MIC[Vùng micro / lệnh nói] --> STATE
    CAM[Camera session dùng chung] --> STATE
    STATE --> OBJ[MediaPipe: đồ vật / tìm vật]
    STATE --> OCR[ML Kit: văn bản]
    STATE --> MONEY[ONNX: mệnh giá]
    STATE -->|Khi được phép| ONLINE[Ảnh JPEG qua proxy tới Gemini]
    STATE --> SPEECH[Speech coordinator: Android TTS]
    STATE --> PREF[Preferences: lưu cài đặt]
```

- `presentation` quản lý UI và trạng thái; `domain` chứa contract, model và chính sách; `data` triển khai adapter/kho dữ liệu.
- Riverpod sở hữu trạng thái chức năng; GetIt/Injectable cấu thành dependency. Router tạo màn hình, không sở hữu notifier.
- Một camera session điều phối frame theo chế độ. Chuyển chế độ, tạm dừng, xuống nền và hủy tác vụ phải loại kết quả bất đồng bộ cũ.
- Speech coordinator dùng chung quản lý phát/ưu tiên/ngắt giọng; từng phiên micro có định danh riêng.
- Recognizer tiền được tạo khi cần và giải phóng theo vòng đời. Không tạo thêm pipeline nhận diện song song để phục vụ UI.

```text
seemate-ai/
├── lib/
│   ├── app.dart                         # Bootstrap và adapter overrides
│   ├── main*.dart                       # Entry point theo cấu hình
│   ├── main_banknote_evaluation.dart     # Chẩn đoán tiền riêng
│   ├── core/                            # Camera, DI, router, theme, quyền, hạ tầng
│   ├── features/
│   │   ├── assistance/                  # Màn hình chung, lệnh nói, điều phối
│   │   ├── object_detection/            # Adapter nhận diện đồ vật
│   │   ├── online_detection/            # Chụp JPEG, kiểm tra quyền gửi và gọi proxy
│   │   ├── banknote_recognition/        # Model, ổn định, nhận diện tiền
│   │   ├── text_reading/                # OCR
│   │   ├── speech/                      # STT/TTS Android
│   │   └── settings/                    # Cài đặt và lưu preferences
│   ├── shared/                          # Contracts, i18n, widget dùng chung
│   └── widgetbook/                      # Catalog thành phần UI
├── android/app/src/                     # Native channel và source set theo model
├── assets/                              # Font và tài nguyên ứng dụng
├── test/                                # Domain, provider, widget, adapter/tooling
├── server/                              # Proxy aiohttp, hạn mức PostgreSQL và test backend
├── tool/online/                         # Công cụ probe Gemini với ảnh mẫu
├── tool/banknote/                       # Tải/audit model, runtime và build nội bộ
├── docs/                                # Kiến trúc, hướng dẫn, hồ sơ đánh giá
├── tasks/                               # PRD và backlog chức năng/cải tiến
└── okf-memory/                          # Bộ nhớ quyết định và thay đổi dự án
```

Hạ tầng starter như Dio, cache, hàng đợi HTTP offline, auth/session helpers, Widgetbook vẫn tồn tại. Bản demo online dùng transport riêng trong `lib/features/online_detection/` và proxy trong `server/`.

## Cài đặt môi trường

- Flutter: ràng buộc dự án **>=3.44.0**; CI ghim **3.47.1**.
- Dart: ràng buộc **^3.10.0**; dùng Dart đi kèm bản Flutter tương ứng.
- Android SDK, platform/build tools và NDK tương thích cấu hình Flutter.
- JDK 17/21; CI dùng JDK 17, script nội bộ có thể tự tìm JDK 21 trên Windows hoặc nhận `-JavaHome`.
- Python 3 cho script chuẩn bị/kiểm tra model tiền; các gói audit bổ sung theo tài liệu đánh giá.
- Thiết bị Android có camera/micro và giọng Việt TTS ngoại tuyến. Đã có thử nghiệm trước trên Realme 5i Android 10; đây không phải cam kết mọi thiết bị đều tương thích.

```powershell
flutter doctor -v
flutter pub get
flutter devices
```

## Chạy và build APK

### A. Chạy ứng dụng để phát triển giao diện

Từ thư mục gốc:

```powershell
flutter pub get
flutter run -t lib/main.dart
```

| Cấu hình Dart | Entry point |
| --- | --- |
| Development | lib/main.dart |
| Staging | lib/main_staging.dart |
| Production | lib/main_production.dart |
| Chẩn đoán tiền riêng | lib/main_banknote_evaluation.dart |

Các entry point development/staging/production chọn cấu hình ứng dụng; không phải ba native Android flavor hoàn chỉnh. Cấu hình mạng mẫu còn thuộc hạ tầng starter, không phải backend Gemini hoặc dịch vụ nhận diện.

Chạy/build mặc định **không tự tải hoặc đóng gói EfficientDet, Zipformer và model tiền**. Adapter có thể thông báo thiếu model; không dùng lần chạy này để kết luận AI đã hoạt động đầy đủ.

### B. Build staging thông thường

```powershell
flutter build apk --release -t lib/main_staging.dart
```

APK Flutter thông thường nằm tại `build/app/outputs/flutter-apk/app-release.apk`. Build release hiện vẫn dùng debug signing; cần cấu hình ký phát hành trước khi phân phối chính thức.

### C. Build nội bộ có đủ model

Đây là đường build để thử cả bốn chức năng. Chuẩn bị đầu vào theo các tài liệu:

1. [Đồ vật và giọng nói trên Realme 5i](docs/evaluation/text_speech/n3-integrated-realme-5i.md).
2. [Zipformer: model ZIP, AAR và hash](docs/evaluation/text_speech/n3-03-voice-commands.md).
3. [Model tiền và hồ sơ audit](docs/evaluation/banknote/README.md).
4. [Runtime/model tích hợp](docs/evaluation/banknote/integrated-test.md).

Script hiện trông đợi các tài nguyên cục bộ, không có sẵn trong clone:

```text
.dart_tool/
├── seemate-n2/model/efficientdet_lite0.tflite
├── seemate-zipformer/
│   ├── model/zipformer-vi-30m-int8.zip
│   └── maven/com/k2fsa/sherpa-onnx/2.0.1/sherpa-onnx-2.0.1.aar
└── seemate-banknote/
    ├── model/best.onnx
    ├── runtime-audit/onnxruntime-android-1.28.2.zip
    └── python/onnxruntime/                # LICENSE và ThirdPartyNotices.txt
```

Tải model tiền được ghim bằng:

```powershell
python tool/banknote/fetch_model.py
```

Lệnh trên chỉ chuẩn bị model tiền, chưa chuẩn bị tất cả model/runtime còn lại. Khi đủ đầu vào:

```powershell
& ./tool/banknote/build_integrated_test.ps1
# Nếu cần chọn JDK cụ thể:
# & ./tool/banknote/build_integrated_test.ps1 -JavaHome 'C:/duong-dan/jdk-21'
```

Script kiểm tra model/runtime, tạo shared runtime và gọi Gradle release. APK đầu ra:

```text
build/app/outputs/apk/release/seemate-banknote-internal.apk
```

- Nhãn: **SeeMate AI — Test**.
- Package: `dev.example.flutteragenticstarter.banknoteinternal`.
- Cài riêng với app chính; quyền và preferences cũng riêng.
- Bản đánh giá tiền đơn lẻ dùng suffix `.banknotespike` và entry point chẩn đoán riêng.
- File `seemate-ux-feedback-internal.apk`, nếu còn trong thư mục build, là bản sao đặt tên cho lần bàn giao UX trước; script chuẩn không tự tạo tên này.

Có thể cài bản test bằng ADB sau khi bật USB debugging:

```powershell
adb devices
adb install -r build/app/outputs/apk/release/seemate-banknote-internal.apk
```

Không cần chạy backend trên máy tính khi dùng APK đã đóng gói đủ model. Mạng chỉ cần trong giai đoạn tải dependency/model hoặc cài tài nguyên giọng đọc ban đầu nếu thiết bị chưa có.

### D. Sinh mã và Widgetbook

Chạy khi sửa ARB hoặc nguồn annotation tương ứng:

```powershell
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
```

Không sửa thủ công `*.g.dart`, `*.freezed.dart`, `*.config.dart` hay localization sinh tự động.

```powershell
flutter run -t lib/widgetbook/widgetbook.dart -d chrome
```

Widgetbook chỉ là catalog UI; Android là nền tảng sản phẩm đang được tích hợp.

## Kiểm thử

```powershell
flutter analyze
flutter test
```

Ví dụ các nhóm kiểm tra liên quan đến luồng chính:

```powershell
flutter test test/features/assistance
flutter test test/features/banknote_recognition
flutter test test/features/online_detection
flutter test test/features/settings
flutter test test/features/speech
```

Bộ test có kiểm tra parser lệnh, adapter, trạng thái/lifecycle, camera, độ ổn định tiền, lưu cài đặt, thao tác giữ–thả, TalkBack semantics và layout. Các test không thay thế việc thử phần cứng hoặc đánh giá với người khiếm thị.

[Workflow CI](.github/workflows/dart.yml) khai báo Flutter 3.47.1, JDK 17, sinh mã, `dart analyze`, `flutter test` và build APK staging. **Cả `push` và `pull_request` trong `on:` đều đang bị chú thích**, kể cả bộ lọc tag `v1.*`. Hiện không có sự kiện kích hoạt workflow. Chạy kiểm tra cục bộ và dùng bản tích hợp có model để thử trên Android.

Khi thử Android thật, cần ghi nhận:

- Cấp/từ chối/thu hồi quyền camera và micro.
- Chạm ở mép preview, giữ–thả, thả sớm, TalkBack, chữ lớn và xoay màn hình.
- Chuyển bốn chế độ, xuống nền/quay lại; không phát kết quả cũ.
- OCR thực tế, 16 lớp đồ vật, đủ 9 mệnh giá và hai mặt tiền.
- Tắt mạng/chế độ máy bay, thiếu giọng TTS, độ trễ, bộ nhớ và nhiệt độ.

Xem [quy trình đánh giá](docs/evaluation-protocol.md) và [task cải tiến UX](tasks/tasks-seemate-ux-improvements.md). Nếu gặp lỗi khóa `output.dill` trên Windows, có thể chạy từng file test riêng; xử lý đủ dung lượng ổ tạm trước khi chạy lại. Không coi lỗi môi trường là bằng chứng test hành vi đạt.

## Dữ liệu và quyền riêng tư

- Camera/micro cần quyền runtime; người dùng có thể dùng nút chạm khi STT không sẵn có.
- Luồng AI cốt lõi xử lý tại thiết bị; không tự chuyển sang Gemini hoặc cloud STT.
- Chỉ các yêu cầu phân tích hoặc tìm vật online do người dùng chủ động yêu cầu mới gửi một JPEG và tên mục tiêu nếu có. Proxy chuyển yêu cầu tới Gemini. PostgreSQL lưu thời điểm tính hạn mức.
- Frame và âm thanh được xử lý trong bộ nhớ; không thiết kế lưu lịch sử ảnh, văn bản OCR hoặc bản ghi âm để đồng bộ.
- Ứng dụng lưu cục bộ tốc độ đọc, phản hồi giọng nói, khoảng hạn chế lặp, ngưỡng nhận diện, ranh giới vùng, giao diện sáng/tối, trạng thái hướng dẫn và tùy chọn online/chỉ Wi-Fi.
- Bootstrap dùng analytics composite rỗng, không khởi tạo Firebase/PostHog telemetry. Sự tồn tại của package/hạ tầng mạng không có nghĩa đang gửi dữ liệu nhận diện.
- [Gradle](android/app/build.gradle) chọn manifest theo bản build. Bản tích hợp offline loại quyền `INTERNET`. Bản LAN và HTTPS dùng manifest riêng có quyền mạng. Vẫn cần kiểm tra lưu lượng trên thiết bị.

## Hạn chế hiện tại

- Mô hình đồ vật không nhận diện mọi vật; chìa khóa, ví tiền và bánh mì chưa thuộc danh mục hiện hỗ trợ.
- Nhận diện phụ thuộc ánh sáng, góc chụp, độ che khuất và độ ổn định camera; phần trăm confidence không phải độ chính xác đã đo trên người dùng.
- OCR chữ Việt/bố cục và lệnh nói trong tiếng nền cần đánh giá thêm; từng có trường hợp model STT giải mã âm thanh im lặng thành chữ trong thử runtime.
- Nhận diện tiền chưa có bằng chứng nghiệm thu đầy đủ 9 mệnh giá/hai mặt và tập cảnh âm tính; không suy ra chất lượng từ test tensor hoặc xác nhận một lần nhận diện thành công.
- TalkBack, cử chỉ, vùng chạm và tỷ lệ preview bản UX mới cần được thử lại trên thiết bị thật và với người dùng mục tiêu.
- iOS/web/desktop có hạ tầng Flutter nhưng chưa là các bản sản phẩm có cùng khả năng Android.
- Model và runtime cần chuẩn bị riêng. Demo online giới hạn toàn dịch vụ ở 12 lượt/phút, 300 lượt/ngày và tối đa 3 yêu cầu đồng thời trên mỗi tiến trình. Endpoint demo công khai và Render Free có thời gian khởi động lại khi rảnh.

## Tài liệu và phát triển tiếp

| Tài liệu | Nội dung |
| --- | --- |
| [Mục lục tài liệu](docs/README.md) | Điểm vào các hướng dẫn |
| [PDR](docs/project-overview-pdr.md) | Mục tiêu, người dùng, phạm vi |
| [PRD](tasks/prd-seemate-ai.md) | Yêu cầu và tiêu chí nghiệm thu |
| [Task cải tiến UX/UI](tasks/tasks-seemate-ux-improvements.md) | Thay đổi tăng dần, lệnh nói, bằng chứng kiểm thử |
| [Task nhận diện tiền](tasks/prd-vietnamese-banknote-recognition.md) | Model, giai đoạn tích hợp và gate chất lượng/giấy phép |
| [Kiến trúc](docs/system-architecture.md) | Thành phần, dependency và vòng đời |
| [Codebase summary](docs/codebase-summary.md) | Snapshot triển khai; đối chiếu với source khi có khác biệt |
| [Code standards](docs/code-standards.md) | Quy tắc code và khả năng tiếp cận |
| [Demo online và HTTPS](docs/evaluation/online/render-free-deployment.md) | Cấu hình Render, build APK và nghiệm thu |
| [Quick start](docs/quick-start-guide.md) | Hướng dẫn phát triển |
| [Roadmap](docs/development-roadmap.md) | Trình tự phát triển và bằng chứng |
| [Đóng góp](CONTRIBUTING.md) | Hướng dẫn đóng góp |

Khi phát triển, giữ thay đổi tập trung, tái sử dụng pipeline đang có và không ghi đè thay đổi chưa commit của người khác. Đọc [AGENTS.md](AGENTS.md) và quy tắc dự án; chỉ sinh lại code khi đầu vào liên quan thay đổi. Những tài liệu đánh giá cũ mô tả thao tác micro/nút của từng bản thử có thể khác UX hiện tại; dùng source và task cải tiến để xác định hành vi mới nhất.

Danh tính kỹ thuật còn kế thừa starter: Dart package `flutter_agentic_starter`, namespace/application ID chính `dev.example.flutteragenticstarter`, phiên bản pubspec `1.0.0+1`. Đổi tên launcher sang SeeMate AI không tự đổi package ID. Công cụ `project_setup` có sẵn cho dự án phái sinh nhưng không cần chạy để sử dụng checkout này.

## Giấy phép

Mã nguồn nền được cung cấp theo [MIT — tsnAnh](LICENSE). Điều này **không bao phủ tự động mọi model/runtime** được đóng gói:

- Model tiền: model card ghi MIT nhưng metadata weights ghi AGPL-3.0; cần làm rõ trước phân phối.
- Model Zipformer: hồ sơ đánh giá ghi nhận CC BY-NC-ND 4.0; cần rà soát điều kiện sử dụng/phân phối. Runtime Sherpa-ONNX có giấy phép Apache 2.0 riêng.
- Provenance notices của runtime ONNX dùng chung vẫn có hạng mục cần hoàn tất cho bản phát hành.
- Font Be Vietnam Pro đi kèm [OFL.txt](assets/fonts/be_vietnam_pro/OFL.txt).

Các APK đầy đủ model hiện dùng cho đánh giá nội bộ. Xem hồ sơ audit và tài liệu model trước khi phát hành; chọn model hoặc build thành công không đồng nghĩa đã được thông qua giấy phép và nghiệm thu sản phẩm.
