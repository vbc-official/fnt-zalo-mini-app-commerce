# Kiến trúc và triển khai bán hàng trên Zalo Mini App kết nối hệ thống nội bộ

> **Nhóm chuyên môn:** Tích hợp Web/App & Fintech Việt Nam | **Kho độc lập:** `vbc-official/fnt-zalo-mini-app-commerce` | **Giấy phép:** MIT

Thiết kế kiến trúc kỹ thuật cho ứng dụng thương mại trên Zalo Mini App (ZMP SDK), bao gồm luồng xác thực người dùng, xin quyền số điện thoại, tích hợp Zalo Checkout SDK, đồng bộ đơn hàng và đẩy thông báo OA.

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Kiến trúc và triển khai bán hàng trên Zalo Mini App kết nối hệ thống nội bộ** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Doanh nghiệp muốn triển khai kênh bán hàng, tích điểm thành viên (loyalty) hoặc đặt lịch ngay trên hệ sinh thái Zalo Mini App.
- Cần kết nối frontend Zalo Mini App (React/ZMP UI) với hệ thống backend quản lý đơn hàng và kho hiện có.
- Cần triển khai đúng quy trình xin số điện thoại, địa chỉ người dùng và thanh toán theo chính sách kiểm duyệt của Zalo.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `fnt-zalo-mini-app-commerce` để thực hiện: Kiến trúc và triển khai bán hàng trên Zalo Mini App kết nối hệ thống nội bộ."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Kiến trúc và triển khai bán hàng trên Zalo Mini App kết nối hệ thống nội bộ."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Kiến trúc và triển khai bán hàng trên Zalo Mini App kết nối hệ thống nội bộ."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Tài liệu phát triển Zalo Mini App (mini.zalo.me) và bộ thư viện zmp-sdk, zmp-ui.
- Chính sách bảo mật dữ liệu người dùng Zalo: lấy số điện thoại và vị trí qua token tạm thời (getPhoneNumber / getLocation) giải mã ở phía Backend bằng Secret Key.
- Quy định tích hợp Zalo Checkout SDK và các phương thức thanh toán được duyệt trên Mini App.

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Thông tin Zalo Mini App & OA liên kết** | Mini App ID, App Secret Key và Zalo Official Account (OA) đã liên kết chính thức. |
| **API Backend thương mại hiện có** | Các endpoint sản phẩm, giỏ hàng, khuyến mãi, tạo đơn và tra cứu khách hàng. |
| **Phương thức thanh toán sử dụng** | ZaloPay, COD, chuyển khoản VietQR hoặc cổng thanh toán tích hợp qua Checkout SDK. |
| **Cấu hình quyền (Permissions)** | Danh sách quyền cần xin người dùng: scope.userInfo, scope.userPhonenumber, scope.userLocation. |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Thông tin Zalo Mini App & OA liên kết": "<Mini App ID, App Secret Key và Zalo Official Acc>",
  "API Backend thương mại hiện có": "<Các endpoint sản phẩm, giỏ hàng, khuyến mãi, tạo>",
  "Phương thức thanh toán sử dụng": "<ZaloPay, COD, chuyển khoản VietQR hoặc cổng than>",
  "Cấu hình quyền (Permissions)": "<Danh sách quyền cần xin người dùng: scope.userIn>"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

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

## 6. Công thức, Định mức & Quy tắc kiểm soát

- appsecret_proof = HMAC-SHA256(access_token, app_secret_key) phải được tính ở phía Backend cho các cuộc gọi Zalo Graph API.
- Số điện thoại và tọa độ lấy từ ZMP SDK trả về dạng token mã hóa; chỉ Backend mới được phép đổi token này sang dữ liệu thật.
- Luôn thiết kế luồng fallback nhập tay số điện thoại/địa chỉ nếu người dùng từ chối cấp quyền trên popup Zalo.

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] Đặt App Secret Key ngay trong mã nguồn frontend của Mini App làm lộ khóa bảo mật.
- [!] Ép người dùng cấp quyền số điện thoại ngay lúc mới mở app khiến tỷ lệ thoát cao và dễ bị đội kiểm duyệt Zalo từ chối.
- [!] Không xử lý trường hợp người dùng thanh toán xong trên app ví nhưng không quay lại trang kết quả của Mini App.

### Checklist đầu ra bắt buộc
- [ ] Sơ đồ luồng xác thực JWT nội bộ kết hợp Zalo Access Token và appsecret_proof.
- [ ] API Backend giải mã số điện thoại/vị trí và xử lý webhook Zalo Checkout SDK.
- [ ] Giao diện Mini App đáp ứng guideline ZMP UI và xử lý graceful fallback khi từ chối quyền.
- [ ] Checklist kiểm duyệt phát hành (Review Guideline) của Zalo Mini App.

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/fnt-zalo-mini-app-commerce.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\fnt-zalo-mini-app-commerce` (Windows) hoặc `~/.gemini/config/plugins/fnt-zalo-mini-app-commerce` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/fnt-zalo-mini-app-commerce/` vào `.agents/skills/fnt-zalo-mini-app-commerce` hoặc `.claude/skills/fnt-zalo-mini-app-commerce`.

### Cấu trúc tệp trong Repository
```text
fnt-zalo-mini-app-commerce/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/fnt-zalo-mini-app-commerce/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
