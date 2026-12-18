<#
.SYNOPSIS
PowerShell runner for standalone skill repository fnt-zalo-mini-app-commerce.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/fnt-zalo-mini-app-commerce'
)

$ErrorActionPreference = 'Stop'
$SkillId = '409'
$SkillSlug = 'fnt-zalo-mini-app-commerce'
$RepoUrl = 'https://github.com/vbc-official/fnt-zalo-mini-app-commerce.git'

$RequiredInputs = @(
    @{ Field = 'Thông tin Zalo Mini App & OA liên kết'; Detail = 'Mini App ID, App Secret Key và Zalo Official Account (OA) đã liên kết chính thức.' },
    @{ Field = 'API Backend thương mại hiện có'; Detail = 'Các endpoint sản phẩm, giỏ hàng, khuyến mãi, tạo đơn và tra cứu khách hàng.' },
    @{ Field = 'Phương thức thanh toán sử dụng'; Detail = 'ZaloPay, COD, chuyển khoản VietQR hoặc cổng thanh toán tích hợp qua Checkout SDK.' },
    @{ Field = 'Cấu hình quyền (Permissions)'; Detail = 'Danh sách quyền cần xin người dùng: scope.userInfo, scope.userPhonenumber, scope.userLocation.' }
)
$Checklist = @(
    'Sơ đồ luồng xác thực JWT nội bộ kết hợp Zalo Access Token và appsecret_proof.',
    'API Backend giải mã số điện thoại/vị trí và xử lý webhook Zalo Checkout SDK.',
    'Giao diện Mini App đáp ứng guideline ZMP UI và xử lý graceful fallback khi từ chối quyền.',
    'Checklist kiểm duyệt phát hành (Review Guideline) của Zalo Mini App.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Kiến trúc và triển khai bán hàng trên Zalo Mini App kết nối hệ thống nội bộ'
            Category = 'Tích hợp Web/App & Fintech Việt Nam'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
