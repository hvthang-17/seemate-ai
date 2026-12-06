# ON09 — APK thử nội bộ qua Wi-Fi

APK thử dùng package riêng `dev.example.flutteragenticstarter.laninternal`. Bản build cho máy này trỏ tới `http://192.168.1.5:8787/v1/detect`. Điện thoại và máy chạy backend cần cùng mạng Wi-Fi có Internet và truy cập được nhau. Android chỉ cho HTTP tới IP được cấu hình trong bản test. Chỉ thử với ảnh mẫu trong mạng tin cậy.

## Chạy backend trên máy tính

Từ thư mục gốc trong Windows PowerShell 5.1 hoặc PowerShell 7:

```powershell
python -m pip install -r server/requirements.txt
$geminiSecret = Read-Host -Prompt 'Nhập Gemini API key' -AsSecureString
$env:GEMINI_API_KEY = ([System.Net.NetworkCredential]::new('', $geminiSecret)).Password.Trim()
Remove-Variable geminiSecret
$env:HOST = '192.168.1.5'
$env:PORT = '8787'
python -m server.main
```

Mở `http://192.168.1.5:8787/health` trên điện thoại. Kỳ vọng nhận `{"status":"ok"}`. Nếu PC truy cập được nhưng điện thoại không vào được, kiểm tra IP Wi-Fi bằng `ipconfig`, chế độ cô lập thiết bị của router và Windows Firewall cho TCP 8787 trên mạng Private. Giữ terminal chạy khi thử.

## Build lại nếu đổi IP

```powershell
& ./tool/banknote/build_integrated_test.ps1 -LanHost 192.168.1.5
```

Thay IP mẫu bằng IPv4 Wi-Fi của máy chạy backend. APK nằm tại `build/app/outputs/apk/release/seemate-online-lan.apk`. Script chuẩn bị runtime và đóng gói model theo [hướng dẫn bản tích hợp](../banknote/integrated-test.md).

## Thử trên điện thoại

1. Cài APK, mở SeeMate AI LAN và cấp quyền camera. Nếu dùng lệnh nói, cấp quyền micro.
2. Chọn **Phân tích online**, đọc thông báo gửi ảnh và chọn **Đồng ý**. Yêu cầu phân tích lần nữa để chụp ảnh mới.
3. Dùng mẫu có chìa khóa bên trái và cốc bên phải. Kiểm tra phân tích toàn ảnh và tìm theo tên ngoài danh mục. Thử cả lệnh nói và nhập tên.
4. Thử khi cầm dọc và ngang, chạm micro lúc chờ, rồi kiểm tra luồng offline, OCR và tiền khi ngắt mạng. Việc kiểm màu và overlay cần nhìn JPEG thực tế bằng công cụ chẩn đoán cục bộ.
5. Kiểm tra TalkBack và ghi kết quả vào task ON09. Health chỉ xác nhận truy cập được proxy, không kiểm tra quota hoặc khóa Gemini.

## Kết quả bản build ngày 06/12/2026

- APK `seemate-online-lan.apk`, 269.792.105 byte. SHA-256 `FF8603650F2374CA4C7A7CD67F097ACF21E8A2D717BC8F19BA71A75BF1E52A33`.
- Đã xác minh chữ ký APK, cấu hình chỉ mở HTTP cho `192.168.1.5`, URL trong cả ba ABI và đủ model đồ vật, tiền, giọng nói.
- Proxy trả `{"status":"ok"}` từ địa chỉ LAN khi kiểm tra trên PC. Bản proxy cập nhật sau khi đóng gói APK qua 8 kiểm thử.
- Người dùng xác nhận phân tích và tìm vật qua Gemini hoạt động trên Android thật. Nhận diện đồ vật, đọc văn bản và nhận diện tiền vẫn hoạt động khi tắt Wi-Fi.
- Còn chờ kiểm tra riêng JPEG gửi từ Android về màu sắc, chiều ảnh và phần giao diện trong khung ảnh.
