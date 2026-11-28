<#
.SYNOPSIS
    从 hymn_app/pubspec.yaml 生成应用版本常量（**版本号单源**）。

.DESCRIPTION
    项目规则：版本号单源 = `hymn_app/pubspec.yaml` 的 `version: <x.y.z>+<build>`。

    「关于」页等 UI 需要的版本号由本脚本写入 `hymn_app/lib/generated/app_version.dart`，
    避免页面里再出现硬编码（历史问题：关于页长期显示 `v1.8.5（build 1）`，见
    `hymn_app/test/android/reports/LITE_HI_TEST_REPORT_2026-11-28.md` §七 / I06）。

    生成文件**已入库**，所以 `flutter analyze` / `flutter test` 不需要先跑本脚本；
    但**构建 / 发布前**必须跑一次以同步版本号（`tools\build_android_release.ps1` 与
    `tools\publish_all.ps1` 已内置调用）。

.PARAMETER Check
    只校验不写文件；与 pubspec 不一致时 exit 1（供自检 / CI 使用）。

.EXAMPLE
    pwsh -NoProfile -File tools\gen_app_version.ps1
    pwsh -NoProfile -File tools\gen_app_version.ps1 -Check
#>
param(
    [string]$Pubspec = '',
    [string]$OutFile = '',
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not $Pubspec) { $Pubspec = Join-Path $Root 'hymn_app\pubspec.yaml' }
if (-not $OutFile) { $OutFile = Join-Path $Root 'hymn_app\lib\generated\app_version.dart' }
if (-not (Test-Path -LiteralPath $Pubspec)) { throw "pubspec 不存在：$Pubspec" }

$line = @(Get-Content -LiteralPath $Pubspec -Encoding UTF8 | Where-Object { $_ -match '^version:\s*' })
if ($line.Count -eq 0) { throw "pubspec 缺少 version 字段：$Pubspec" }
if ($line[0] -notmatch '^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+([0-9]+))?') {
    throw "无法解析 version 字段：$($line[0])"
}
$version = $Matches[1]
$build = if ($Matches[2]) { [int]$Matches[2] } else { 0 }

# 注意：内容里不要出现反引号（PowerShell 双引号 here-string 会把反引号当转义符）
$content = @"
// 自动生成（tools/gen_app_version.ps1）—— 请勿手改。
// 版本号单源 = hymn_app/pubspec.yaml 的 version 字段。

/// 应用版本号（pubspec version 的主版本段，如 1.9.12）
const String kAppVersion = '$version';

/// 构建号（pubspec version 的 +N；未写则为 0）
const int kAppBuild = $build;
"@

$dir = Split-Path -Parent $OutFile
if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
$utf8 = New-Object System.Text.UTF8Encoding($false)
$existing = if (Test-Path -LiteralPath $OutFile) { [System.IO.File]::ReadAllText($OutFile, $utf8) } else { '' }

if ($Check) {
    if ($existing -ne $content) {
        Write-Host "[NG] 版本常量与 pubspec 不一致：$OutFile" -ForegroundColor Red
        Write-Host '     → 跑 pwsh -NoProfile -File tools\gen_app_version.ps1 重新生成后提交' -ForegroundColor Yellow
        exit 1
    }
    Write-Host "[OK] 版本常量与 pubspec 一致：v$version+$build" -ForegroundColor Green
    exit 0
}

if ($existing -eq $content) {
    Write-Host "[OK] 版本常量已是最新：v$version+$build" -ForegroundColor Green
    exit 0
}

[System.IO.File]::WriteAllText($OutFile, $content, $utf8)
Write-Host "[OK] 已生成 $OutFile（v$version+$build）" -ForegroundColor Green
