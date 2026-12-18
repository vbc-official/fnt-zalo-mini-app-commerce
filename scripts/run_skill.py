#!/usr/bin/env python3
"""Python runner and input validator for fnt-zalo-mini-app-commerce."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "409",
  "slug": "fnt-zalo-mini-app-commerce",
  "title": "Kiến trúc và triển khai bán hàng trên Zalo Mini App kết nối hệ thống nội bộ",
  "description": "Thiết kế kiến trúc kỹ thuật cho ứng dụng thương mại trên Zalo Mini App (ZMP SDK), bao gồm luồng xác thực người dùng, xin quyền số điện thoại, tích hợp Zalo Checkout SDK, đồng bộ đơn hàng và đẩy thông báo OA.",
  "category": "Tích hợp Web/App & Fintech Việt Nam",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Thông tin Zalo Mini App & OA liên kết",
      "detail": "Mini App ID, App Secret Key và Zalo Official Account (OA) đã liên kết chính thức."
    },
    {
      "field": "API Backend thương mại hiện có",
      "detail": "Các endpoint sản phẩm, giỏ hàng, khuyến mãi, tạo đơn và tra cứu khách hàng."
    },
    {
      "field": "Phương thức thanh toán sử dụng",
      "detail": "ZaloPay, COD, chuyển khoản VietQR hoặc cổng thanh toán tích hợp qua Checkout SDK."
    },
    {
      "field": "Cấu hình quyền (Permissions)",
      "detail": "Danh sách quyền cần xin người dùng: scope.userInfo, scope.userPhonenumber, scope.userLocation."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Thiết lập luồng định danh người dùng (Silent Login)",
      "actions": [
        "Ở phía Mini App, gọi zmp-sdk getAccessToken() và getUserID() để lấy token phiên Zalo gửi lên Backend.",
        "Backend xác minh token qua Graph API của Zalo (graph.zalo.me/v2.0/me) bằng access_token + appsecret_proof (HMAC-SHA256), ánh xạ zalo_id với user nội bộ và cấp JWT riêng."
      ]
    },
    {
      "stepTitle": "Triển khai xin quyền và giải mã số điện thoại an toàn",
      "actions": [
        "Hiển thị giải thích rõ lý do trước khi gọi authorize({ scopes: ['scope.userPhonenumber'] }) và gọi getPhoneNumber() để nhận token tạm.",
        "Gửi token tạm lên Backend gọi graph.zalo.me/v2.0/me/info kèm secret_key để giải mã số điện thoại thật, tuyệt đối không giải mã ở client."
      ]
    },
    {
      "stepTitle": "Xây dựng luồng giỏ hàng, đặt đơn và Zalo Checkout SDK",
      "actions": [
        "Đồng bộ giỏ hàng, áp dụng mã giảm giá và tính phí vận chuyển qua API Backend trước khi tạo phiên thanh toán.",
        "Tích hợp CheckoutSDK.createOrder trên Mini App (nếu dùng thanh toán tích hợp Zalo) và lắng nghe sự kiện Payment.onPaymentSuccess hoặc webhook từ Backend."
      ]
    },
    {
      "stepTitle": "Xác thực Callback thanh toán và cập nhật đơn hàng",
      "actions": [
        "Backend tiếp nhận notifyUrl từ Zalo Checkout SDK, kiểm tra chữ ký MAC (HMAC-SHA256 với Private Key của Mini App) và số tiền trước khi chốt đơn.",
        "Cập nhật trạng thái đơn hàng, trừ tồn kho và phát sự kiện gửi tin ZNS/OA xác nhận đơn cho người mua."
      ]
    },
    {
      "stepTitle": "Tối ưu hiệu năng bundle và chuẩn bị kiểm duyệt Zalo",
      "actions": [
        "Tối ưu kích thước gói code (code splitting, nén ảnh WebP/CDN) để đảm bảo thời gian mở Mini App nhanh trên mạng 4G.",
        "Rà soát checklist kiểm duyệt Zalo: có trang chính sách bảo mật, nút quan tâm OA hợp lệ, không thu thập thông tin thừa và xử lý mượt khi user từ chối cấp quyền."
      ]
    }
  ],
  "rules": [
    "appsecret_proof = HMAC-SHA256(access_token, app_secret_key) phải được tính ở phía Backend cho các cuộc gọi Zalo Graph API.",
    "Số điện thoại và tọa độ lấy từ ZMP SDK trả về dạng token mã hóa; chỉ Backend mới được phép đổi token này sang dữ liệu thật.",
    "Luôn thiết kế luồng fallback nhập tay số điện thoại/địa chỉ nếu người dùng từ chối cấp quyền trên popup Zalo."
  ],
  "pitfalls": [
    "Đặt App Secret Key ngay trong mã nguồn frontend của Mini App làm lộ khóa bảo mật.",
    "Ép người dùng cấp quyền số điện thoại ngay lúc mới mở app khiến tỷ lệ thoát cao và dễ bị đội kiểm duyệt Zalo từ chối.",
    "Không xử lý trường hợp người dùng thanh toán xong trên app ví nhưng không quay lại trang kết quả của Mini App."
  ],
  "checklist": [
    "Sơ đồ luồng xác thực JWT nội bộ kết hợp Zalo Access Token và appsecret_proof.",
    "API Backend giải mã số điện thoại/vị trí và xử lý webhook Zalo Checkout SDK.",
    "Giao diện Mini App đáp ứng guideline ZMP UI và xử lý graceful fallback khi từ chối quyền.",
    "Checklist kiểm duyệt phát hành (Review Guideline) của Zalo Mini App."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
