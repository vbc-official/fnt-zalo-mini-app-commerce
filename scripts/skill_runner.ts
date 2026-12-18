import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
