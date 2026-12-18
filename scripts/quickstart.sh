#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="409"
SKILL_SLUG="fnt-zalo-mini-app-commerce"
REPO_URL="https://github.com/vbc-official/fnt-zalo-mini-app-commerce.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Thông tin Zalo Mini App & OA liên kết" "Mini App ID, App Secret Key và Zalo Official Account (OA) đã liên kết chính thức."
  printf '  - %s: %s\n' "API Backend thương mại hiện có" "Các endpoint sản phẩm, giỏ hàng, khuyến mãi, tạo đơn và tra cứu khách hàng."
  printf '  - %s: %s\n' "Phương thức thanh toán sử dụng" "ZaloPay, COD, chuyển khoản VietQR hoặc cổng thanh toán tích hợp qua Checkout SDK."
  printf '  - %s: %s\n' "Cấu hình quyền (Permissions)" "Danh sách quyền cần xin người dùng: scope.userInfo, scope.userPhonenumber, scope.userLocation."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Sơ đồ luồng xác thực JWT nội bộ kết hợp Zalo Access Token và appsecret_proof."
  printf '%s\n' "2. [ ] API Backend giải mã số điện thoại/vị trí và xử lý webhook Zalo Checkout SDK."
  printf '%s\n' "3. [ ] Giao diện Mini App đáp ứng guideline ZMP UI và xử lý graceful fallback khi từ chối quyền."
  printf '%s\n' "4. [ ] Checklist kiểm duyệt phát hành (Review Guideline) của Zalo Mini App."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Thiết lập luồng định danh người dùng (Silent Login)"
  printf '   - %s\n' "Ở phía Mini App, gọi zmp-sdk getAccessToken() và getUserID() để lấy token phiên Zalo gửi lên Backend."
  printf '   - %s\n' "Backend xác minh token qua Graph API của Zalo (graph.zalo.me/v2.0/me) bằng access_token + appsecret_proof (HMAC-SHA256), ánh xạ zalo_id với user nội bộ và cấp JWT riêng."
  printf '%s\n' "2. Triển khai xin quyền và giải mã số điện thoại an toàn"
  printf '   - %s\n' "Hiển thị giải thích rõ lý do trước khi gọi authorize({ scopes: ['scope.userPhonenumber'] }) và gọi getPhoneNumber() để nhận token tạm."
  printf '   - %s\n' "Gửi token tạm lên Backend gọi graph.zalo.me/v2.0/me/info kèm secret_key để giải mã số điện thoại thật, tuyệt đối không giải mã ở client."
  printf '%s\n' "3. Xây dựng luồng giỏ hàng, đặt đơn và Zalo Checkout SDK"
  printf '   - %s\n' "Đồng bộ giỏ hàng, áp dụng mã giảm giá và tính phí vận chuyển qua API Backend trước khi tạo phiên thanh toán."
  printf '   - %s\n' "Tích hợp CheckoutSDK.createOrder trên Mini App (nếu dùng thanh toán tích hợp Zalo) và lắng nghe sự kiện Payment.onPaymentSuccess hoặc webhook từ Backend."
  printf '%s\n' "4. Xác thực Callback thanh toán và cập nhật đơn hàng"
  printf '   - %s\n' "Backend tiếp nhận notifyUrl từ Zalo Checkout SDK, kiểm tra chữ ký MAC (HMAC-SHA256 với Private Key của Mini App) và số tiền trước khi chốt đơn."
  printf '   - %s\n' "Cập nhật trạng thái đơn hàng, trừ tồn kho và phát sự kiện gửi tin ZNS/OA xác nhận đơn cho người mua."
  printf '%s\n' "5. Tối ưu hiệu năng bundle và chuẩn bị kiểm duyệt Zalo"
  printf '   - %s\n' "Tối ưu kích thước gói code (code splitting, nén ảnh WebP/CDN) để đảm bảo thời gian mở Mini App nhanh trên mạng 4G."
  printf '   - %s\n' "Rà soát checklist kiểm duyệt Zalo: có trang chính sách bảo mật, nút quan tâm OA hợp lệ, không thu thập thông tin thừa và xử lý mượt khi user từ chối cấp quyền."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "appsecret_proof = HMAC-SHA256(access_token, app_secret_key) phải được tính ở phía Backend cho các cuộc gọi Zalo Graph API."
  printf '  * %s\n' "Số điện thoại và tọa độ lấy từ ZMP SDK trả về dạng token mã hóa; chỉ Backend mới được phép đổi token này sang dữ liệu thật."
  printf '  * %s\n' "Luôn thiết kế luồng fallback nhập tay số điện thoại/địa chỉ nếu người dùng từ chối cấp quyền trên popup Zalo."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
