# Yêu cầu phát triển dự án: SeeMate AI

## Sản phẩm

SeeMate AI là ứng dụng Android hỗ trợ người khiếm thị và người có thị lực suy giảm nhận biết môi trường qua camera điện thoại và phản hồi giọng nói. Ứng dụng giúp người dùng chủ động hơn khi tìm vật dụng, đọc chữ trên giấy tờ hoặc nhãn sản phẩm, và biết vị trí tương đối của một vật trong khung hình.

MVP tập trung vào nhận diện và tìm đồ vật, đọc văn bản bằng OCR và thông báo vị trí trái/giữa/phải. Các luồng cốt lõi xử lý trên thiết bị khi có đủ mô hình và dữ liệu ngôn ngữ. Hai phần mở rộng là nhận diện mệnh giá tiền Việt trên máy và phân tích đồ vật online theo yêu cầu.

Tài liệu này là nguồn chuẩn cho tổng quan sản phẩm: vấn đề, người dùng mục tiêu, phạm vi MVP và giới hạn. [PRD SeeMate AI](../tasks/prd-seemate-ai.md) là nguồn chuẩn cho user story, yêu cầu chi tiết, tiêu chí nghiệm thu và chỉ số đánh giá; các mục tương ứng bên dưới chỉ là bản tóm tắt. Khi thay đổi phạm vi hoặc yêu cầu, phải cập nhật hai tài liệu cùng nhau và giải quyết rõ mọi mâu thuẫn trước khi triển khai phần bị ảnh hưởng.

## Trạng thái và cách đọc

Màn hình hỗ trợ Android có bốn chế độ trên thiết bị. Bản có cấu hình backend hiển thị thêm Phân tích online. Nhận diện đồ vật, tiền và lệnh nói ngoại tuyến cần các mô hình và thư viện tương ứng khi [đóng gói APK](../android/app/build.gradle). Các tiêu chí nghiệm thu bên dưới vẫn cần kiểm chứng. Xem [hiện trạng mã nguồn](codebase-summary.md#implementation-status).

Các lựa chọn và bằng chứng kỹ thuật còn thiếu được theo dõi tập trung trong [sổ quyết định chưa chốt của PRD](../tasks/prd-seemate-ai.md#96-open-decisions-and-validation-gaps). Danh sách lớp đồ vật, cấu hình thử nghiệm và thiết bị mục tiêu bên dưới cần được xác nhận bằng mô hình, dữ liệu và benchmark thực tế.

## Vấn đề và người dùng mục tiêu

Người khiếm thị, người có thị lực suy giảm và một số người cao tuổi thường khó tự tìm vật dụng, đọc thông tin in hoặc xác định vật thể đang nằm về phía nào. Việc phải nhờ người khác cho các tác vụ này làm giảm tính chủ động trong sinh hoạt hằng ngày.

SeeMate AI phục vụ chủ yếu người dùng nói tiếng Việt. Trải nghiệm phải ưu tiên thao tác không cần nhìn màn hình, nhưng vẫn hiển thị kết quả trực quan cho người dùng có thị lực suy giảm và người kiểm thử.

## Mục tiêu MVP

- Cho phép kích hoạt nhận diện đồ vật, tìm đồ vật, đọc văn bản, chụp ảnh trong chế độ đọc, dừng đọc và trở về màn hình chọn chế độ bằng lệnh nói tiếng Việt hoặc điều khiển cảm ứng có thể truy cập.
- Nhận diện các lớp đồ vật được mô hình hỗ trợ, lọc kết quả không đủ tin cậy, rồi đọc tên và vị trí trái/giữa/phải.
- Trích xuất văn bản tiếng Việt từ camera bằng OCR và đọc nội dung bằng Text-to-Speech.
- Cho phép object detection và OCR hoạt động khi mất mạng nếu mô hình, gói OCR và dữ liệu giọng nói cần thiết đã được cài đặt.
- Hạn chế thông báo lặp và đưa hướng dẫn điều chỉnh camera khi hình ảnh không đủ chất lượng.
- Kiểm thử các luồng cốt lõi với người dùng mục tiêu hoặc quy trình đánh giá accessibility tương đương.

## Phạm vi chức năng

1. **Điều khiển và accessibility:** cung cấp các thao tác Nhận diện đồ vật, Tìm đồ vật, Đọc văn bản và Dừng đọc; hỗ trợ TalkBack, nhãn tiếng Việt, thứ tự focus rõ ràng và vùng chạm tối thiểu 48 x 48 dp.
2. **Nhận diện đồ vật:** xử lý khung hình camera bằng mô hình TensorFlow Lite/LiteRT trên thiết bị; chỉ báo các lớp được hỗ trợ và vượt ngưỡng tin cậy.
3. **Tìm đồ vật:** ứng dụng ánh xạ lệnh tiếng Việt như “Tìm chai nước” sang khóa đối tượng trong [danh mục nhãn trên thiết bị](../lib/features/object_detection/domain/v1_detection_catalog.dart). Chỉ thông báo thành công khi tìm thấy đúng đối tượng yêu cầu.
4. **Vị trí tương đối:** chia chiều ngang khung hình thành ba vùng trái, giữa và phải theo tâm bounding box; đây không phải phép đo khoảng cách.
5. **Đọc văn bản:** chọn “Đọc văn bản” để mở khung xem, rồi bấm nút chụp hoặc nói “Chụp”. ML Kit xử lý một khung hình trên máy và ứng dụng đọc kết quả bằng giọng Việt. “Tiếp tục đọc” đọc lại từ đầu nội dung OCR hiện có.
6. **Xử lý không chắc chắn:** khi ảnh tối, mờ, lệch hoặc kết quả dưới ngưỡng, ứng dụng đưa hướng dẫn điều chỉnh thay vì khẳng định kết quả.
7. **Ngoại tuyến và lưu cục bộ:** không yêu cầu tài khoản. Ứng dụng lưu trên máy trạng thái hướng dẫn lần đầu và các tùy chọn như giao diện, tốc độ đọc, phản hồi giọng nói, khoảng chống lặp, cho phép online và chỉ dùng Wi-Fi.

Vùng micro phủ khung camera. Chạm nhanh để dừng đọc và tạm ngưng phản hồi tự động mà không cần quyền ghi âm. Giữ đến khi máy rung, nói rồi thả để gửi lệnh. Với TalkBack, kích hoạt lần lượt để bắt đầu và kết thúc ghi âm, dùng thao tác “Dừng đọc” trong menu của micro để ngắt giọng. Xem [các thay đổi giao diện và lệnh nói](../tasks/tasks-seemate-ux-improvements.md).

## Phạm vi nhận diện và tìm vật v1

| Nhóm | Lớp đồ vật |
| --- | --- |
| Đồ dùng cá nhân | Phone, Backpack |
| Đồ uống | Bottle, Cup |
| Đồ ăn | Apple, Banana |
| Đồ dùng gia đình | Chair, Table (bàn ăn), Book, Remote |
| Thiết bị điện tử | Laptop, Keyboard, Mouse |
| Vật dụng khác | Clock, Scissors, Umbrella |

Danh mục trên thiết bị giới hạn ở 16 lớp trên. Ví tiền, chìa khóa và bánh mì
không có trong danh sách chọn mục tiêu. Bản có backend có thể tìm các vật
ngoài danh mục qua yêu cầu online riêng. Ví dụ lệnh tìm trên máy gồm
“Tìm chai nước” → `Bottle`, “Tìm điện thoại” → `Phone`, “Tìm quyển sách” →
`Book` và “Tìm cái ghế” → `Chair`.

## Yêu cầu phi chức năng

- **Khả năng tiếp cận:** mọi chức năng cốt lõi phải có phương án điều khiển cảm ứng khi Speech-to-Text ngoại tuyến không khả dụng; không dùng màu sắc làm kênh thông tin duy nhất.
- **Riêng tư:** các luồng cốt lõi không ghi log, lưu hoặc truyền khung hình camera. Không đồng bộ lịch sử hoặc cài đặt lên đám mây. Chỉ yêu cầu phân tích hoặc tìm vật online đã được cho phép mới được gửi ảnh theo quy định bên dưới.
- **Hiệu năng tương tác:** xử lý khung hình bất đồng bộ và giới hạn tần suất inference để giao diện phản hồi được, âm thanh dễ nghe và không chồng lấn.
- **Độ ổn định phản hồi:** ngưỡng tin cậy mặc định là 0,50. Nhận diện cần 2 lần thấy cùng vật trong tối đa 3 khung hình đã xử lý và hạn chế đọc lại cùng cảnh. Tìm vật cần 3 khung hình liên tiếp và chống lặp cùng vật/vùng trong 2 giây theo mặc định. Xem [cấu hình và yêu cầu đo kiểm](../tasks/prd-seemate-ai.md#93-confidence-threshold-and-duplicate-suppression).
- **Thiết bị mục tiêu:** Android API 29+ (Android 10+), ARM64, RAM từ 4 GB, camera autofocus và đủ bộ nhớ cho ứng dụng/mô hình. Samsung, Xiaomi và OPPO là nhóm thiết bị kiểm thử đại diện; đây chưa phải cam kết tương thích.

## Công nghệ và kiến trúc hiện tại

- Flutter với Dart 3, Riverpod 2 quản lý trạng thái tính năng và GetIt/Injectable khởi tạo các phụ thuộc.
- Camera Android để lấy khung hình sau khi được cấp quyền.
- EfficientDet-Lite0 dạng TensorFlow Lite qua MediaPipe Tasks Vision cho nhận diện đồ vật.
- Google ML Kit Text Recognition với bộ nhận dạng Latin đóng gói trong APK cho OCR.
- Zipformer qua Sherpa-ONNX cho lệnh thoại và Android TextToSpeech với giọng Việt ngoại tuyến cho phản hồi.
- SharedPreferences cho cài đặt cục bộ.

## Giới hạn và ngoài phạm vi

- Không đo khoảng cách, độ sâu, kích thước vật thể hoặc đưa ra lộ trình đi lại an toàn.
- Không thay thế gậy trắng, chó dẫn đường, huấn luyện định hướng-di chuyển hoặc thiết bị hỗ trợ chuyên dụng.
- Không bảo đảm phát hiện tất cả vật cản, đồ vật hoặc văn bản trong mọi điều kiện ánh sáng và góc camera.
- Các luồng cốt lõi không xử lý ảnh trên đám mây. MVP không có tài khoản, đồng bộ đa thiết bị, lưu ảnh camera hoặc lịch sử nhận diện.
- Không cam kết Speech-to-Text hoạt động ngoại tuyến trên mọi thiết bị Android.
- Không nhận diện khuôn mặt, cảm xúc, xác thực tiền tệ, chẩn đoán y khoa hoặc đưa ra quyết định an toàn quan trọng.
- Không phát hành iOS, web, desktop hoặc wearable trong MVP.

## Tiêu chí nghiệm thu cấp dự án

1. Trên thiết bị Android mục tiêu ở chế độ máy bay, object detection và OCR chạy được khi tài nguyên cần thiết đã cài đặt và không tạo yêu cầu mạng.
2. Người dùng hoàn tất được ba tác vụ: tìm một đồ vật được hỗ trợ, đọc đoạn văn bản ngắn và dừng phản hồi giọng nói bằng lệnh hoặc điều khiển cảm ứng.
3. Kết quả vị trí trái/giữa/phải chính xác từ 90% số lượt thử có detection đạt ngưỡng trong bộ cảnh kiểm thử đại diện.
4. Ít nhất 80% người kiểm thử mục tiêu hoặc accessibility proxy hoàn thành từng tác vụ cốt lõi mà không cần hỗ trợ sau onboarding.
5. Không còn lỗi accessibility P0/P1 tại thời điểm đánh giá MVP; `flutter analyze` và các test tự động liên quan phải thành công.

## Kiểm thử và an toàn người dùng

Phương pháp đo detection/OCR, bộ cảnh, thiết bị, độ trễ và quy trình thử nghiệm người dùng nằm trong [Evaluation protocol](evaluation-protocol.md). Các tiêu chí nghiệm thu ở trên vẫn chờ bằng chứng, bao gồm kết quả đủ 16 lớp trên bản tích hợp chạy trên thiết bị Android thật. Ngưỡng chất lượng, hiệu năng và quy mô thử nghiệm bổ sung trong PRD 9.6 cần được xác nhận qua pilot.

Kiểm thử phải bao gồm object detection, OCR, lệnh thoại, Text-to-Speech, quyền camera, chế độ máy bay và TalkBack. Nếu mời người khiếm thị hoặc người có thị lực suy giảm tham gia, cần có sự đồng ý tự nguyện, giải thích mục đích, bảo vệ dữ liệu cá nhân và chỉ dùng các nhiệm vụ an toàn như tìm chai nước trên bàn, tìm điện thoại trong khung hình hoặc đọc nhãn sản phẩm. Không yêu cầu người tham gia thực hiện nhiệm vụ di chuyển nguy hiểm.

## Nhận diện mệnh giá tiền Việt

[Bản đánh giá tích hợp](evaluation/banknote/integrated-test.md) dùng YOLO26 Vietnamese Money qua ONNX Runtime trên thiết bị. Chế độ Nhận diện tiền dùng chung camera và giọng đọc, xử lý một tờ mỗi lần với 9 mệnh giá từ 1.000 đến 500.000 đồng. Chỉ đọc lại cùng mệnh giá sau khoảng 2 giây khi khung hình mới vẫn xác nhận kết quả ổn định. Ứng dụng không đếm tờ, cộng tổng hoặc xác thực tiền thật/giả.

Trước khi phát hành, cần kiểm chứng cả hai mặt của từng mệnh giá, các cảnh không có tiền và giấy phép phân phối mô hình, thư viện. Xem [đặc tả nhận diện tiền](../tasks/prd-vietnamese-banknote-recognition.md).

## Phân tích đồ vật online — 06/12/2026

“Nhận diện đồ vật” luôn chạy trên máy. “Phân tích online” và “Tìm [tên vật]” ngoài danh mục 16 lớp dùng backend chuyển yêu cầu tới Gemini khi bản cài có cấu hình phù hợp. Đã thử LAN trên Android và xác minh proxy HTTPS trên Render Oregon với ảnh mẫu. Còn chờ [nghiệm thu APK HTTPS ngoài LAN](../tasks/tasks-online-object-detection.md#on11--đánh-giá-tài-liệu-và-bàn-giao).

Mặc định tắt online và bật “Chỉ Wi-Fi”. Nếu vừa đồng ý qua hộp thoại, người dùng cần yêu cầu lại. Khi mạng đáp ứng cài đặt, mỗi yêu cầu chủ động gửi một ảnh JPEG mới và tên vật nếu tìm kiếm. “Tiếp tục đọc” trong chế độ online có thể tạo yêu cầu mới với ảnh mới. Không lưu ảnh, ghi log nội dung, đưa ảnh vào bộ nhớ đệm hoặc hàng đợi gửi lại. Ngoại lệ này không áp dụng cho OCR, tiền, giọng nói, khung hình nền hoặc dữ liệu đo lường. Xem [hợp đồng ON01](../tasks/tasks-online-object-detection.md#12-hợp-đồng-tích-hợp-on01).
