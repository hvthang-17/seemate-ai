# Phiếu thử camera trên Realme5i

Dùng phiếu riêng cho từng APK. Ô chưa thử không phải kết quả đạt.
Ghi APK/model SHA, thiết bị, ngày và cấu hình trước khi thử. Không ghi số sê-ri.

| Mệnh giá | Mặt trước | Mặt sau | Lặp cùng tờ | Đổi tờ | Ghi chú lỗi |
|---|---|---|---|---|---|
| 1,000 | Chưa thử | Chưa thử | Chưa thử | Chưa thử | |
| 2,000 | Chưa thử | Chưa thử | Chưa thử | Chưa thử | |
| 5,000 | Chưa thử | Chưa thử | Chưa thử | Chưa thử | |
| 10,000 | Chưa thử | Chưa thử | Chưa thử | Chưa thử | |
| 20,000 | Chưa thử | Chưa thử | Chưa thử | Chưa thử | |
| 50,000 | Chưa thử | Chưa thử | Chưa thử | Chưa thử | |
| 100,000 | Chưa thử | Chưa thử | Chưa thử | Chưa thử | |
| 200,000 | Chưa thử | Chưa thử | Chưa thử | Chưa thử | |
| 500,000 | Chưa thử | Chưa thử | Chưa thử | Chưa thử | |

Mỗi mặt thử ít nhất3lượt, đưa tờ ra khỏi khung giữa các lượt. Giữ một tờ rõ
trong khung, kiểm tra lời đọc và chữ hiển thị. Ghi đọc đúng, không đọc hoặc
đọc sai thành ba kết quả khác nhau. Không thay nhiều điều kiện cùng lúc.

Thử thêm tay trống/giấy/thẻ, hai tờ cùng lúc, xoay máy, tờ nhăn/che/chói,
Dừng khi đang nói, Tiếp tục, Nghe lại khi tờ đã rời khung, background/resume,
quyền camera bị thu hồi, thiếu giọng Việt offline và airplane mode.
Model có thể nhận ảnh/bản in tờ tiền như tiền; không xác thực thật/giả.
Phiếu nhanh này không thay dataset pilot360ảnh và negative100ảnh trong PRD.

Bản chẩn đoán dùng entrypoint `lib/main_banknote_evaluation.dart`, package riêng `.banknotespike`. Bấm Bắt đầu rồi đưa từng tờ vào; Dừng/Tiếp tục/Nghe lại kiểm soát giọng.

Với [bản tích hợp](integrated-test.md), chọn hoặc nói “Nhận diện tiền”. Chạm nhanh khung camera để dừng. Chọn lại chế độ hoặc nói “Tiếp tục đọc” để quét mới. Chỉ chấp nhận lặp mệnh giá sau khoảng 2 giây nếu khung hình mới vẫn xác nhận kết quả.
