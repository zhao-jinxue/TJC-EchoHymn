# ============================================================
# EchoHymn 安装包构建脚本
# 流程: 取版本(pubspec) -> 定位 release -> 下载中文语言(缺则) ->
#       staging 组装 -> AES 加密 7z 载荷 -> ISCC 编译 -> SHA256
# 用法: pwsh -File tools/build_installer.ps1 [-ReleaseDir <目录名>] [-SkipPayload] [-IssOnly]
#       -IssOnly 增量模式：复用既有 installer/payload.7z 与 output/EchoHymn_Data_v*.7z，
#       只重新编译安装程序（改 .iss 后秒级迭代用；首次构建必须走完整流程）
# ============================================================
param(
    [string]$ReleaseDir = "",
    [switch]$SkipStaging = $false,
    [switch]$SkipPayload = $false,
    [switch]$IssOnly = $false
)
$ErrorActionPreference = "Stop"
. "C:\Users\小蔡爱金雪\.cline\scripts\Fix-Path.ps1"

$Root    = "E:\EchoHymn"
$InstDir = Join-Path $Root "installer"
$OutDir  = Join-Path $InstDir "output\windows"
$Stage   = Join-Path $InstDir "staging"
$Payload = Join-Path $InstDir "payload.7z"
$IslFile = Join-Path $InstDir "ChineseSimplified.isl"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# 1) 应用版本号：读 hymn_app/pubspec.yaml 的 version（去掉 +build 后缀）
$Pubspec = Get-Content (Join-Path $Root "hymn_app\pubspec.yaml") -Encoding UTF8
$AppVersion = ($Pubspec | Select-String -Pattern '^version:\s*([\d\.]+)' | Select-Object -First 1).Matches[0].Groups[1].Value
if (-not $AppVersion) { throw "无法从 pubspec.yaml 解析版本号" }
Write-Host "应用版本: $AppVersion"

# 2) 定位 release 包（默认取 `release\windows\` 下最新一个；旧布局 `release\` 兜底）
#    ⚠️ 2026-09-13 目录按平台分层后，Windows 产物在 release\windows\echohymn_win_*，
#    旧逻辑只找 release\ 根 → 返回空 → $RelPath 退化成整个 release\（会去 stage 全部平台产物）。
if (-not $ReleaseDir) {
    $winBase = Join-Path $Root "release\windows"
    $legacyLayout = $false
    if (-not (Test-Path $winBase)) {
        $winBase = Join-Path $Root "release"
        $legacyLayout = $true
    }
    $latest = Get-ChildItem $winBase -Directory -Filter "echohymn_win_*" |
        Sort-Object Name -Descending | Select-Object -First 1
    if (-not $latest) {
        throw "未找到 Windows release 目录（$winBase\echohymn_win_*）——请先发布，或显式传 -ReleaseDir"
    }
    $ReleaseDir = if ($legacyLayout) { $latest.Name } else { "windows\$($latest.Name)" }
}
$RelPath = Join-Path $Root "release\$ReleaseDir"
if (-not (Test-Path $RelPath)) { throw "release 目录不存在: $RelPath" }
# 防御：必须是「单个 release 目录」（含 data 子目录），否则会误 stage 整棵 release 树
if (-not (Test-Path (Join-Path $RelPath "data"))) {
    throw "release 目录缺少 data 子目录（-ReleaseDir 需指向单个产物目录，如 windows\echohymn_win_<时间戳>_<sha>）: $RelPath"
}
Write-Host "载荷来源: $RelPath"

# 3) 简体中文语言文件（仓库内已固化官方 6.5.0+ 简体中文 isl，维护者 Zhenghan Yang/Kira；
#    正常构建不会走到下载分支。旧离线生成器 make_chinese_isl.py 因产生半翻译混合体已删除）
if (-not (Test-Path $IslFile)) {
    Write-Host "下载 ChineseSimplified.isl ..."
    $rawUrl = "https://raw.githubusercontent.com/jrsoftware/issrc/refs/heads/main/Files/Languages/ChineseSimplified.isl"
    $urls = @("https://gh-proxy.com/$rawUrl", $rawUrl)
    $ok = $false
    foreach ($u in $urls) {
        try { curl.exe -sSL --connect-timeout 15 -o $IslFile $u; if ((Test-Path $IslFile) -and ((Get-Item $IslFile).Length -gt 20KB)) { $ok = $true; break } } catch {}
    }
    if (-not $ok) { throw "中文语言文件获取失败——请手动放置 $IslFile（官方源: https://jrsoftware.org/files/istrans/）后重试" }
    # 官方源无 BOM，ISCC 要求非 ASCII 语言文件带 UTF-8 BOM
    $islBytes = [System.IO.File]::ReadAllBytes($IslFile)
    if ($islBytes[0] -ne 0xEF) { [System.IO.File]::WriteAllBytes($IslFile, ([byte[]](0xEF,0xBB,0xBF) + $islBytes)) }
}

# 3.5) 安装程序图标（取应用 exe 同源图标）
$AppIco = Join-Path $Root "hymn_app\windows\runner\resources\app_icon.ico"
if (-not (Test-Path $AppIco)) { throw "应用图标不存在: $AppIco" }
Copy-Item $AppIco (Join-Path $InstDir "app_icon.ico") -Force

# 4) 数据包（2026-12-11：单「加密 EchoHymn_Data.7z」→ 5 个明文 zip）
#    来源: installer\output\android（tools\build_android_media_packs.py 产出，Android / Windows 共用）
#    分发: 5 个 zip 与安装包同目录；安装时 iss 复制到 {localappdata}\EchoHymn\packs 并解压到
#          {localappdata}\EchoHymn\data（包内已含 Hymn_Downloads/ 前缀）
#    ⚠ 包名必须与 installer\echohymn.iss 的 EhPackName() 一一对应
$PackNames = @('scores-all', 'piano-0-237', 'piano-238-474', 'vocal-part1', 'vocal-part2', 'chords-all')
$PackSrc   = Join-Path $Root "installer\output\android"
$PackFiles = @()
foreach ($pn in $PackNames) {
    $src = Join-Path $PackSrc "$pn.zip"
    if (-not (Test-Path $src)) {
        throw "缺少数据包: $src（请先跑 python tools\build_android_media_packs.py）"
    }
    $PackFiles += $src
}
$PackBytes = ($PackFiles | ForEach-Object { (Get-Item $_).Length } | Measure-Object -Sum).Sum
# 用户目录要同时容纳「数据包副本」与「解压后的素材」→ 磁盘检查按 2 倍计
$DataBytes = [int64]($PackBytes * 2)
$DataGBStr = "$([math]::Round($DataBytes / 1GB, 1))"
Write-Host ("数据包: {0} 个，合计 {1} GB（副本 + 解压约需 {2} GB）" -f $PackNames.Count, [math]::Round($PackBytes / 1GB, 2), [math]::Round($DataBytes / 1GB, 1))

# 5) staging 组装（**仅主程序**：素材由 5 个数据包提供；-SkipStaging 复用现有暂存区）
if ($IssOnly) {
    # 增量模式：不重打载荷，复用既有主载荷；数据包在第 8 步就位
    if (-not (Test-Path $Payload)) { throw "-IssOnly 需要已存在的 $Payload（请先完整构建一次）" }
    Write-Host "增量模式：复用主载荷，仅重编译安装程序"
}
elseif (-not $SkipStaging) {
    python (Join-Path $InstDir "prepare_staging.py") $RelPath $Stage
    if ($LASTEXITCODE -ne 0) { throw "staging 组装失败" }
} elseif (-not (Test-Path $Stage)) {
    throw "-SkipStaging 但 staging 不存在"
}

# 6) 7z 主载荷（**不加密**，只含程序文件；-SkipPayload 跳过重打包；-IssOnly 必然跳过）
if (-not $SkipPayload -and -not $IssOnly) {
    python (Join-Path $InstDir "make_payload.py") $Stage $Payload
    if ($LASTEXITCODE -ne 0) { throw "主载荷打包失败" }
    Remove-Item $Stage -Recurse -Force   # 载荷已生成，暂存区即删防污染
}

# 7) 编译安装程序（ISCC；iss 需 UTF-8 BOM 以正确显示中文）
$Iscc = @(
    "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
    "C:\Program Files\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $Iscc) { throw "未找到 ISCC.exe——请先安装 Inno Setup 6" }

$IssFile = Join-Path $InstDir "echohymn.iss"
$issText = Get-Content $IssFile -Raw -Encoding UTF8
[System.IO.File]::WriteAllText($IssFile, $issText, (New-Object System.Text.UTF8Encoding($true)))

# 载荷为已压缩数据，Inno 再压缩无收益且巨慢——用 store（none）
$PayloadInfo = Get-Item $Payload
& $Iscc "/DAppVersion=$AppVersion" "/DComp=none" `
    "/DPayloadBytes=$($PayloadInfo.Length)" "/DPayloadMBStr=$([math]::Round($PayloadInfo.Length/1MB))" `
    "/DDataBytes=$DataBytes" "/DDataGBStr=$DataGBStr" $IssFile
if ($LASTEXITCODE -ne 0) { throw "ISCC 编译失败" }

# 8) 数据包就位到输出目录（与安装包同目录分发；同卷用硬链接，避免多占 2.8 GB）
foreach ($pn in $PackNames) {
    $srcPath = Join-Path $PackSrc "$pn.zip"
    $dstPath = Join-Path $OutDir "$pn.zip"
    Remove-Item $dstPath -Force -ErrorAction SilentlyContinue
    try {
        New-Item -ItemType HardLink -Path $dstPath -Target $srcPath -ErrorAction Stop | Out-Null
    } catch {
        Copy-Item $srcPath $dstPath -Force
    }
}

# 9) 产出 SHA256（安装包 + 5 个数据包 → 单个 SHA256SUMS.txt）
$SetupExe = Join-Path $OutDir "EchoHymn_Setup_v$AppVersion.exe"
if (-not (Test-Path $SetupExe)) { throw "编译成功但未找到产物: $SetupExe" }
$sums = @()
foreach ($f in (@($SetupExe) + ($PackNames | ForEach-Object { Join-Path $OutDir "$_.zip" }))) {
    $h = (Get-FileHash $f -Algorithm SHA256).Hash
    $sums += "$h  $(Split-Path $f -Leaf)"
    Write-Host "SHA256 $(Split-Path $f -Leaf): $h"
}
$sums | Set-Content (Join-Path $OutDir "SHA256SUMS.txt") -Encoding ASCII

$sizeMB = [math]::Round((Get-Item $SetupExe).Length / 1MB, 1)
Write-Host ""
Write-Host "══════════════════════════════════════════"
Write-Host " 安装包构建完成（主体 + $($PackNames.Count) 个数据包）"
Write-Host "  安装包: $SetupExe（$sizeMB MB）"
Write-Host "  数据包: $($PackNames.Count) 个，合计 $([math]::Round($PackBytes/1GB,2)) GB（同目录分发的 zip）"
Write-Host "  分发时 6 个文件须置于同一目录（另附 SHA256SUMS.txt）"
Write-Host "══════════════════════════════════════════"
