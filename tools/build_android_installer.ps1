<#
.SYNOPSIS
    Android installer 产物（主体 APK + 三类数据包 × 两半）→ installer\output\android\

.DESCRIPTION
    2026-11-13 用户定稿：
      - **主体 APK**：只含程序 + 数据库（无素材），运行时按前十首检测切换 UI
      - **数据包**：扫描图 / 人声 / 钢琴，各拆成 0-237 与 238-474 两半（每个 <2GB）

    用法：
        pwsh -NoProfile -File tools\build_android_installer.ps1
        pwsh -NoProfile -File tools\build_android_installer.ps1 -SkipPacks   # 只打包 APK
        pwsh -NoProfile -File tools\build_android_installer.ps1 -Apk path\to\app-full-release.apk
#>
param(
    [string]$Apk = '',
    [switch]$SkipPacks
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$OutDir = Join-Path $Root 'installer\output\android'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# ---- 1. 主体 APK ----
if (-not $Apk) {
    $Apk = Join-Path $Root 'hymn_app\build\app\outputs\flutter-apk\app-full-release.apk'
}
if (-not (Test-Path $Apk)) {
    throw "APK 不存在：$Apk（请先跑 tools\build_android_release.ps1 -Variant full）"
}

# 主体包必须是 **full flavor**（applicationId = com.echohymn.app）。
# 2026-12-30 事故（v2.1.5）：误把 lite flavor 的包当主体包发出去 —— 该包 applicationId 是
# `com.echohymn.app.lite`，且 `--dart-define=AUDIO_VARIANT=lite` → main() 里判 kHasAudio=false →
# **媒体会话 / 前台服务 / 通知权限整体被跳过** → 播放时没有常驻通知、后台进程被系统限权、
# 蓝牙耳机断开不暂停。这里加双保险：优先用 aapt2 核对包名，拿不到 aapt2 时按文件名兜底。
function Get-ApkPackageName([string]$Path) {
    $cands = @()
    foreach ($base in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, 'D:\Android\Sdk')) {
        if (-not $base) { continue }
        $bt = Join-Path $base 'build-tools'
        if (Test-Path $bt) { $cands += @(Get-ChildItem $bt -Directory | Sort-Object Name -Descending) }
    }
    foreach ($d in $cands) {
        $aapt = Join-Path $d.FullName 'aapt2.exe'
        if (-not (Test-Path $aapt)) { $aapt = Join-Path $d.FullName 'aapt.exe' }
        if (-not (Test-Path $aapt)) { continue }
        $line = & $aapt dump badging $Path 2>$null | Select-String -Pattern "^package: name='([^']+)'" |
            Select-Object -First 1
        if ($line -and $line.Matches.Count -gt 0) { return $line.Matches[0].Groups[1].Value }
    }
    return ''
}
$pkgName = Get-ApkPackageName $Apk
if ($pkgName) {
    if ($pkgName -ne 'com.echohymn.app') {
        throw ("主体包必须是 full flavor（applicationId=com.echohymn.app），当前包名 = {0}" +
            "（{1}）。lite/piano/vocal flavor 带 applicationId 后缀，不是主体包：" +
            "会缺媒体会话 / 前台服务 / 通知权限。请改传 release 的 EchoHymn-full-*.apk" +
            " 或 build\app\outputs\flutter-apk\app-full-release.apk") -f $pkgName, $Apk
    }
    Write-Host "[OK] 主体包核对：$pkgName（full flavor）" -ForegroundColor Green
} elseif ($Apk -match '(?i)(-lite-|lite-release|app-piano|-piano-|app-vocal|-vocal-)') {
    throw "主体包疑似非 full flavor（$Apk）—— 不得把 lite / piano / vocal 包当主体包"
} else {
    Write-Host '[WARN] 未能用 aapt2 核对包名（未找到 build-tools），按文件名放行' -ForegroundColor Yellow
}
$pubspec = Get-Content (Join-Path $Root 'hymn_app\pubspec.yaml') -Encoding UTF8 |
    Select-String -Pattern '^version:\s*([0-9.]+)\+' | Select-Object -First 1
$ver = if ($pubspec) { $pubspec.Matches[0].Groups[1].Value } else { '0.0.0' }
$dstApk = Join-Path $OutDir "EchoHymn-v$ver.apk"
Copy-Item $Apk $dstApk -Force
Write-Host ("[OK] 主体 APK → {0}（{1} MB）" -f $dstApk, [math]::Round((Get-Item $dstApk).Length / 1MB, 1)) -ForegroundColor Green

# ---- 2. 数据包（三类 × 两半）----
if (-not $SkipPacks) {
    Write-Host '[*] 生成数据包（扫描图 / 人声 / 钢琴 × 前后两半）...' -ForegroundColor Cyan
    Push-Location $Root
    try {
        $env:PYTHONIOENCODING = 'utf-8'
        python (Join-Path $Root 'tools\build_android_media_packs.py') --out $OutDir
        if ($LASTEXITCODE -ne 0) { throw '数据包生成失败' }
    }
    finally { Pop-Location }
}

# ---- 3. SHA256SUMS（APK + 所有 zip）----
$sums = New-Object System.Collections.ArrayList
foreach ($f in (Get-ChildItem $OutDir -File | Where-Object { $_.Extension -in '.apk', '.zip' } | Sort-Object Name)) {
    [void]$sums.Add(('{0}  {1}' -f (Get-FileHash $f.FullName -Algorithm SHA256).Hash.ToLower(), $f.Name))
}
[System.IO.File]::WriteAllText(
    (Join-Path $OutDir 'SHA256SUMS.txt'),
    (($sums -join "`r`n") + "`r`n"),
    (New-Object System.Text.UTF8Encoding($true))
)

# ---- 4. BUILD-INFO ----
$info = @(
    'EchoHymn Android Installer 产物',
    '',
    "版本:    v$ver",
    "时间:    $(Get-Date -Format 'yyyyMMdd-HHmmss')",
    '结构:',
    '  EchoHymn-v<ver>.apk    主体（程序 + 数据库，无素材）',
    '  scores-all.zip         扫描图（简谱/五线谱 PNG，948 个，单包）',
    '  piano-0-237.zip        钢琴前半',
    '  piano-238-474.zip      钢琴 后半',
    '  vocal-part1.zip        人声**全量**（人聲版 + 四部合唱版 + 四部合唱-1~4部版 + 7 首鋼琴替代）份额 1/2',
    '  vocal-part2.zip        人声**全量** 份额 2/2（按体积约对半，不按编号切）',
    '  chords-all.zip         和弦谱（每首 1 张、8 首占 2 页已上下拼成一张 → 472 张；已去水印 + 裁白边）',
    '',
    '说明: 人声两包为「全量人声」（同曲内容去重后 769 个），其中 App 只呈现/播放',
    '      474 条设计内版本（合唱分部版不出现、也不作替代音源）。',
    '',
    '安装顺序: 先装 APK → 打开应用 → 首启引导或「设置 → 数据导入」逐包导入。',
    '覆盖升级: 新版本 APK 可直接覆盖安装旧版本（同一包名 + 同一签名 + versionCode 递增），',
    '          无需卸载；已导入的素材（Hymn_Downloads / pack_manifests）与个人歌单保留，',
    '          不用重复导入资源。',
    '导入规则: 只接受符合 Hymn_Downloads/<目录>/<编号>_<类型>.<ext> 的文件，',
    '          规则外一律丢弃、不写入存储；同名文件直接覆盖。'
)
[System.IO.File]::WriteAllText((Join-Path $OutDir 'BUILD-INFO.txt'),
    (($info -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($true)))

Write-Host '==============================================' -ForegroundColor Green
Write-Host ("  Android installer 产物已生成：{0}" -f $OutDir) -ForegroundColor Green
Get-ChildItem $OutDir -File | Select-Object Name, @{n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } } |
    Format-Table -AutoSize | Out-String | Write-Host
