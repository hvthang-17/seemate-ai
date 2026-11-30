# Đề xuất và kế hoạch: Nhận diện mệnh giá tiền Việt Nam

Trạng thái 2026-11-30: đang thực hiện M02–M07 ở mức audit/domain/adapter và spike Android; chưa có chế độ người dùng hoàn chỉnh, chưa nghiệm thu chất lượng. Model đã chọn: YOLO26 Vietnamese Money.
Nguồn yêu cầu: người dùng chốt một tờ/lượt, 9 mệnh giá, camera tự quét và đọc liên tục.
Tài liệu này bổ sung kế hoạch cho [PRD chính](prd-seemate-ai.md), chưa thay thế tiêu chí nghiệm thu của các chức năng hiện tại.

## 1. Mục tiêu và phạm vi

Giúp người khiếm thị/thị lực thấp xác định mệnh giá một tờ tiền Việt qua camera,
nghe phản hồi tiếng Việt mà không cần chụp hoặc đọc màn hình. Xử lý tại thiết bị,
model đóng gói trong APK, không API/backend/Wi-Fi. Không lưu ảnh, số sê-ri hay lịch sử.

Chín mệnh giá mục tiêu: 1.000, 2.000, 5.000, 10.000, 20.000, 50.000, 100.000,
200.000 và 500.000 đồng. Hỗ trợ hai mặt theo kết quả đánh giá model; không mặc
nhiên suy ra model đã hỗ trợ mọi mặt hoặc mọi mẫu phát hành.

Ngoài phạm vi: tiền xu, ngoại tệ, 100/200/500 đồng, nhiều tờ/cộng tổng, đếm tiền
qua video, lưu giao dịch và kiểm tra thật/giả. Kết quả mệnh giá không chứng minh
tờ tiền là thật; ảnh chụp hoặc bản in của tờ tiền có thể gây kết quả tương tự.

## 2. Luồng sử dụng

1. Home có hành động Nhận diện tiền; lệnh nói tương đương Nhận diện tiền/Đọc mệnh giá.
2. Kiểm tra model/quyền camera, mở camera sau. TTS hướng dẫn một lần:
   “Đưa một tờ tiền vào trước camera, giữ tờ tiền phẳng và máy ổn định.”
3. Camera quét liên tục, xử lý tối đa một frame tại một thời điểm, bỏ frame dư.
4. Chỉ phát “Nhận diện được: năm mươi nghìn đồng” khi một tờ có kết quả đủ điều kiện,
   ổn định qua nhiều quan sát; hiển thị mệnh giá và bounding box cho người có thị lực thấp.
5. Không có tờ/ảnh không rõ: sau khoảng chờ mới hướng dẫn ngắn, không lặp mỗi frame.
   Không suy đoán ảnh tối/mờ nếu chưa có phép đo tương ứng.
6. Nếu phát hiện nhiều tờ: “Hãy đưa từng tờ tiền vào camera”; không chọn tờ lớn nhất
   và không tự cộng tổng. Model vẫn có thể bỏ sót tờ bị che; không cam kết phát hiện đủ.
7. Dừng đọc giữ nút luôn truy cập được, dừng TTS và tạm ngừng thông báo tự động.
   Nút Tiếp tục đọc khôi phục; camera có thể tiếp tục preview. Quay lại đóng tài nguyên.
8. Background/đổi chế độ hủy kết quả cũ và dừng camera/inference/TTS theo chủ sở hữu.
   Trở lại ứng dụng kiểm tra quyền rồi bắt đầu phiên mới, không đọc lại kết quả cũ.

Quét liên tục không có nghĩa đọc liên tục: cùng mệnh giá chỉ đọc một lần trong
một đợt hiện diện. Cho phép đọc lại chủ động; tái thông báo sau khi tờ rời khung
đủ lâu rồi xuất hiện trở lại. Hai tờ cùng mệnh giá lần lượt không thể phân biệt
chắc chắn nếu không có khoảng rời khung; đây không phải cơ chế đếm tiền.

## 3. Model đã chọn và điểm kiểm chứng

Model đã chọn: [DangKhoa09/yolo26-vietnamese-money](https://huggingface.co/DangKhoa09/yolo26-vietnamese-money/tree/main).
Trang Files ghi có `best.pt` và `best.onnx`; model card khai báo MIT.
Người dùng đã chọn model này ngày 2026-11-30; việc lựa chọn không đồng nghĩa đã
kiểm định hoặc cho phép phân phối. Ưu tiên `best.onnx` để đánh giá Android;
`best.pt` dùng làm đối chiếu hoặc nguồn export nếu cần. Không dùng yolo26n.pt nền thay weights
đã fine-tune tiền. Cần đọc metadata/class ID từ đúng artifact, không tự sắp nhãn
theo giá trị tăng dần, kiểm tra cả hai mặt và cả chín mệnh giá bằng ảnh độc lập.

Rà soát riêng giấy phép weights, dữ liệu và framework. Nhãn MIT trên model card
không tự giải quyết nghĩa vụ của Ultralytics; xem [hướng dẫn tác giả](https://www.ultralytics.com/license).
Chốt quyền sử dụng trước khi đóng gói/phân phối. Nếu không rõ, ghi blocker và xin quyền hoặc đề xuất thay đổi để người dùng chốt; không tự mở rộng sang huấn luyện mới khi người dùng yêu cầu model có sẵn.

Ưu tiên chạy artifact `best.onnx` sẵn để đánh giá tính khả thi; chọn runtime Android
ONNX Runtime hoặc LiteRT theo compatibility, tốc độ, dung lượng và giấy phép.
Đối chiếu package/runtime còn duy trì tại thời điểm triển khai. Không ép vào
MediaPipe ObjectDetector hiện tại: YOLO có tensor/metadata/hậu xử lý khác.
Nếu chuyển LiteRT, ghim exporter/runtime và kiểm tra tensor thực tế. Không giả
định layout hoặc NMS từ tên YOLO. [Tài liệu export](https://docs.ultralytics.com/integrations/tflite/).
Việc chuyển đổi/quantize cần đối chiếu lại chất lượng trước/sau; chưa cam kết INT8.

Gate G0: tải được artifact + checksum/revision + giấy phép rõ + mapping9 lớp đúng.
Gate G1: inference đúng trên Android mục tiêu, đủ hai mặt, đạt pilot về sai mệnh giá
và độ trễ. Không đạt gate thì báo cáo giới hạn và phương án để người dùng quyết định trước khi làm UI đầy đủ.

## 4. Thiết kế kỹ thuật đề xuất

Tách feature banknote_recognition/{data,domain,presentation}; không thêm mệnh giá
vào enum ObjectKey 16 lớp. Dùng enum BanknoteDenomination có giá trị VND và key
localization; class ID wire được parse tại adapter theo manifest model.

- BanknoteRecognizerContract: nhận CameraFrame và token phiên, trả typed result.
- Kết quả: noNote, stabilizing, recognized, multipleNotes; failure riêng cho
  missingModel, initialization, inference, unsupportedInput. Không dùng chuỗi lỗi để điều khiển.
- BanknoteRecognitionNotifier: phiên, kết quả, trạng thái phát âm, pause/resume,
  chống lặp. GetIt/provider cung cấp adapter; Riverpod sở hữu state và tài nguyên.
- Adapter native/package: YUV stride, xoay, resize/letterbox, normalize đúng
  metadata; tensor decode, NMS nếu cần, chuyển box về ảnh gốc chuẩn hóa.
- Chỉ model của chế độ hoạt động inference. Tái dùng camera session và speech
  coordinator hiện tại; không tạo camera thứ hai hoặc kênh TTS song song.
- ARB vi/en cho mọi chuỗi; vùng chạm >=48dp, TalkBack, text scaling, SafeArea.
- Model manifest: nguồn/revision, SHA256, runtime, input/output, class mapping,
  giấy phép, preprocessing/postprocessing, config và giới hạn đã đo.

Cấu hình pilot, chưa phải bảo đảm: lấy mẫu 3–5 frame/giây nếu thiết bị đáp ứng;
3 quan sát đồng thuận trong cửa sổ 1–2 giây; ngưỡng score được hiệu chỉnh theo
validation, không mặc định score0.9 có nghĩa chính xác90%. Reset khi đổi mệnh giá,
đổi phiên/xoay ảnh hoặc mất theo dõi. Không tăng confidence bằng phép cộng tùy ý.

## 5. User stories và acceptance criteria

### US-M01 — Bắt đầu nhận diện không cần nhìn
Là người khiếm thị, tôi muốn mở chế độ bằng chạm hoặc nói để đọc mệnh giá độc lập.
- Given model sẵn và quyền hợp lệ, When chọn Nhận diện tiền, Then camera mở và
  chỉ recognizer tiền xử lý frame, điều khiển có nhãn TalkBack.
- Given quyền bị từ chối/model thiếu, When mở chế độ, Then có hướng dẫn truy cập
  được và không thông báo mệnh giá; chế độ khác vẫn dùng được.

### US-M02 — Nghe mệnh giá ổn định
Là người dùng, tôi muốn nghe mệnh giá của một tờ để phân biệt các tờ tiền.
- Given một tờ thuộc lớp hỗ trợ, When kết quả qua ngưỡng và điều kiện ổn định,
  Then đọc đúng tên tiếng Việt và hiển thị cùng mệnh giá.
- Given nhiều tờ được phát hiện hoặc kết quả không ổn định, Then không đọc một
  mệnh giá như kết luận; hướng dẫn đưa từng tờ/điều chỉnh khung hình.
- Given vật không phải tiền, Then không ép nhãn lớp gần nhất thành mệnh giá.

### US-M03 — Kiểm soát giọng đọc
Là người dùng, tôi muốn dừng, tiếp tục và nghe lại để kiểm soát phản hồi.
- Given đang đọc, When bấm/nói Dừng đọc, Then ngắt TTS và chặn lượt phát cũ;
  không tự đọc tiếp cho đến thao tác Tiếp tục hoặc phiên quét mới.
- Given cùng tờ vẫn trong khung, Then không nhắc lại theo mỗi frame.
- Given kết quả chưa có/đã hết hiệu lực, When Nghe lại, Then không đọc mệnh giá cũ.

### US-M04 — Hoạt động offline và vòng đời an toàn
Là người dùng, tôi muốn nhận diện khi không có Internet và sau khi chuyển ứng dụng.
- Given airplane mode và tài nguyên đã cài, Then camera/model hoạt động tại máy;
  nếu thiếu giọng Việt offline, vẫn hiển thị kết quả và hướng dẫn cài giọng.
- Given đang inference, When đổi chế độ/background, Then kết quả đến muộn không
  hiển thị/phát âm và tài nguyên được dừng; resume kiểm tra quyền bị thu hồi.

Mọi story UI cần widget/semantics tests và kiểm tra trên Android thật với TalkBack,
không thay bằng kiểm tra browser. Đây là app Android, không có dev-browser skill tương ứng.

## 6. Kế hoạch và task triển khai

Ước lượng ngày công cho một lập trình viên đã quen repo; không bao gồm chờ giấy phép,
thu thập mẫu hoặc thử nghiệm người dùng. Tổng khoảng 12–19 ngày với model đã chọn, phụ thuộc kết quả M02–M03.

| ID | Task / đầu ra | Phụ thuộc | Ước lượng | Điều kiện xong |
|---|---|---|---|---|
| M01 | Chốt phạm vi, cập nhật PDR/PRD chính, câu đọc9 mệnh giá | Không | 0,5 ngày | Không mâu thuẫn scope, rõ không xác thực tiền |
| M02 | Audit YOLO26 Vietnamese Money: best.onnx/best.pt, class mapping, giấy phép, revision/checksum | M01 | 1–2 ngày | G0 pass, manifest model đã chọn và bằng chứng nguồn |
| M03 | Chạy inference Android thử, chọn ONNX/LiteRT, benchmark Realme5i | M02 | 1–2 ngày | G1 pass hoặc báo cáo blocker |
| M04 | Chuẩn bị tập pilot/validation/test độc lập và mẫu negative | M01 | 1–2 ngày | Manifest phân tách theo tờ vật lý/phiên chụp |
| M05 | Domain types, contract, fake và mapping tests | M02 | 0,5–1 ngày | Mapping9 lớp không phụ thuộc thứ tự enum |
| M06 | Adapter runtime, xử lý ảnh/tensor/box, lỗi model và dispose | M03,M05 | 2–3 ngày | Đối chiếu output với reference cùng ảnh |
| M07 | Notifier quét liên tục, ổn định, nhiều tờ, chống lặp/reset | M06 | 1–2 ngày | Test đổi nhãn, unknown, stale session, backlog |
| M08 | UI/ARB/TalkBack, Dừng/Tiếp tục/Nghe lại, tích hợp camera | M07 | 1–2 ngày | Thao tác không cần nhìn, text scaling không tràn |
| M09 | Lệnh giọng nói + parser, phối hợp STT/TTS, lifecycle | M08 | 0,5–1 ngày | Không nghe nhầm giọng app, Stop ưu tiên |
| M10 | Benchmark chất lượng, hiệu năng, lỗi/thiết bị và người dùng | M04,M09 | 2–3 ngày | Báo cáo theo6.1, không chỉ ảnh demo |
| M11 | APK evaluation, model license notices, docs và kết quả | M10 | 0,5 ngày | analyze/test/build pass, checksum, giới hạn ghi rõ |

M02–M03 là spike bắt buộc; không hứa hoàn tất tính năng nếu model chưa đạt.
M04 có thể chuẩn bị song song, không dùng test để chọn ngưỡng/quantization.

## 6.1. Kế hoạch kiểm chứng và tiêu chí dự kiến

Tập pilot tối thiểu đề xuất: 5 tờ vật lý/mệnh giá x2 mặt x4 điều kiện =360 ảnh,
cộng >=100 negative (tay trống, giấy, thẻ, vật dụng, ngoại tệ, ảnh màn hình nếu
được phép). Đây là pilot, chưa đủ chứng minh triển khai thực tế. Tập test cuối
độc lập, nhiều tờ vật lý/thiết bị và nhiều hơn pilot; chốt quy mô sau pilot.

Không để cùng tờ vật lý/video burst xuất hiện ở train/calibration/validation/test
khi có thể kiểm soát. Với model public không biết training set, ghi giới hạn
trùng lặp chưa loại trừ và dùng tờ/ảnh tự thu mới. Không lưu số sê-ri trong báo cáo.

Đánh giá đủ9 lớp, hai mặt, tiền cũ/nhăn, xoay0/90/180/270, góc xiên, chói polymer,
thiếu sáng, tay che, tờ một phần, nền phức tạp, nhiều tờ, 20k/500k và10k/100k.
Tách rõ không nhận được và đọc sai mệnh giá. Báo cáo confusion matrix,
precision/recall từng lớp và accuracy trên kết quả được chấp nhận kèm coverage,
false acceptance trên negative, tỷ lệ task thành công và CI95% khi phù hợp.

Mục tiêu pilot để hiệu chỉnh (chưa đo/chưa cam kết): precision từng lớp >=98%,
recall từng lớp >=90%, false acceptance negative <=1%, p95 từ tờ đứng ổn định
đến phát âm <=2 giây, Stop <=300ms trên máy mục tiêu. Không đạt thì tăng khả năng
abstain hoặc đổi model; không chỉ nâng ngưỡng khiến recall gần0 để báo precision đẹp.
Đánh giá video nhiều phiên vì lỗi các frame liên tiếp không độc lập.

Realme5i là baseline; thêm ít nhất một Android mới hơn khi có máy. Chạy20 phút,
đo RAM/pin/nhiệt/backlog và độ trễ toàn luồng, không chỉ inference. Test airplane,
quyền từ chối/vĩnh viễn/thu hồi, thiếu model/voice, resume và chuyển chế độ.
flutter analyze + flutter test + release APK; ghi thiết bị, config, model/APK hash.
Thử với người dùng mục tiêu sau pilot để chốt lời hướng dẫn và tỷ lệ hoàn thành;
không coi test kỹ thuật là bằng chứng khả năng dùng không cần nhìn.

## 7. Rủi ro và quyết định còn mở

- Đã chọn YOLO26 Vietnamese Money; revision/checksum, runtime và chất lượng/giấy phép vẫn cần kiểm chứng. Không tự thay model khi gặp blocker.
- Chưa xác nhận mẫu tiền/hai mặt đủ coverage; nếu thiếu phải công khai, không gắn
  tên9 lớp thành lời hứa hỗ trợ hoàn chỉnh.
- Số tờ vật lý và người dùng có thể tham gia test, máy Android bổ sung chưa chốt.
- Ngưỡng, cửa sổ ổn định, độ trễ và bộ nhớ cần pilot. Thời gian dự kiến có thể tăng
  nếu phải đổi runtime/model; huấn luyện mới cần phạm vi được thống nhất riêng.
- Ảnh hoặc bản in của tiền không được xem là tiền thật chỉ vì model phát hiện.

## 8. Nguồn tham khảo

- [Model đã chọn và Files](https://huggingface.co/DangKhoa09/yolo26-vietnamese-money/tree/main): artifact có sẵn, chưa chạy thử.
- [Ultralytics license](https://www.ultralytics.com/license): cần đối chiếu quyền weights/framework/dataset.
- [Export LiteRT/TFLite](https://docs.ultralytics.com/integrations/tflite/): ghim version và kiểm chứng layout/output.
- [Giao thức dự án](../docs/evaluation-protocol.md), [kiến trúc](../docs/system-architecture.md).


## 9. Tiến độ thực hiện — 2026-11-30

Bằng chứng: [audit model](../docs/evaluation/banknote/README.md),
[metadata đã kiểm tra](../docs/evaluation/banknote/model-inspection.json).

| Task | Trạng thái | Bằng chứng / phần còn thiếu |
|---|---|---|
| M01 | Xong phạm vi | Một tờ,9 mệnh giá, tự quét offline; không xác thực tiền |
| M02 | Một phần; G0 chưa pass | Đã ghim revision/hash, tensor và class mapping; metadata AGPL-3.0 khác card MIT. Người dùng chấp nhận xem xét AGPL, chưa chốt quyền phân phối |
| M03 | Spike kỹ thuật | ORT desktop chạy3 tensor tổng hợp; Kotlin biên dịch. Realme5i smoke và preprocessing tổng hợp pass; median464ms/p95475ms cho10 lượt inference. Chưa quality ảnh tiền/camera-to-speech; xem android-smoke.md |
| M04 | Có template | Chưa có360 ảnh pilot/100 negative; manifest chỉ có header |
| M05 | Xong domain | Enum9 mệnh giá, contract/failure/result, tests; không dùng ordinal để map class |
| M06 | Adapter đánh giá | Android YUV/letterbox/ORT/NMS và Dart parser có typed failure; chưa parity ảnh tiền/camera hoặc kiểm chứng hai mặt |
| M07 | Một phần domain | State machine3 quan sát, IoU, chống lặp, pause/resume/repeat có test; chưa nối notifier camera/TTS |
| M08 | UI đánh giá riêng | Có entrypoint camera riêng, ARB, Dừng/Tiếp tục/Nghe lại và test; chưa thêm chế độ vào app chính, G1 chất lượng chưa đạt |
| M09 | Chưa triển khai | Chưa thêm lệnh nhận diện tiền |
| M10 | Chưa nghiệm thu | Chưa có quality dataset/pilot/người dùng thật |
| M11 | Gói diagnostic nội bộ | Không phải APK sản phẩm nhận diện tiền đầy đủ; chưa phân phối release |

Phát hiện mới: mapping thực tế là class0=1000,1=10000,2=100000,3=2000,
4=20000,5=200000,6=5000,7=50000,8=500000. Artifact có đầu ra raw
`[1,13,8400]`, `end2end=False`; cần lọc/NMS, không theo lời mô tả NMS-free trên card.

Blocker tích hợp: Sherpa-ONNX2.0.1 AAR và ORT Android đều chứa
`libonnxruntime.so`. Build ghép hai model hiện bị chặn có chủ đích, không dùng
pickFirst tùy ý. Spike tiền dùng package riêng `.banknotespike` và không ghép
Zipformer. Cần xác minh ABI/runtime chung hoặc phương án runtime khác trước M09.
Không thay model đã chọn hoặc bỏ tính năng lệnh nói trong app chính một cách ngầm định.


## 10. Kế hoạch tích hợp vào SeeMate chính — 2026-11-30

### 10.1. Cơ sở và phạm vi

User đã xác nhận app đánh giá nhận diện được tiền qua camera. Runtime ghép
ONNX1.28.2/Sherpa và domain/adapter đã có; không làm lại model hoặc dựng camera
thứ hai. Đây là kế hoạch tích hợp, chưa là thay đổi app chính đã thực hiện.
Giữ một tờ/lượt,9 mệnh giá, quét offline, không cộng tổng/kiểm tra thật giả.

G0/G1 đầy đủ vẫn chưa pass: phân phối giấy phép/notices và dataset9mệnhgiá/hai mặt
chưa hoàn tất. Quyết định đề xuất: cho phép một **bản tích hợp đánh giá nội bộ**
để kiểm thử UX/end-to-end trong app chính; chưa bật mặc định/phát hành production
hoặc tuyên bố nghiệm thu. Đây là điều chỉnh thứ tự của gate M08: UI tích hợp
đánh giá có thể làm trước nghiệm thu chất lượng, release phải chờ đầy đủ gate.
Người dùng đã yêu cầu tiến hành triển khai kế hoạch này ngày 2026-11-30, chốt bản tích hợp nội bộ; không suy ra phê duyệt phát hành production.

### 10.2. Luồng người dùng sau tích hợp

Home có4 hành động: Nhận diện đồ vật, Tìm đồ vật, Đọc văn bản, Nhận diện tiền.
Chọn Nhận diện tiền hoặc nói “nhận diện tiền”/“đọc mệnh giá” mở camera và đọc
hướng dẫn ngắn một lần. Chỉ banknote recognizer inference trong chế độ này.
Kết quả ổn định đọc mệnh giá tiếng Việt, kèm chữ/box cho người có thị lực thấp.
Nhiều tờ hoặc chưa ổn định không được khẳng định mệnh giá; không suy đoán ánh sáng.

Dừng đọc chặn TTS và thông báo tự động; Tiếp tục đọc bắt đầu evidence mới;
Nghe lại chỉ phát kết quả còn mới. Quay lại dừng phiên và về menu. Chuyển chế độ,
background/resume và quyền bị thu hồi không được làm phát kết quả cũ.
Không cần tài khoản, URL/backend hay Internet; thiếu voice vẫn có nút/TalkBack.

### 10.3. Ranh giới kỹ thuật

- Thêm AssistanceMode.banknoteRecognition; không thêm tiền vào ObjectKey16lớp.
- camera provider chọn đúng consumer theo mode: vật -> detector hiện tại,
  tiền -> banknote notifier, OCR -> preview/chụp như hiện tại. Một session owner.
- Banknote notifier sở hữu state/stability/token phiên; dependency providers
  cấp adapter và **mượn** speech coordinator chung, không dispose singleton mượn.
- Hook Stop/voice/mode/route/lifecycle cùng một điểm hủy; kiểm tra phiên cả trước
  lẫn sau await và trước phát TTS. Không dùng micro khi app đang phát âm.
- Reuse mô hình/camera conversion đã kiểm tra. Tái sử dụng presentation phù hợp
  từ app đánh giá; giữ entrypoint đánh giá riêng cho regression, tránh copy notifier.
- App startup chỉ tạo dependency lười, không nạp cả hai detector khi ở menu.
  Giải phóng model phiên cũ trước tải model mới khi có thể; đo RAM/độ trễ thực tế.
- Model tiền+shared runtime chỉ trong cấu hình build đánh giá có opt-in; app
  thường thiếu model trả lỗi typed, không crash hoặc nhận nhầm thành mệnh giá.
- Giữ checksum/revision và4ABI core equality; không pickFirst. Shared runtime
  smoke pass không đồng nghĩa notices đã được phép phân phối hoặc lệnh nói đúng.

### 10.4. Backlog tích hợp

Ước lượng8–12ngày công sau khi chốt bản nội bộ; chưa gồm chờ tiền mẫu/người dùng,
giải quyết giấy phép hoặc lỗi mới phát hiện. Không lặp lại audit model đã có.

| ID | Task / file chính dự kiến | Phụ thuộc | Đầu ra / điều kiện xong |
|---|---|---|---|
| I01 | Chốt nhánh đánh giá tích hợp, scope/gate; cập nhật PDR/PRD | Không | Phân biệt nội bộ với release; không ghi quality pass từ demo |
| I02 | Build model+shared runtime; android/app/build.gradle, app.dart composition | I01 | Một APK có EfficientDet, tiền, OCR, Zipformer; một coreORT/ABI; default build vẫn chạy |
| I03 | Mode/state/providers tiền; assistance_state, banknote notifier | I01 | State typed, noNote/stabilizing/recognized/multiple/paused/error, reset/dedup/repeat test |
| I04 | Chuyển consumer camera; assistance_camera_providers, lifecycle hooks | I02,I03 | Chỉ một model inference; không stale khi tiền↔vật↔OCR, không camera thứ hai |
| I05 | Menu/UI tiền; assistance_mode_menu, screen, ARB | I03,I04 | Action4, kết quả/box, Stop/Continue/Repeat, TalkBack/textscale, nhãn không xác thực tiền |
| I06 | Lệnh nói; voice_command_contract, voice_command_button, speech ownership | I03,I05 | Mở tiền/Stop/Continue/Repeat/Back có cả chạm; parser không kích hoạt từ câu gần giống |
| I07 | Hồi quy tự động và build; provider/widget/native tests | I02–I06 | Đổi mode/backlog/dispose/denial/missing model/late callbacks, analyze/test/release build pass |
| I08 | Realme thử9mệnhgiá hai mặt + lệnh nói/offline/vòng đời | I07 | Ghi từng lượt theo checklist, lỗi đọc sai/không đọc riêng; đo camera-to-speech/Stop/RAM/nhiệt |
| I09 | Hoàn tất gate phân phối và tài liệu build/phát hành | I08 | Provenance/notices/license rõ, dataset test và target-user acceptance ghi bằng chứng; chưa đạt thì chỉ bản đánh giá |

Thứ tự I01 -> (I02,I03) -> I04 -> I05 -> I06 -> I07 -> I08 -> I09.
I02/I03 có thể song song khi ownership file riêng; không sửa chung screen/providers.

### 10.5. Acceptance bổ sung cho bản tích hợp

- Given đang nhận diện đồ vật, When chuyển sang tiền, Then inference vật dừng,
  evidence tiền mới và không có lời đọc vật cũ sau khi phiên tiền bắt đầu.
- Given tiền đang inference/TTS, When Stop hoặc vào OCR, Then không có kết quả
  tiền đến muộn hiển thị/đọc; OCR và camera vẫn hoạt động sau chuyển.
- Given một tờ đứng yên, Then đọc một lần trong đợt hiện diện; Continue/reset
  không tái dùng evidence cũ. Nghe lại kết quả quá hạn không được đọc mệnh giá.
- Given tắt mạng và đã cài đủ model/voice, Then cả4 chế độ dùng được; thiếuSTT
  không chặn nút cảm ứng. Thiếu model tiền không ảnh hưởng nhận diện vật/OCR.
- Given không nói hoặc nói ngoài danh sách, Then không tự mở/đổi chế độ tiền.
  Kiểm thử thêm silence ASR vì probe đã trả text từ im lặng.
- Không mở rộng lệnh “chụp” thành nhận diện tiền; giữ hành vi OCR hiện tại.

### 10.6. Checklist thực hiện còn lại

- [x] I01 người dùng yêu cầu triển khai bản tích hợp nội bộ trước quality gate.
- [x] I02–I07 mã, test tự động và APK tích hợp nội bộ đã hoàn tất; xem báo cáo tích hợp. I08/I09 chưa hoàn tất.
- [ ] I08 ghi kết quả9mệnhgiá/hai mặt, chất lượng giọng đọc và chế độ máy bay.
- [ ] I09 giải quyết notices SDK1.28.2 và điều kiện model AGPL/MIT; người dùng
  chấp nhận xem xét AGPL, chưa tương đương quyết định phân phối đã hoàn tất.

### 10.7. Implementation snapshot

I01 chốt nội bộ. I02–I06 đã có mã: mode/menu tiền, factory model sở hữu riêng, shared camera dispatcher, borrowed shared TTS, exact commands, Stop/Continue/Repeat và ARB. I07 test/build được ghi trong [báo cáo tích hợp](../docs/evaluation/banknote/integrated-test.md). I08 người dùng tự thử APK, chưa có kết quả cho bản tích hợp. I09 licensing/notices và quality acceptance vẫn mở.
