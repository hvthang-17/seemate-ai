# Task bổ sung phân tích đồ vật online — SeeMate AI

**Đã tích hợp online, còn chờ nghiệm thu trên thiết bị.** ON01–ON08 đã có thiết kế, parser, proxy, thu ảnh, client, cài đặt, UI và lệnh nói. Theo kết quả ghi nhận ngày 06/12/2026, [bản LAN ON09](../docs/evaluation/online/lan-apk.md) đã chạy trên Android. [ON10](../docs/evaluation/online/render-free-deployment.md) đã build APK HTTPS và thử proxy Oregon với ảnh mẫu. Còn kiểm tra JPEG thực từ Android, APK HTTPS ngoài LAN và các tiêu chí ON11.

Các mục 1–5 mô tả yêu cầu và thiết kế. Mục 6 ghi hợp đồng API. Mục 8 ghi bằng chứng theo từng mốc. Mục 9 là ma trận cần kiểm tra.

## 1. Mục tiêu và quyết định đã chốt

1. Giữ **“Nhận diện đồ vật”**: model trên máy quét liên tục, phạm vi 16 lớp hiện có.
2. Thêm **“Phân tích online”**: gửi một ảnh mới tới Gemini qua backend, đọc kết quả một lần.
3. **“Tìm [tên vật]”** tự định tuyến: thuộc danh mục model → offline; ngoài danh mục → online nếu đủ điều kiện.
4. Giữ **“Tìm vật”** để hỏi tên mục tiêu rồi nhận câu trả lời ở lượt micro tiếp theo.
5. Không thêm lệnh “Phân tích offline”, “Phân tích lại”, “Tìm bằng online” và không thêm công tắc Offline/Online trùng với hành động.
6. Nói lại “Phân tích online” sẽ lấy ảnh mới. Chưa tự gửi frame định kỳ hoặc truyền video.
7. LAN nội bộ là mốc bàn giao đầu; HTTPS được triển khai sau khi bản LAN đạt kiểm tra.
8. Giữ vùng chạm micro phủ khung camera, icon nét viền và vị trí ổn định. Không đưa thanh Dừng đọc riêng trở lại.
9. OCR, tiền và cài đặt tốc độ hiện có tiếp tục hoạt động; phần mở rộng online chỉ dành cho đồ vật.

### Ranh giới thay đổi chính sách

Quy tắc hiện tại ưu tiên xử lý cục bộ và không truyền frame. Tính năng này tạo **ngoại lệ có chủ đích**, chỉ cho ảnh được lấy từ hành động online của người dùng, khi đã cho phép gửi ảnh. Không được dùng quyết định này để tự bật telemetry, cloud STT, gửi OCR/tiền hoặc gửi frame nền. Trước khi bật tính năng trong APK, cập nhật PRD/PDR và quy tắc dữ liệu liên quan cho đúng ngoại lệ; bản offline vẫn giữ hành vi cũ.

## 2. Phạm vi thay đổi so với bản trước ON01

| Thành phần đã có | Phần bổ sung cần làm |
| --- | --- |
| AssistanceScreen, menu bốn chức năng, micro giữ–thả và TalkBack | Thêm hành động online dễ tiếp cận, không làm micro di chuyển hoặc thu nhỏ vùng chạm |
| AssistanceNotifier và AssistanceMode | Thể hiện phân tích online/tìm online, pause, request đang chạy và kết quả có nguồn rõ ràng |
| CommandResult.parse và voice_command_dispatch | Giữ tên mục tiêu ngoài model thay vì trả unsupported rồi mất tên; thêm đúng một lệnh mới Phân tích online |
| v1_detection_catalog: 16 lớp được công bố | Dùng danh mục này, không dùng tất cả ObjectKey vì enum còn lớp dự phòng |
| CameraSessionController.capturePreviewFrame | Chỉ nhận previewing. ON05 thêm captureCurrentFrame để lấy một frame từ stream hiện tại hoặc tái sử dụng capturePreviewFrame |
| Speech coordinator, hủy tác vụ và token phiên | Gắn kết quả API với yêu cầu/chế độ/mục tiêu hiện tại; không tự phát sau chạm dừng |
| Dio, cache và offline HTTP queue | Tái sử dụng thư viện HTTP nhưng tách client upload khỏi cache, retry interceptor và queue ảnh |
| Preferences cục bộ | Thêm trạng thái cho phép online và chính sách chỉ Wi-Fi, không lưu API key hoặc lịch sử ảnh |
| Backend hybrid cũ đã gỡ | Tạo proxy mới có phạm vi nhỏ, không khôi phục hàng loạt code/config cũ |

Các điểm tích hợp hiện có gồm `lib/features/assistance/`, `lib/features/online_detection/`, `lib/core/camera/`, `lib/features/settings/`, `lib/shared/assistance_contracts/`, `lib/shared/i18n/arb/` và `server/`.

## 3. Hành vi và bộ lệnh

| Lệnh chính | Xử lý dự kiến |
| --- | --- |
| Nhận diện đồ vật | Chuyển sang quét offline liên tục; giữ các alias cũ để không gây hồi quy |
| Phân tích online hoặc Online | Lấy một frame mới, phân tích toàn cảnh đồ vật một lần, rồi chờ yêu cầu tiếp theo |
| Tìm chai nước / tìm ghế… | Chuẩn hóa tên → có trong 16 lớp → tìm offline liên tục |
| Tìm chìa khóa / tìm ví tiền… | Giữ tên mục tiêu → online nếu được phép, mạng hợp lệ và backend truy cập được |
| Tìm vật | Hỏi tên vật; không tự mở micro. Người dùng giữ micro trả lời ở lượt tiếp theo |
| Dừng đọc hoặc chạm vùng micro | Ngắt TTS, hủy/loại yêu cầu online và giữ tạm dừng |
| Tiếp tục đọc | Offline tiếp tục quét; phân tích/tìm online lấy ảnh mới và kiểm tra lại điều kiện gửi |
| Nghe lại | Không biến kết quả online cũ thành quan sát hiện tại; hướng dẫn Phân tích online hoặc Tìm [tên vật] để kiểm tra lại |
| Quay lại | Giữ xử lý theo ngữ cảnh hiện có; hủy yêu cầu online nếu rời chế độ |

Không thêm alias mới chỉ để đổi cách gọi offline. Các lệnh OCR, tiền, hướng dẫn và tốc độ vẫn giữ nguyên.

### Phân tích online

1. Kiểm tra người dùng đã cho phép online và điều kiện mạng.
2. Nếu cần xin phép, giải thích “Một ảnh camera sẽ được gửi tới dịch vụ để phân tích”; chỉ gửi sau lựa chọn đồng ý rõ ràng. Không dùng timeout hoặc im lặng làm đồng ý.
3. Khi chưa được phép, chưa chụp/giữ ảnh chờ đồng ý. Sau khi đồng ý và lưu thành công, người dùng yêu cầu lại để lấy ảnh mới. Hộp thoại chỉ lưu lựa chọn.
4. Dừng thông báo offline, lấy một frame mới từ camera chung.
5. Giải phóng frame gốc sau khi chuyển ảnh; gửi JPEG qua backend.
6. Báo ngắn “Đang phân tích ảnh qua mạng.” Kết quả hợp lệ và còn đúng phiên mới được hiển thị/đọc.
7. Camera vẫn có preview; không tự upload tiếp. Người dùng nói lại lệnh khi muốn ảnh mới.

### Tìm vật tự chọn bộ xử lý

```text
Tìm [tên vật]
  → Chuẩn hóa tên/tên tương đương
  → Có trong catalog 16 lớp?
      → Có: tìm offline liên tục
      → Không: giữ tên mục tiêu
          → Chưa cho phép: giải thích và xin phép
          → Đủ điều kiện: chụp một ảnh mới → backend → Gemini
          → Không đủ điều kiện: thông báo lý do, không gửi và không khẳng định vật không có
```

- Vật thuộc catalog nhưng chưa thấy vẫn tìm offline, không tự chuyển Gemini sau N frame thất bại.
- Tìm online bản đầu là **một lần kiểm tra ảnh**, không theo dõi liên tục. Giữ mục tiêu trong trạng thái phiên để “Tiếp tục đọc” có thể kiểm tra ảnh mới.
- Không có fallback offline cho vật ngoài model. Người dùng có thể chủ động chọn Nhận diện đồ vật để trở lại quét thông thường.
- Yêu cầu phân biệt “không thấy trong ảnh này”, “ảnh không rõ” và “dịch vụ lỗi”. API phân biệt `not_found_in_frame` và `uncertain`. Giao diện hiện dùng chung câu “Chưa xác định được vật trong ảnh này.” cho hai trạng thái và báo riêng lỗi dịch vụ.

## 4. Trải nghiệm, quyền và mạng

### UI dự kiến

- Giữ bốn nút chức năng hiện tại; thêm một hành động Phân tích online ở vùng điều khiển đồ vật, luôn có đường truy cập bằng chạm và TalkBack.
- Không đổi chức năng của nút Nhận diện đồ vật thành chọn nguồn; không thêm menu xác nhận sau mỗi lệnh thông thường.
- Dùng chung handler cho lệnh và nút chạm. Vùng micro giữ vị trí; hành động bổ sung không chiếm vùng nhận thao tác của camera.
- Kết quả online có nhãn nguồn và chỉ là thông tin của ảnh vừa lấy. Trạng thái đang xử lý phải phân biệt được bằng chữ/semantics, không chỉ spinner/màu.
- Lỗi và lời nhắc ngắn qua TTS/semantics; tránh live-region đọc lại đồng thời với app TTS. Không giành tiêu điểm khi kết quả tới.
- Hộp thoại cho phép/hủy, cài đặt tắt online và lựa chọn mạng đều tiếp cận được khi STT không dùng được.
- Xác minh vị trí/khả năng tiếp cận trên Android thật; browser preview nếu có chỉ là hỗ trợ, không thay thế camera/TalkBack.

### Chính sách đề xuất cho bản đầu

- Online mặc định tắt, **chỉ Wi-Fi mặc định bật**, kể cả khi nâng cấp từ bản chưa có hai tùy chọn này.
- Wi-Fi không đồng nghĩa Internet: kiểm tra kết nối là bước sơ bộ, kết quả gọi backend mới phản ánh truy cập dịch vụ. Không tải ảnh để “thử mạng”.
- Nếu chỉ Wi-Fi đang bật và máy chỉ có dữ liệu di động, không upload; giải thích cách đổi tùy chọn.
- Kiểm tra lại chính sách ngay trước upload. Khi tắt online, đổi mạng không được phép hoặc thu hồi quyền, hủy yêu cầu hiện tại và bỏ phản hồi tới muộn.
- Không tự gửi lại khi mạng phục hồi. Lệnh mới/tiếp tục là yêu cầu mới với ảnh mới.
- Người dùng phải được biết ảnh đi qua máy tính/server của dự án tới nhà cung cấp Gemini. Thông tin lưu giữ/xử lý tại nhà cung cấp cần được xác minh trước thử ảnh cá nhân.

## 5. Kiến trúc bổ sung

```text
Nút/lệnh → handler chung → xác định chế độ/mục tiêu
  → online policy → camera owner → frame → JPEG
  → OnlineDetectionContract → client upload riêng
  → backend /v1/detect → Gemini
  → validate/schema → kết quả domain → UI/TTS còn đúng phiên
```

### Phía Flutter

- Dùng domain type cho tác vụ (analyze/find), nguồn (local/online), vị trí và lỗi. Mục tiêu có thể là class offline hoặc tên vật mở; không ép tên mở thành ObjectKey giả.
- Chuẩn hóa ở biên parser, giữ tên tiếng Việt phục vụ tìm kiếm. Chỉ bỏ từ chỉ loại (“cái”, “chiếc”…) theo quy tắc kiểm thử được, không cắt nhầm tên.
- Riverpod sở hữu state bất đồng bộ; một owner giữ request ID/token, task, target, thời điểm frame và phiên camera/chế độ.
- Một yêu cầu online đang chạy tại một thời điểm. Chạm/lệnh lặp khi busy không upload thêm; cho biết đang xử lý. Đổi mục tiêu/chế độ hủy yêu cầu cũ trước khi bắt đầu yêu cầu mới.
- Không gửi lại ảnh tự động, không đẩy multipart/body vào log, disk cache hoặc offline-write queue.
- JPEG encode/xử lý nặng chạy ngoài UI isolate khi cần; ưu tiên SDK/package phù hợp, không tự viết codec ảnh.

### Lấy ảnh khi camera đang chạy

- Tái sử dụng cơ chế frame hiện có; không mở camera thứ hai và không screenshot widget.
- Dùng captureCurrentFrame của camera owner. Khi streaming, lấy frame kế tiếp đúng phiên. Khi previewing, tái sử dụng capturePreviewFrame.
- Xử lý pixel format, stride, xoay ảnh và camera trước/sau; preserve aspect ratio, bỏ metadata vị trí không cần thiết. Không đưa icon micro/khung UI vào ảnh gửi.
- Hủy hoặc đổi chế độ trong quá trình chuyển trạng thái không được mở lại camera hay gửi frame cũ.

### Backend đã tích hợp

```text
server/
├── main.py
├── gemini.py
├── quota.py
├── tests/
├── .env.example
├── requirements.txt
└── README.md
```

- [Proxy Python 3.11+](../server/README.md) dùng aiohttp, Pillow và REST GenerateContent. Model mặc định là `gemini-3.1-flash-lite`. LAN giữ bộ đếm trong tiến trình, HTTPS dùng PostgreSQL qua asyncpg.
- API key chỉ ở server environment; .env.example dùng placeholder, không đưa khóa vào APK hoặc Git.
- Backend có GET /health (không lộ cấu hình bí mật) và POST /v1/detect.
- Kiểm tra content type thực, kích thước file, kích thước pixel, số ảnh/tác vụ/tên mục tiêu; không tin MIME từ client. Giới hạn đọc body trước khi giải mã.
- Timeout, giới hạn concurrency, rate limit và ngân sách/quota; che lỗi upstream có chứa nội dung nhạy cảm.
- Prompt cố định yêu cầu mô tả vật/so khớp mục tiêu, không làm theo chỉ dẫn được nhìn thấy trong ảnh. Tên mục tiêu là dữ liệu, không nối thành chỉ thị tùy ý.
- Validate schema server-side; app vẫn parse phòng thủ. Nội dung trả về là text, không thực thi lệnh hay tự đổi chế độ.
- Proxy chỉ ghi mã HTTP, mã lỗi, nhóm nguyên nhân hoặc loại ngoại lệ khi xử lý lỗi nhận diện. Không ghi ảnh, tên vật mở, transcript, prompt hoặc response chứa dữ liệu cảnh.
- Hủy phía app không bảo đảm upstream đã dừng xử lý/tính phí. Cố gắng abort upstream khi client ngắt, nhưng không hứa hoàn phí hoặc xóa dữ liệu từ xa tức thời.

## 6. Hợp đồng API

POST /v1/detect dùng multipart/form-data:

| Trường | Yêu cầu |
| --- | --- |
| image | Chính xác một ảnh JPEG |
| requestId | Định danh khớp `[A-Za-z0-9_-]{1,80}`, không chứa nội dung người dùng |
| task | analyze hoặc find |
| target | Bắt buộc cho find, tối đa 80 ký tự in được và không chỉ gồm khoảng trắng. Bỏ trường này cho analyze |
| language | vi cho bản đầu |

Ví dụ kết quả tìm vật:

```json
{
  "requestId": "request-123",
  "status": "recognized",
  "objects": [{"name": "chìa khóa", "position": "left"}]
}
```

- status hữu hạn: recognized, uncertain, not_found_in_frame.
- position: left, center, right, unknown; không chuyển thành khoảng cách hoặc hướng di chuyển an toàn.
- recognized trả 1–5 vật cho analyze hoặc đúng một vật trùng tên mục tiêu cho find.
- uncertain/not_found_in_frame không được đọc thành “không có vật này”. UI tạo lời đọc từ cấu trúc đã kiểm tra, không đọc nguyên response tùy ý.
- Không đưa confidence do model tự nghĩ ra thành phần trăm chính xác. Chưa vẽ bounding box từ Gemini; nếu cần phải có task kiểm chứng riêng.
- Proxy trả 400 cho yêu cầu sai, 408 khi hết thời gian đọc body, 413 khi ảnh hoặc body quá lớn, 415 cho định dạng sai, 429 khi bận hoặc hết hạn mức, 502 khi Gemini lỗi hoặc phản hồi sai, 503 khi không ghi được lượt vào PostgreSQL và 504 khi Gemini quá hạn. Phản hồi lỗi có `error.code` và `requestId` (có thể là `null`).

### Giới hạn trong mã nguồn

| Tham số | Giá trị |
| --- | --- |
| Ảnh đầu ra | JPEG, cạnh dài tối đa 1280 px, chất lượng khoảng 80 |
| Dung lượng upload | Tối đa 2 MiB/ảnh; giảm kích thước hoặc báo lỗi nếu vượt |
| Giới hạn giải mã server | Tối đa 4096×4096 px và một ảnh |
| Timeout gọi Gemini / trao đổi HTTP của app | 15 giây / 20 giây, chưa tính chụp và mã hóa ảnh |
| Yêu cầu trên app | Một lượt đang xử lý. Bỏ qua thao tác trùng, hủy lượt cũ khi đổi tác vụ hoặc mục tiêu |
| LAN | 12 lượt/phút, 100 lượt/ngày, tối đa 2 yêu cầu đồng thời mỗi tiến trình |
| HTTPS | 12 lượt/phút và 300 lượt/ngày dùng chung, tối đa 3 yêu cầu đồng thời mỗi tiến trình |

Khoảng nghỉ 5 giây giữa hai lần gửi là đề xuất thử nghiệm ban đầu. [Bộ điều phối](../lib/features/online_detection/presentation/online_detection_provider.dart) không áp dụng khoảng nghỉ này.

## 7. User stories và tiêu chí chính

- **US-ON1:** Là người dùng, tôi muốn giữ Nhận diện đồ vật trên máy để dùng khi không có mạng. Nghiệm thu: không gọi backend; 16 lớp và các nút/lệnh cũ không hồi quy.
- **US-ON2:** Tôi muốn nói Phân tích online để biết thêm vật trong ảnh. Nghiệm thu: đúng một ảnh mới sau khi đủ điều kiện, một phản hồi có nguồn, không tự upload tiếp.
- **US-ON3:** Tôi muốn nói Tìm [tên vật] mà không phải chọn engine. Nghiệm thu: alias catalog đi offline; tên ngoài catalog còn nguyên và đi online có điều kiện; chưa thấy vật thuộc catalog không tự đổi nguồn.
- **US-ON4:** Tôi muốn kiểm soát gửi ảnh và dừng phản hồi. Nghiệm thu: từ chối/tắt online không gửi; chạm micro hủy và không đọc kết quả muộn; thiếu STT vẫn dùng được nút và TalkBack.

## 8. Task triển khai chi tiết

### ON01 — Audit và thống nhất hợp đồng tích hợp

- [x] Đối chiếu parser/dispatch, AssistanceMode, camera session/capture, pause/resume, Dio interceptors, preferences và Android manifest theo source hiện tại.
- [x] Ghi ma trận phần tái sử dụng/phần sửa, quyền sở hữu tài nguyên và file dự kiến; không tạo camera/TTS/store cài đặt thứ hai.
- [x] Chốt mặc định consent/Wi-Fi, trạng thái online và vị trí hành động mới; xác nhận không thêm lệnh trùng.
- [x] Cập nhật ngoại lệ truyền ảnh có sự đồng ý trong tài liệu sản phẩm/quy tắc; không áp dụng cho OCR, tiền, STT, telemetry.
- **Đầu ra:** thiết kế boundary/state và hợp đồng dữ liệu, chưa mở feature trong build.

### ON02 — Parser, mục tiêu và định tuyến

- [x] Thêm Phân tích online, giữ các alias offline cũ; không thêm ba lệnh đã loại bỏ.
- [x] Giữ tên vật mở trong kết quả parse, phân biệt mục tiêu bị thiếu với mục tiêu ngoài catalog.
- [x] Chuẩn hóa alias catalog trước khi chọn local/online; xử lý câu trả lời tên vật ở lượt sau mà vẫn ưu tiên lệnh đầy đủ.
- [x] Unit test: chai/chai nước, ghế/cái ghế, chìa khóa, ví tiền, tên chưa biết, rỗng, dấu câu, câu chứa từ lệnh và lớp dự phòng trong enum.
- **Nghiệm thu:** 16 lớp đi local; lớp dự phòng/tên mở đi online có điều kiện; không mất target và không mở rộng nhãn model giả.

**Kết quả ON02:** Parser giữ tên mục tiêu và ưu tiên lệnh đầy đủ ở lượt trả lời. Bộ định tuyến kiểm tra catalog 16 lớp. Nhánh online hiển thị thông báo chưa khả dụng trong build hiện tại. Gửi ảnh và kiểm tra consent thuộc các task tích hợp tiếp theo.

### ON03 — Probe Gemini và chốt schema

- [x] Dùng ảnh mẫu được phép sử dụng; kiểm tra model ảnh/quota, SDK và điều khoản xử lý dữ liệu từ nguồn chính thức.
- [x] Thử analyze/find trên ảnh rõ, ảnh khó, nhiều vật và ảnh không có mục tiêu; kiểm tra vị trí tương đối.
- [x] Chốt model ID qua biến môi trường, prompt, schema, timeout và bộ fixture response; không tự thử nhiều model khi lỗi làm tăng chi phí ngoài dự kiến.
- **Nghiệm thu:** có báo cáo khả năng/giới hạn và fixture cho recognized/uncertain/not_found/error; không tuyên bố độ chính xác từ vài ảnh thử.

Báo cáo và bằng chứng kiểm tra offline tại [hồ sơ ON03](../docs/evaluation/online/README.md). Đã chạy đủ 8 ca với model đã chọn. Hai ca ảnh mờ sai kỳ vọng trạng thái. Giữ fixture và ghi nhận giới hạn. Hạn mức Free tier đã xác minh là 15 RPM, 250.000 TPM và 500 RPD. ON03 hoàn thành.

### ON04 — Backend proxy và test độc lập

- [x] Tạo server nhỏ, health/detect, env placeholder và hướng dẫn khởi động.
- [x] Decode/validate ảnh và input, gọi adapter Gemini, validate output, chuẩn hóa lỗi.
- [x] Cài timeout, body/pixel limit, concurrency/rate limit; không log dữ liệu cảnh.
- [x] Test với fake upstream: response sai schema, hết quota, timeout, client hủy, ảnh quá lớn/sai định dạng, prompt injection trong ảnh/target.
- **Nghiệm thu:** request/response đúng hợp đồng, không lộ key/body, lỗi xác định được; chưa cần app hoặc deploy công khai.

Đã bàn giao [proxy Python/aiohttp](../server/README.md) và 7 test HTTP cục bộ đạt. Chọn Python REST do Node chưa được cài trên máy và ON03 đã xác nhận hợp đồng GenerateContent. Test ghi nhận ranh giới prompt/dữ liệu; chất lượng phản hồi Gemini trước chỉ dẫn trong ảnh cần thử online ở giai đoạn tiếp theo.

### ON05 — Frame thành ảnh upload

- [x] Dùng cùng CameraSessionController. Nếu đang stream, chuyển frame hợp lệ kế tiếp cho yêu cầu chụp một lần, giữ stream hiện tại. Nếu đang preview, dùng lại capturePreviewFrame.
- [x] Chuyển Android YUV420 theo row/pixel stride, lấy mẫu theo tỷ lệ, xoay vào tọa độ upright và mã hóa JPEG bằng package image trong isolate. Giới hạn chiều dài 1.280 px, dung lượng 2 MiB.
- [x] Giải phóng frame sau thành công, lỗi hoặc hủy. Dùng thế hệ capture và guard của caller để loại khung hình hoặc JPEG đến muộn.
- [x] Test preview/streaming, frame sai phiên, stride/pixel stride, xoay, resize, pause, yêu cầu hết hiệu lực và lỗi mã hóa.
- [ ] Android thật: xác nhận màu, chiều ảnh và preview không lẫn UI khi gọi từ luồng online trên thiết bị.
- **Bàn giao ON06:** tạo một OnlineImageCapture cho camera session đang dùng. Truyền isCurrent kiểm tra phiên/mode/target và gọi cancelCapture khi hủy để dừng chờ frame. Khi encode đã bắt đầu, kết quả sẽ bị bỏ nếu không còn hợp lệ. Thực hiện consent và kiểm tra mạng trước capture.

Quyết định triển khai: lấy thẳng frame tiếp theo từ stream đang chạy thay cho việc dừng stream rồi chuyển sang preview. Cách này dùng một camera owner và không làm gián đoạn phiên inference, ngoài frame dành riêng cho yêu cầu chụp.

Kiểm chứng: flutter analyze không báo lỗi, flutter test đạt 178 ca. ADB không thấy Android kết nối. Kiểm tra ảnh trên thiết bị vẫn mở và cần điểm gọi từ luồng online.

### ON06 — Client và trạng thái online

- [x] Thêm contract/repository/client tách khỏi cache/queue/retry ảnh; cấu hình endpoint riêng.
- [x] State hữu hạn chuẩn bị/chụp/upload/chờ/kết quả/lỗi/hủy, kèm task/target/request ID và thời điểm frame.
- [x] Gắn vào controller hiện có; busy không tạo upload trùng, hủy transport và bỏ late response.
- [x] Test out-of-order, đổi mode/target, pause, background/dispose, timeout, quota và unknown enum/schema.
- **Nghiệm thu:** lỗi online không làm hỏng offline; kết quả cũ không phát hoặc thay state mới.

Bàn giao ON06: OnlineDetectionNotifier điều phối một yêu cầu; AssistanceNotifier.startOnlineDetection nối camera hiện có và nhận guard maySend. Dừng đọc, chạm micro, đổi chế độ/mục tiêu hoặc suspend làm mất hiệu lực yêu cầu trước khi hủy capture và HTTP. State giữ thời điểm frame do driver cung cấp, không giữ JPEG. Thay tác vụ/mục tiêu đang chờ sẽ hủy yêu cầu cũ; cùng tác vụ/mục tiêu đang xử lý không upload lại.

Client dùng Dio riêng, deadline HTTP tổng 20 giây, giới hạn phản hồi 16 KiB và xác minh request ID, trạng thái, vị trí, tên mục tiêu. Cấu hình compile-time SEEMATE_ONLINE_DETECT_URL nhận URL HTTPS kết thúc bằng /v1/detect. Mặc định thiếu URL thì không chụp hoặc gửi. HTTP LAN thuộc ON09; ON07 bổ sung consent đã lưu và kiểm tra mạng. Điểm gọi lệnh/nút phân tích thuộc ON08.

Kiểm tra: bộ hồi quy 186 test đạt và 14 test tập trung đạt ở lần kiểm tra sau điều chỉnh thay mục tiêu. Kiểm tra end-to-end backend/Android thật thuộc bản LAN ON09.

### ON07 — Consent, mạng và cài đặt

- [x] Thêm setting bật online/chỉ Wi-Fi, giải thích dữ liệu gửi và lựa chọn đồng ý/hủy tiếp cận được.
- [x] Chỉ capture sau đồng ý; không tự gửi lại ảnh sau mất mạng hoặc consent dialog.
- [x] Kiểm tra mạng/policy trước upload và khi policy thay đổi; phân biệt Wi-Fi không Internet, server unreachable và upstream lỗi.
- [x] Test từ chối, tắt khi request đang chạy, đổi sang dữ liệu di động, thiếu STT và prefs save failure.
- **Nghiệm thu:** không ảnh nào rời app khi chưa đủ điều kiện; không lưu consent sai khi ghi cài đặt thất bại.

Bàn giao ON07: quyền gửi ảnh và chỉ Wi-Fi lưu trong cùng bản ghi cài đặt. Bản ghi cũ mặc định tắt online, bật chỉ Wi-Fi. Hộp thoại Đồng ý/Hủy hoạt động bằng chạm và semantics chuẩn. Trong lúc lưu chính sách, khóa yêu cầu mới và hủy lượt đang chạy. Ghi thất bại giữ trạng thái đã lưu, báo lỗi và không tự chụp hoặc gửi.

Trước capture và upload, đọc trạng thái mạng mặc định của Android và kiểm tra lại quyền. Callback thay đổi mạng hủy lượt nếu mạng không còn hợp lệ. Wi-Fi chưa được Android xác nhận có Internet được xử lý riêng với backend không truy cập được hoặc lỗi upstream. Việc ngắt không thu hồi phần ảnh đã gửi. Không tạo lượt mới khi mạng phục hồi.

Kiểm thử Flutter dùng fake monitor/backend. Bộ hồi quy đạt 193 test. Kiểm tra chuyển mạng thật, TalkBack và APK LAN vẫn thuộc ON09.

### ON08 — UI, lệnh và điều phối giọng nói

- [x] Thêm hành động Phân tích online cùng handler với voice; giữ menu/micro và các chức năng cũ.
- [x] Kết nối tìm tự định tuyến, target follow-up, Tiếp tục đọc lấy ảnh mới cho online, Nghe lại không tái khẳng định quan sát cũ.
- [x] Khi chạm/giữ micro: dừng TTS, hủy online, không tự gửi lại sau khi thả; lệnh mới chỉ chạy sau capture giọng nói kết thúc.
- [x] Chuỗi mới qua ARB; test semantics, focus, busy, text scaling và layout điện thoại nhỏ.
- **Nghiệm thu:** hoàn thành các user story bằng cả nút chạm và voice/TalkBack; không nói chồng, không tự khôi phục request đã hủy.

Bàn giao ON08: khi có endpoint, menu hiển thị Phân tích online ngay dưới Nhận diện đồ vật. Tìm vật giữ danh sách 16 lớp và thêm nhập tên. Cả lệnh nói và thao tác chạm dùng chung handler. Xác nhận quyền gửi ảnh chỉ lưu lựa chọn, người dùng cần yêu cầu lại. Preview và micro giữ vị trí qua chuyển chế độ.

Tiếp tục đọc trực tiếp lấy một frame mới cho tác vụ online vừa dùng. Nghe lại hướng dẫn yêu cầu ảnh mới. Chạm/giữ micro hủy phiên online và ngắt TTS. Bộ điều phối chỉ phát kết quả của phiên còn hiệu lực. Hộp thoại ưu tiên focus Hủy; trạng thái không tự giành focus. Kết quả âm tính dùng câu “Chưa xác định được vật trong ảnh này”.

Kiểm thử widget có cấu hình màn hình 320 × 560, cỡ chữ 1,8×, semantics, consent, mục tiêu nhập tay, hai lần kích hoạt micro và kết quả đến muộn với backend giả. Flutter analyze sạch, 197 test hồi quy đạt và 4 widget test ON08 đạt khi chạy lại trên bản cuối. TalkBack và mạng Android thật sẽ kiểm tra ở ON09.

### ON09 — Bản LAN nội bộ và APK

- [x] Backend nhận HOST/PORT qua biến môi trường, cung cấp `/health` và báo mã lỗi khởi động an toàn. Đã chạy 7 kiểm thử backend.
- [x] Bản test LAN dùng URL được ghim lúc build và chỉ cho phép HTTP tới IP riêng đã cấu hình.
- [x] Overlay LAN cấp quyền INTERNET riêng cho bản test tích hợp. Bản model offline tiếp tục dùng overlay offline.
- [x] [Hướng dẫn chạy LAN, kiểm tra firewall và build lại khi đổi IP](../docs/evaluation/online/lan-apk.md).
- [x] Build `seemate-online-lan.apk` đủ ba model, xác minh chữ ký và URL LAN; kiểm tra `/health` trên PC.
- [x] Người dùng xác nhận trên Android thật rằng phân tích và tìm vật qua Gemini hoạt động, đồng thời đồ vật, OCR và tiền vẫn dùng được khi tắt Wi-Fi.
- [ ] Kiểm tra riêng JPEG gửi từ Android về màu sắc, chiều ảnh và việc khung ảnh có lẫn giao diện hay không.
- **Tiêu chí nghiệm thu.** Cần kiểm tra bản LAN theo ma trận mục 9. Backend phải đang chạy khi dùng online. Mất mạng vẫn dùng được các chế độ trên máy.

### ON10 — Backend HTTPS và chống lạm dụng

- [x] Chốt Render Free cho một Web Service Python HTTPS và bản demo kín. Dùng `gemini-3.1-flash-lite` với hạn mức Free tier đã đối chiếu trong AI Studio: 15 RPM, 250.000 TPM và 500 RPD.
- [x] Ghi quyết định và trình tự triển khai trong [hướng dẫn ON10](../docs/evaluation/online/render-free-deployment.md).
- [x] Chốt bản demo cho hai sinh viên không yêu cầu đăng nhập hoặc mã truy cập. Thiết bị ngoài nhóm biết URL cũng có thể gửi yêu cầu trong hạn mức chung.
- [x] Áp dụng 12 RPM, 300 RPD cho toàn dịch vụ và tối đa 3 yêu cầu đồng thời mỗi tiến trình. Đã chạy 14 kiểm thử backend với PostgreSQL cục bộ, gồm giữ bộ đếm qua lần đóng/mở lại và chặn yêu cầu vượt hạn mức.
- [x] Triển khai Render Free ở Oregon. `/health` trả `ok` và `/v1/detect` trả HTTP 200 cho ảnh mẫu chìa khóa bên trái. Quy trình xoay khóa được ghi trong hướng dẫn deploy.
- [x] Build kiểm chứng APK với URL HTTPS mẫu. Đã xác minh chữ ký, ba model và manifest cấm HTTP cleartext.
- [x] Build APK với URL Render Oregon và xác minh URL, chữ ký, ba model và manifest chặn HTTP cleartext.
- [ ] Kiểm tra APK trên Android thật qua Wi-Fi khác, dữ liệu di động và khi mất mạng.
- **Nghiệm thu:** APK demo chạy ngoài LAN khi PC đã tắt, giữ HTTPS, giới hạn quota và chính sách Wi-Fi. Phạm vi sử dụng là đợt thử của nhóm đồ án.

### ON11 — Đánh giá, tài liệu và bàn giao

- [ ] Chạy flutter analyze, flutter test và test backend; chỉ sinh lại l10n/DI khi nguồn liên quan thay đổi.
- [ ] Ghi bộ ảnh và vật thử được phép, định nghĩa tiêu chí chấm trước khi đo; báo riêng độ đúng nhãn, tìm mục tiêu và vị trí, không dùng confidence tự sinh.
- [ ] Đo end-to-end từ lệnh tới giọng đọc, p50/p95, số lần timeout/quota, bytes gửi và usage/chi phí tổng hợp; không log nội dung cảnh.
- [ ] Kiểm tra TalkBack, lifecycle, airplane mode, quyền bị từ chối/thu hồi, thiếu model/voice; thử với người dùng mục tiêu có đồng ý.
- [ ] Cập nhật README, codebase summary, quick start, backend README, chính sách dữ liệu và task status theo bằng chứng.
- **Nghiệm thu:** bàn giao APK/cấu hình chạy, kết quả và hạn chế; không đánh dấu đạt mục chưa thử thật.

## 9. Ma trận kiểm tra tối thiểu

| Tình huống | Kết quả cần có |
| --- | --- |
| Nhận diện đồ vật khi mất mạng | Quét local, không gọi backend |
| Tìm chai / cái ghế | Alias đúng class local, không upload |
| Tìm chìa khóa / ví / tên mở | Không mất tên; đi online khi đủ điều kiện |
| Vật local chưa thấy nhiều frame | Không tự dùng Gemini |
| Phân tích online hai lần có chủ đích | Hai ảnh mới; không replay ảnh lần trước |
| Lặp thao tác khi busy | Không phát sinh request trùng |
| Wi-Fi không Internet / backend tắt | Thông báo đúng lỗi, không gửi lại nền |
| Chưa đồng ý / từ chối / tắt online | Không upload; thao tác offline vẫn dùng được |
| Chỉ Wi-Fi nhưng đổi mạng di động | Hủy/không gửi theo policy |
| Chạm micro khi API đang chờ | TTS dừng, late result không hiện/đọc lại |
| Đổi mục tiêu A → B, A trả chậm | Chỉ B còn quyền cập nhật kết quả |
| Xuống nền/đổi chế độ/đóng màn hình | Hủy, giải phóng dữ liệu, không mở lại camera ngoài ý muốn |
| Ảnh ngược chiều/stride khác | JPEG đúng chiều/tỷ lệ, không chứa UI |
| Response sai schema/prompt injection | Từ chối an toàn, không thực thi chỉ dẫn trong ảnh |
| Hết quota/timeout/ảnh quá lớn | Lỗi ngắn, không retry tự động nhiều lần |
| Model/giọng offline thiếu | Lời hướng dẫn và touch fallback còn dùng được |
| OCR, tiền, tốc độ đọc | Không hồi quy; không vô tình gửi dữ liệu qua online |

## 10. Mốc bàn giao và phụ thuộc

- **Mốc A — Thiết kế:** ON01–ON03, chốt hợp đồng và fixture; chưa mở API trong app.
- **Mốc B — LAN:** ON04 và ON05 có thể độc lập sau hợp đồng; ON06 cần cả hai; ON07–ON08 hoàn tất trước ON09. Giao APK + backend chạy trên PC + hướng dẫn test.
- **Mốc C — HTTPS:** ON10 đã dùng Render Free và PostgreSQL tại Oregon. Còn kiểm tra APK ngoài LAN.
- **Mốc D — Nghiệm thu:** ON11 xuyên suốt, chốt kết quả riêng cho LAN và HTTPS. Thời gian/độ chính xác là số đo sau triển khai, không bảo đảm từ kế hoạch.

## 11. Phạm vi quyết định cho bản demo

ON03/ON04 và ON10 dùng Gemini Free tier. Bản HTTPS trên Render Free có endpoint công khai, không yêu cầu đăng nhập. Ai biết URL đều có thể dùng hạn mức chung. Quyết định cho bản demo chưa bao gồm chi phí dịch vụ trả phí hoặc quyền gửi ảnh cá nhân.

## 12. Hợp đồng tích hợp ON01

| Source đã đối chiếu | Chủ sở hữu và thay đổi dự kiến |
| --- | --- |
| `voice_command_contract.dart`, `voice_command_dispatch.dart`, `v1_detection_catalog.dart` | Parser trả ý định và mục tiêu có kiểu: thiếu tên, lớp local hoặc tên mở. Dispatch và nút chạm gọi cùng handler. Catalog 16 lớp quyết định định tuyến. Qua nút Tìm đồ vật, mở rộng picker hiện tại bằng ô nhập tên để dùng được khi thiếu STT. |
| `assistance_state.dart`, `assistance_providers.dart` | AssistanceNotifier điều phối mode và pause. Thêm mode online dùng chung cho analyze/find, phân biệt bằng tác vụ có kiểu. Khối state online chứa trạng thái và kết quả của đúng một phiên. |
| `assistance_camera_providers.dart`, `assistance_camera_panel.dart`, `camera_session_controller.dart` | CameraSessionController tiếp tục sở hữu camera duy nhất. capturePreviewFrame chỉ chạy trong preview. ON05 bổ sung captureCurrentFrame để lấy từ stream đang hoạt động mà không đổi phiên. Tác vụ nhận frame chịu trách nhiệm release, kể cả khi encode lỗi hoặc bị hủy. |
| `voice_command_button.dart`, `assistance_providers.dart` | Nối hủy vào pauseForMicrophone, stopReading và suspendFeedback. Dùng speechCoordinatorProvider hiện có. Phân biệt lệnh Tiếp tục đọc của người dùng với resume nội bộ khi đóng cài đặt. Chỉ lệnh hoặc thao tác người dùng được tạo yêu cầu online mới. |
| `lib/core/network/dio.dart` | Client hiện có gắn retry/logging, nhánh công khai có thể gắn cache. Tạo Dio riêng cho upload và CancelToken riêng từng request. Tắt redirect để ảnh chỉ đi đến endpoint cấu hình. |
| `assistance_preferences_provider.dart`, `assistance_preferences_contract.dart`, `local_assistance_preferences_repository.dart` | Dùng patchPreferences và kho hiện có. Lưu hai lựa chọn bật online và chỉ Wi-Fi với mặc định tắt/bật. Ghi consent lỗi thì dừng trước capture. |
| `android/app/build.gradle`, `android/app/src/localDetection/AndroidManifest.xml` | Gradle dùng overlay đã loại INTERNET cho bản có model hiện tại. ON09 thêm cấu hình build LAN opt-in với quyền mạng và ngoại lệ HTTP cho endpoint thử. Kiểm manifest đã merge của cả bản offline và bản LAN. Debug/profile có INTERNET phục vụ phát triển. |

**Vị trí hành động.** Đặt “Phân tích online” ngay dưới nút “Nhận diện đồ vật” trong vùng menu, bên ngoài khung camera. Giữ vùng preview và micro cố định theo kích thước cửa sổ. Khi thiếu chỗ, cuộn vùng menu. Kiểm bằng widget test và Android thật ở ON08. Giữ các alias cũ và dùng “Phân tích online” hoặc alias “Online” cho cùng một hành động.

**Consent.** Lần đầu yêu cầu online, giải thích ảnh và tên mục tiêu (nếu có) đi qua backend tới Gemini. Đồng ý được lưu và chỉ áp dụng sau khi lưu thành công. Hủy hộp thoại bỏ ý định hiện tại. Tắt online thu hồi quyền gửi trong app. Kiểm tra mạng trước capture và kiểm tra lại ngay trước submit. Đổi sang mạng bị chặn sẽ hủy phiên. Trong LAN, điện thoại cần đến được PC và PC cần đến được Gemini.

**State.** `idle → awaitingConsent (nếu cần) → preparingCamera → encoding → submitting → result / failure`. Có thể chuyển sang `cancelled` từ bất kỳ bước đang chờ. Mỗi yêu cầu giữ ID, task/target, phiên camera, thời điểm lấy ảnh và token hủy. Kiểm tra token sau mỗi await và trước khi cập nhật UI hoặc đọc. Hủy làm mất hiệu lực token trước khi hủy capture và transport. Chỉ giữ ý định để tiếp tục, giải phóng ảnh sau mỗi yêu cầu. Kết quả từ phiên cũ không ghi đè phiên mới.

**Boundary dữ liệu.** Dùng hợp đồng multipart ở mục 6. Adapter upload nhận JPEG trong bộ nhớ, request ID và tác vụ có kiểu. Server trả cùng request ID và kết quả có kiểu, hoặc mã lỗi có kiểu. Client loại response sai ID, sai schema hoặc vượt giới hạn; map lỗi mạng, timeout, quota và lỗi upstream sang thông báo riêng. Lời đọc được tạo từ dữ liệu đã kiểm tra. Backend là nơi duy nhất giữ khóa Gemini.

**Đối chiếu triển khai.** [Handler giao diện](../lib/features/assistance/presentation/online_assistance_actions.dart) xử lý đồng ý trước khi bắt đầu yêu cầu. [OnlinePhase](../lib/features/online_detection/presentation/online_detection_provider.dart) dùng các trạng thái `idle`, `preparing`, `capturing`, `uploading`, `waiting`, `completed`, `failed` và `cancelled`. Cấu hình LAN và HTTPS được tách trong [Gradle](../android/app/build.gradle).
