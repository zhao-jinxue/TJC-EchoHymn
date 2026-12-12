# ============================================================
# EchoHymn 安装包冒烟验证 —— **自动提权启动器**
#
# 用途：本机 Cline / 终端不是管理员，而 tools\verify_installer.ps1 需要管理员
#       （安装包 PrivilegesRequired=admin，且要写 Program Files / 注册表）。
#
# 做法：用 Start-Process -Verb RunAs 拉起一个**提权的 pwsh**执行验证脚本，
#       全程输出重定向到 installer\verify_elevated_<时间戳>.log（*.log 已 gitignore）。
#       屏幕上会弹 UAC，请点「是」；点「否」则不会有任何改动。
#
# 用法（普通权限即可）：
#   pwsh -NoProfile -File tools\run_verify_installer_elevated.ps1
#   pwsh -NoProfile -File tools\run_verify_installer_elevated.ps1 -PurgeUserData
#   pwsh -NoProfile -File tools\run_verify_installer_elevated.ps1 -Wait      # 阻塞到跑完
#
# 跑完看日志最后几行：`== 结论 ==` 与 `exitcode=`。
# ============================================================
param(
    # 验证结束后清掉 %LOCALAPPDATA%\EchoHymn（数据包副本 + 解压素材，约 5.6 GB）
    # 默认不清（避免误删本机真实素材）
    [switch]$PurgeUserData,
    # 启动程序后等几秒再卸载（模拟"正在使用"）
    [int]$WaitAfterLaunchSec = 12,
    # 是否阻塞等待（默认 false：立即返回，便于从 Cline 里轮询日志）
    [switch]$Wait
)
$ErrorActionPreference = 'Stop'

$Root = 'E:\EchoHymn'
$Inner = Join-Path $Root 'tools\verify_installer.ps1'
if (-not (Test-Path $Inner)) { throw "找不到验证脚本：$Inner" }

$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$Log = Join-Path $Root "installer\verify_elevated_$Stamp.log"
$Wrapper = Join-Path $env:TEMP "eh_verify_elevated_$Stamp.ps1"

$purgeArg = if ($PurgeUserData) { ' -PurgeUserData' } else { '' }
$body = @"
`$ErrorActionPreference = 'Continue'
`$ProgressPreference = 'SilentlyContinue'
& '$Inner' -WaitAfterLaunchSec $WaitAfterLaunchSec$purgeArg *> '$Log'
"exitcode=`$LASTEXITCODE" | Out-File -Append -Encoding utf8 '$Log'
"@
Set-Content -LiteralPath $Wrapper -Value $body -Encoding UTF8

Write-Host '[*] 即将弹出 UAC 管理员授权，请点「是」...' -ForegroundColor Cyan
Write-Host "    验证脚本: $Inner"
Write-Host "    日志文件: $Log"
try {
    $p = Start-Process pwsh -Verb RunAs -PassThru -Wait:$Wait.IsPresent `
        -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $Wrapper)
} catch {
    Write-Host "[!] 提权被取消（UAC 点了「否」）：$($_.Exception.Message)" -ForegroundColor Yellow
    exit 2
}

if ($Wait) {
    Write-Host "[*] 已结束（exit=$($p.ExitCode)），日志: $Log" -ForegroundColor Green
} else {
    Write-Host '[*] 已在提权窗口后台执行，稍后用下面命令看进度/结论：' -ForegroundColor Green
    Write-Host "    Get-Content '$Log' -Tail 30"
}
