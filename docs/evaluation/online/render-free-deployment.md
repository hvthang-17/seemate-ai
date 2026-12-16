# ON10 — Demo HTTPS trên Render Free

## Kết quả bản demo Oregon

- Dịch vụ Render Free và PostgreSQL đặt cùng vùng Oregon. Lần thử trước ở Singapore nhận `location_not_supported` từ Gemini.
- [Health check Oregon](https://seemate-ai-oregon.onrender.com/health) trả `{"status":"ok"}`. Một yêu cầu `analyze` với ảnh mẫu của repo trả HTTP 200, nhận diện chìa khóa ở bên trái.
- APK `seemate-online-https.apk` đã được build với endpoint Oregon. Đã kiểm tra chữ ký, ba model và manifest chặn HTTP cleartext. Còn chờ kiểm thử camera, tìm vật, Wi-Fi khác và dữ liệu di động trên Android thật.

## Quyết định

- Chạy một Python Web Service trên Render Free cho đợt thử của hai sinh viên. Giữ Gemini ở Free tier.
- Dùng model `gemini-3.1-flash-lite`. Ảnh AI Studio của project hiển thị 15 lượt/phút, 250.000 token/phút và 500 lượt/ngày. Đây là hạn mức ở thời điểm người dùng xác nhận. [Hạn mức Gemini](https://ai.google.dev/gemini-api/docs/rate-limits)
- Hạn mức proxy toàn dịch vụ là 12 lượt/phút và 300 lượt/ngày. Mỗi tiến trình xử lý tối đa 3 yêu cầu cùng lúc. Phân tích online và tìm vật ngoài model dùng chung hạn mức. Giữ bộ đếm qua lần khởi động lại và dùng mốc ngày Pacific của Gemini.
- Bản demo không yêu cầu đăng nhập hoặc mã truy cập. `/v1/detect` là endpoint công khai, nên ai biết URL đều có thể dùng quota chung. Chỉ chia sẻ APK trong nhóm và tạm ngưng Web Service khi kết thúc đợt thử.
- Bản demo HTTPS và [bản LAN](lan-apk.md) đều có quyền `INTERNET`. Bản HTTPS chặn HTTP và dùng endpoint HTTPS `/v1/detect`. Mặc định ứng dụng tắt phân tích online và bật **Chỉ gửi qua Wi-Fi**. Người dùng có thể tắt tùy chọn này để cho phép dữ liệu di động. Khóa Gemini của bản HTTPS chỉ đặt trong Environment của Render.

## 1. Kiểm tra mã nguồn trước khi deploy

1. Kiểm thử bằng upstream giả để xác nhận yêu cầu vượt giới hạn bị từ chối trước khi gọi Gemini. Kiểm tra cả ảnh quá lớn, ảnh sai định dạng, hết thời gian và ngắt kết nối.
2. Dùng PostgreSQL cho bộ đếm. Hệ thống tệp cục bộ của Render Free mất dữ liệu khi dịch vụ ngủ hoặc khởi động lại. [Render Free](https://render.com/docs/free)
3. Dùng cấu hình build APK HTTPS riêng, có đủ model offline và quyền `INTERNET`. Script truyền `SEEMATE_ONLINE_DETECT_URL` và giữ cấu hình LAN ở bản riêng.

Chạy từ thư mục gốc dự án. Để chạy cả hai test PostgreSQL, đặt `SEEMATE_TEST_DATABASE_URL` theo [hướng dẫn backend](../../../server/README.md#cấu-hình-on10). Nếu thiếu biến này, hai test sẽ bị bỏ qua.

```powershell
python -m pip install -r server/requirements.txt
python -m unittest discover -s server/tests -v
flutter analyze
flutter test
```

## 2. Tạo Render Postgres và Web Service

Gần ngày demo, tạo **New → Postgres → Free**, rồi tạo **New → Web Service** trong cùng vùng. Kết nối repo và chọn nhánh chứa mã ON10. Free Postgres hết hạn sau 30 ngày tính từ lúc tạo. [Render Free Postgres](https://render.com/docs/free#free-postgres) · [Kết nối nội bộ](https://render.com/docs/postgresql-creating-connecting)

| Mục | Giá trị |
| --- | --- |
| Runtime | Python 3.11 trở lên |
| Instance Type | Free |
| Root Directory | Để trống để dùng thư mục gốc repo |
| Build Command | `python -m pip install -r server/requirements.txt` |
| Start Command | `python -m server.main` |
| Health Check Path | `/health` |
| Environment | `HOST=0.0.0.0`, `GEMINI_MODEL=gemini-3.1-flash-lite`, `SEEMATE_PROXY_MODE=https` |
| Port | Dùng biến `PORT` do Render cung cấp |
| Secrets | `GEMINI_API_KEY` và `DATABASE_URL` (Internal Database URL, thêm `?sslmode=require` nếu URL chưa có query) |

Giữ thư mục gốc để proxy tìm được prompt và schema. Nhập secret trực tiếp trên Render. Khi xoay khóa, cập nhật secret, deploy lại, xác minh một lượt phân tích ảnh mẫu rồi thu hồi khóa cũ. [Render Web Services](https://render.com/docs/web-services) · [Secrets](https://render.com/docs/configure-environment-variables) · [Health checks](https://render.com/docs/health-checks)

Chuẩn bị model và runtime theo [hướng dẫn bản tích hợp](../banknote/integrated-test.md), sau đó build bản demo Oregon từ PowerShell ở thư mục gốc. Thay hostname nếu dịch vụ được tạo lại.

```powershell
& ./tool/banknote/build_integrated_test.ps1 -HttpsEndpoint 'https://seemate-ai-oregon.onrender.com/v1/detect'
```

APK nằm tại `build/app/outputs/apk/release/seemate-online-https.apk` và cài với tên **SeeMate AI HTTPS**.

## 3. Kiểm thử và chuẩn bị demo

1. Mở `https://<ten-dich-vu>.onrender.com/health` và đợi `{"status":"ok"}`. Render Free ngủ sau 15 phút không nhận yêu cầu và thường cần khoảng một phút để khởi động lại. Mở `/health` trước demo 2–3 phút. [Cơ chế khởi động Render Free](https://render.com/docs/free#spinning-down-on-idle)
2. Cài APK HTTPS, đồng ý gửi ảnh trong app và dùng ảnh mẫu được phép. Thử cả **Phân tích online** và **Tìm chìa khóa** khi PC đã tắt backend LAN.
3. Kiểm tra trên Wi-Fi khác. Chuyển sang dữ liệu di động, thử khi **Chỉ gửi qua Wi-Fi** bật rồi tắt. Khi mất mạng, xác nhận đồ vật offline, OCR và tiền vẫn chạy.
4. Kiểm tra vượt giới hạn và việc giữ bộ đếm sau restart. Dùng upstream giả để kiểm thử quota. Dùng vài ảnh mẫu thật để kiểm tra kết nối Gemini.
5. Nếu backend đã thức mà `/health` vẫn lỗi, xem Logs. Khi cần khởi động lại tiến trình, vào **Deploys → Manual Deploy → Restart service**. [Hướng dẫn restart](https://render.com/docs/deploys#restarting-a-service)
