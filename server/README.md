# SeeMate backend proxy

[Hướng dẫn triển khai bản demo HTTPS trên Render Free (ON10)](../docs/evaluation/online/render-free-deployment.md)

ON04 dùng Python 3.11+, aiohttp và Pillow. Chạy từ thư mục gốc của repo vì adapter dùng chung prompt và schema đã kiểm tra ở ON03.

## Kiểm thử độc lập

```powershell
python -m pip install -r server/requirements.txt
python -m unittest discover -s server/tests -v
```

Các test HTTP mở cổng loopback tạm, giả lập Gemini và không gọi Google. Hai test tích hợp PostgreSQL trong [test_quota.py](tests/test_quota.py) chỉ chạy khi có `SEEMATE_TEST_DATABASE_URL` trỏ tới cơ sở dữ liệu test riêng. Nếu thiếu biến này, bộ test bỏ qua hai ca đó.

## Chạy với Gemini

Trong PowerShell 7, đặt khóa qua lời nhắc rồi khởi động từ thư mục gốc.

```powershell
$env:GEMINI_API_KEY = (Read-Host -Prompt 'Nhập Gemini API key' -MaskInput).Trim()
$env:GEMINI_MODEL = 'gemini-3.1-flash-lite'
python -m server.main
```

Chạy kiểm tra ở cửa sổ khác, vẫn từ thư mục gốc.

```powershell
Invoke-RestMethod http://127.0.0.1:8787/health
curl.exe --fail-with-body -F "requestId=try-01" -F "task=find" -F "language=vi" -F "target=chìa khóa" -F "image=@docs/evaluation/online/keys-left.jpg;type=image/jpeg" http://127.0.0.1:8787/v1/detect
```

## Hợp đồng và giới hạn

- GET /health trả status ok khi proxy đang phục vụ. POST /v1/detect nhận multipart theo [hợp đồng dự án](../tasks/tasks-online-object-detection.md). Thành công trả requestId, status và objects. Lỗi trả requestId (null nếu chưa đọc được ID hợp lệ) và error.code. [Ví dụ phản hồi](../docs/evaluation/online/api-fixtures.json)
- JPEG tối đa 2 MiB, mỗi chiều tối đa 4096 px. Proxy giải mã rồi mã hóa lại để bỏ metadata và phần đính kèm sau ảnh. Client phải gửi ảnh đã xoay đúng chiều. Giới hạn toàn body là 2 MiB + 16 KiB. Timeout đọc body là 10 giây.
- Proxy gọi Gemini tối đa một lần mỗi yêu cầu, deadline 15 giây. Chế độ LAN mặc định giới hạn mỗi tiến trình ở 12 lượt/phút, 100 lượt/ngày theo múi giờ Pacific và tối đa 2 yêu cầu detect đồng thời. Bộ đếm LAN đặt lại khi tiến trình khởi động lại. Hạn mức HTTPS ở mục ON10 bên dưới. Gemini vẫn áp dụng quota riêng, gồm TPM.
- Proxy trả 429 khi quá hạn mức hoặc đang bận, 502 khi upstream lỗi hoặc sai cấu trúc, 504 khi upstream quá hạn. Client ngắt thì proxy hủy chờ upstream. Google có thể đã nhận yêu cầu trước khi hủy.
- Mặc định chỉ lắng nghe trên loopback. HOST và PORT lấy từ môi trường như [mẫu cấu hình](.env.example). Đây là bản kiểm thử nội bộ với giới hạn một tiến trình. Triển khai LAN và endpoint công khai được xử lý ở ON09 và ON10.
- Prompt hệ thống cố định, tên mục tiêu và ảnh là dữ liệu riêng. Kết quả được kiểm tra trước khi trả. Test ở biên request kiểm tra cách đóng gói dữ liệu và bỏ dữ liệu nối đuôi JPEG. Khả năng Gemini xử lý chỉ dẫn nhìn thấy trong ảnh cần đánh giá bằng mẫu thực khi kiểm thử online.

## Cấu hình ON10

- Render Web Service dùng `SEEMATE_PROXY_MODE=https`, `HOST=0.0.0.0` và `PORT` do Render cấp. Đặt `GEMINI_API_KEY`, `GEMINI_MODEL=gemini-3.1-flash-lite` và `DATABASE_URL` trong Environment. Dùng URL PostgreSQL nội bộ cùng vùng với Web Service, thêm `sslmode=require` để yêu cầu TLS. Mode HTTPS cần PostgreSQL để khởi động. [Kết nối Render Postgres](https://render.com/docs/postgresql-creating-connecting#internal-connections)
- Bản demo cho phép gọi `/v1/detect` qua URL public. Toàn proxy có 12 lượt/phút theo cửa sổ trượt, 300 lượt/ngày Pacific và tối đa 3 yêu cầu đang xử lý trên mỗi tiến trình. PostgreSQL giữ các mốc thời gian đặt lượt qua lần Render ngủ hoặc khởi động lại. Ảnh sai định dạng không làm mất lượt. Khi không ghi được lượt, proxy trả `503 quota_unavailable` trước khi gọi Gemini.
- Kiểm thử PostgreSQL thật bằng cách đặt `SEEMATE_TEST_DATABASE_URL` trỏ đến một cơ sở dữ liệu test riêng và chạy lại `python -m unittest discover -s server/tests -v`. Bộ test sử dụng một schema test riêng và dọn schema sau khi chạy.
