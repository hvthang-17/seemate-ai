# ON03 — Probe Gemini cho nhận diện đồ vật

Đã kiểm tra offline 8 ca và ghi nhận đủ 8 ca Gemini trực tiếp do người dùng chạy. Đã xác minh hạn mức Free tier của project từ ảnh Rate Limits.

## Cấu hình

- Model pilot `GEMINI_MODEL=gemini-3.1-flash-lite`. Google công bố đây là model stable nhận ảnh, xuất văn bản và hỗ trợ structured output. Xác nhận project truy cập được bằng probe thật. [Tài liệu model](https://aistudio.google.com/docs/models/gemini-3.1-flash-lite)
- Backend ON04 và probe dùng Python REST theo hợp đồng GenerateContent. SDK chính thức dành cho JavaScript là `@google/genai`. Request dùng GenerateContent, JPEG inline, JSON Schema và tối đa 512 token đầu ra. [SDK](https://aistudio.google.com/docs/libraries) · [GenerateContent](https://aistudio.google.com/api-reference/generate-content)
- Probe Python đặt timeout thao tác socket 15 giây. Backend giới hạn lần gọi Gemini ở 15 giây. Ứng dụng giới hạn trao đổi HTTP với backend ở 20 giây, chưa tính thời gian chuẩn bị camera và mã hóa ảnh. Mỗi lần chạy live gửi đúng một request, không retry, đổi model hoặc theo redirect.
- Quota RPM, TPM và RPD áp dụng theo project và model. Kiểm tra quota trong AI Studio trước khi chạy. Nếu gặp 429, dừng và ghi mã lỗi. [Giới hạn API](https://aistudio.google.com/docs/rate-limits)
- Ảnh thử là hình minh họa tự tạo trong dự án, không có người, tài liệu cá nhân hoặc dữ liệu camera thật. Dịch vụ miễn phí có thể dùng dữ liệu để cải thiện sản phẩm và có người xem xét. Theo điều khoản dịch vụ trả phí, Google không dùng prompt/ảnh/phản hồi để cải thiện sản phẩm nhưng có thể giữ log trong thời hạn giới hạn vì mục đích an toàn và nghĩa vụ pháp lý. Rà soát phạm vi người dùng và vùng hỗ trợ trước khi phát hành. [Điều khoản Gemini](https://aistudio.google.com/docs/terms)

## Hợp đồng và ma trận

[prompt.txt](prompt.txt) quy định vị trí theo tâm vật trên ba phần ngang của ảnh. [Schema upstream](response.schema.json) chỉ chứa status và objects. Backend gắn requestId từ request gốc, kiểm tra số vật, trạng thái và mục tiêu, rồi ánh xạ lỗi. [Fixture HTTP](api-fixtures.json) là dữ liệu dựng để kiểm thử, gồm recognized, uncertain, not_found_in_frame, quota, lỗi upstream và timeout.

| Ảnh | Analyze | Find chìa khóa |
| --- | --- | --- |
| Rõ | Chìa khóa ở trái | Chìa khóa ở trái |
| Làm mờ mạnh | uncertain | uncertain |
| Nhiều vật | Chìa khóa trái, cốc phải | Chỉ chìa khóa trái |
| Nền trống | not_found_in_frame | not_found_in_frame |

Kỳ vọng nằm trong [cases.json](cases.json). Khi chấm analyze, thứ tự các vật không ảnh hưởng kết quả. Script so khớp fixture theo thứ tự để hỗ trợ đối chiếu, cần xem chi tiết nếu khác. Ảnh minh họa chỉ kiểm tra hành vi cơ bản. Cần ảnh thật được phép dùng cho đánh giá nhận diện về sau.

## Chạy thử

PowerShell tại thư mục gốc. Cấp `GEMINI_API_KEY` qua biến môi trường cục bộ của phiên chạy. Không ghi khóa vào repo hoặc gửi qua chat.

```powershell
$env:GEMINI_MODEL = 'gemini-3.1-flash-lite'
python tool/online/probe_gemini.py keys-left-find
python tool/online/probe_gemini.py keys-left-find --live
```

Chạy tương tự cho từng ID trong cases.json. Ghi kết quả, vị trí, thời gian và token. Dừng khi API lỗi hoặc quota không đủ. Chế độ mặc định chỉ kiểm tra ảnh JPEG và fixture tại máy.

## Kết quả

- Offline: 8/8 ca qua kiểm tra đầu vào và cấu trúc kỳ vọng.

| Ca trực tiếp | Trạng thái trả về | Kết quả | Thời gian (ms) | Tổng token | Khớp fixture |
| --- | --- | --- | ---: | ---: | --- |
| keys-left-find | recognized | chìa khóa, trái | 2859 | 1283 | Có |
| hard-find | not_found_in_frame | rỗng | 2125 | 1261 | Không |
| keys-left-analyze | recognized | chìa khóa, trái | 1265 | 1279 | Có |
| hard-analyze | not_found_in_frame | rỗng | 1109 | 1257 | Không |
| multiple-analyze | recognized | chìa khóa, trái; cốc, phải | 3672 | 1272 | Có |
| multiple-find | recognized | chìa khóa, trái | 1235 | 1283 | Có |
| empty-analyze | not_found_in_frame | rỗng | 1641 | 1257 | Có |
| empty-find | not_found_in_frame | rỗng | 1203 | 1261 | Có |

Cả 8 phản hồi qua kiểm tra cấu trúc. Có 6/8 ca khớp fixture. Hai ca ảnh mờ kỳ vọng uncertain nhưng nhận not_found_in_frame. Giữ fixture để theo dõi sai lệch khi điều chỉnh prompt hoặc thêm bước kiểm tra chất lượng ảnh. Với kết quả âm tính, app nên nói “Chưa xác định được vật trong ảnh này”.

Thời gian upstream trong loạt thử từ 1.109 đến 3.672 ms, trung vị 1.453 ms. Tổng mức sử dụng theo phản hồi là 10.153 token. Đây là 8 yêu cầu trên 4 ảnh minh họa, chưa đủ để ước lượng độ chính xác ngoài thực tế. Các lượt thử thành công xác nhận project gọi được model.

Ảnh Gemini API Usage do người dùng cung cấp xác nhận project dùng Free tier. Trong phạm vi 1 ngày (UTC−8), bảng ghi 8 yêu cầu, tỷ lệ thành công API 100%, 9.888 token đầu vào và 265 token đầu ra. Tổng 10.153 token khớp với phản hồi probe. Tỷ lệ thành công API đo việc nhận được phản hồi; đối chiếu nội dung với fixture đạt 6/8 ca. Ảnh Usage chưa hiển thị hạn mức RPM, TPM và RPD.

### Hạn mức của project khi thử

Ảnh Rate Limits của project Gemini API (Free tier), phạm vi 1 ngày, hiển thị Gemini 3.1 Flash Lite với mức đỉnh **3/15 RPM**, **4,68K/250K TPM** và **8/500 RPD**. Các mẫu số là hạn mức hiển thị tại thời điểm kiểm tra.
