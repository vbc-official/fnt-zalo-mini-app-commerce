---
name: fnt-zalo-mini-app-commerce
description: >-
  Kích hoạt khi: Doanh nghiệp muốn triển khai kênh bán hàng, tích điểm thành viên (loyalty) hoặc đặt lịch ngay trên hệ sinh thái Zalo Mini App. Thiết kế kiến trúc kỹ thuật cho ứng dụng thương mại trên Zalo Mini App (ZMP SDK), bao gồm luồng xác thực người dùng, xin quyền số điện thoại, tích hợp Zalo Checkout SDK, đồng bộ đơn hàng và đẩy thông báo OA. Đầu ra: Sơ đồ luồng xác thực JWT nội bộ kết hợp Zalo Access Token và appsecret_proof.
---

# Kiến trúc và triển khai bán hàng trên Zalo Mini App kết nối hệ thống nội bộ

> **Nhóm chuyên môn:** Tích hợp Web/App & Fintech Việt Nam | **Repository:** `vbc-official/fnt-zalo-mini-app-commerce`

## 1. Khi nào kích hoạt
- Doanh nghiệp muốn triển khai kênh bán hàng, tích điểm thành viên (loyalty) hoặc đặt lịch ngay trên hệ sinh thái Zalo Mini App.
- Cần kết nối frontend Zalo Mini App (React/ZMP UI) với hệ thống backend quản lý đơn hàng và kho hiện có.
- Cần triển khai đúng quy trình xin số điện thoại, địa chỉ người dùng và thanh toán theo chính sách kiểm duyệt của Zalo.

## 2. Căn cứ pháp lý & Chuẩn nghiệp vụ
- Tài liệu phát triển Zalo Mini App (mini.zalo.me) và bộ thư viện zmp-sdk, zmp-ui.
- Chính sách bảo mật dữ liệu người dùng Zalo: lấy số điện thoại và vị trí qua token tạm thời (getPhoneNumber / getLocation) giải mã ở phía Backend bằng Secret Key.
- Quy định tích hợp Zalo Checkout SDK và các phương thức thanh toán được duyệt trên Mini App.

## 3. Dữ liệu đầu vào cần thu thập
| Thông tin cần có | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Thông tin Zalo Mini App & OA liên kết** | Mini App ID, App Secret Key và Zalo Official Account (OA) đã liên kết chính thức. |
| **API Backend thương mại hiện có** | Các endpoint sản phẩm, giỏ hàng, khuyến mãi, tạo đơn và tra cứu khách hàng. |
| **Phương thức thanh toán sử dụng** | ZaloPay, COD, chuyển khoản VietQR hoặc cổng thanh toán tích hợp qua Checkout SDK. |
| **Cấu hình quyền (Permissions)** | Danh sách quyền cần xin người dùng: scope.userInfo, scope.userPhonenumber, scope.userLocation. |

## 4. Quy trình thực hiện từng bước
### Bước 1: Thiết lập luồng định danh người dùng (Silent Login)
  - Ở phía Mini App, gọi zmp-sdk getAccessToken() và getUserID() để lấy token phiên Zalo gửi lên Backend.
  - Backend xác minh token qua Graph API của Zalo (graph.zalo.me/v2.0/me) bằng access_token + appsecret_proof (HMAC-SHA256), ánh xạ zalo_id với user nội bộ và cấp JWT riêng.

### Bước 2: Triển khai xin quyền và giải mã số điện thoại an toàn
  - Hiển thị giải thích rõ lý do trước khi gọi authorize({ scopes: ['scope.userPhonenumber'] }) và gọi getPhoneNumber() để nhận token tạm.
  - Gửi token tạm lên Backend gọi graph.zalo.me/v2.0/me/info kèm secret_key để giải mã số điện thoại thật, tuyệt đối không giải mã ở client.

### Bước 3: Xây dựng luồng giỏ hàng, đặt đơn và Zalo Checkout SDK
  - Đồng bộ giỏ hàng, áp dụng mã giảm giá và tính phí vận chuyển qua API Backend trước khi tạo phiên thanh toán.
  - Tích hợp CheckoutSDK.createOrder trên Mini App (nếu dùng thanh toán tích hợp Zalo) và lắng nghe sự kiện Payment.onPaymentSuccess hoặc webhook từ Backend.

### Bước 4: Xác thực Callback thanh toán và cập nhật đơn hàng
  - Backend tiếp nhận notifyUrl từ Zalo Checkout SDK, kiểm tra chữ ký MAC (HMAC-SHA256 với Private Key của Mini App) và số tiền trước khi chốt đơn.
  - Cập nhật trạng thái đơn hàng, trừ tồn kho và phát sự kiện gửi tin ZNS/OA xác nhận đơn cho người mua.

### Bước 5: Tối ưu hiệu năng bundle và chuẩn bị kiểm duyệt Zalo
  - Tối ưu kích thước gói code (code splitting, nén ảnh WebP/CDN) để đảm bảo thời gian mở Mini App nhanh trên mạng 4G.
  - Rà soát checklist kiểm duyệt Zalo: có trang chính sách bảo mật, nút quan tâm OA hợp lệ, không thu thập thông tin thừa và xử lý mượt khi user từ chối cấp quyền.

## 5. Công thức & Quy tắc kiểm soát
- appsecret_proof = HMAC-SHA256(access_token, app_secret_key) phải được tính ở phía Backend cho các cuộc gọi Zalo Graph API.
- Số điện thoại và tọa độ lấy từ ZMP SDK trả về dạng token mã hóa; chỉ Backend mới được phép đổi token này sang dữ liệu thật.
- Luôn thiết kế luồng fallback nhập tay số điện thoại/địa chỉ nếu người dùng từ chối cấp quyền trên popup Zalo.

## 6. Lỗi thường gặp & Checklist nghiệm thu
### Lỗi thực tế cần tránh
- [!] Đặt App Secret Key ngay trong mã nguồn frontend của Mini App làm lộ khóa bảo mật.
- [!] Ép người dùng cấp quyền số điện thoại ngay lúc mới mở app khiến tỷ lệ thoát cao và dễ bị đội kiểm duyệt Zalo từ chối.
- [!] Không xử lý trường hợp người dùng thanh toán xong trên app ví nhưng không quay lại trang kết quả của Mini App.

### Checklist đầu ra bắt buộc
- [ ] Sơ đồ luồng xác thực JWT nội bộ kết hợp Zalo Access Token và appsecret_proof.
- [ ] API Backend giải mã số điện thoại/vị trí và xử lý webhook Zalo Checkout SDK.
- [ ] Giao diện Mini App đáp ứng guideline ZMP UI và xử lý graceful fallback khi từ chối quyền.
- [ ] Checklist kiểm duyệt phát hành (Review Guideline) của Zalo Mini App.
