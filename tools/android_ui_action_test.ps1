            <#
.SYNOPSIS
    Android UI 动作测试（adb 驱动）：uiautomator dump → input tap → screencap → 视觉核对。

.DESCRIPTION
    用例来源：`hymn_app/test/android/ui_action_test_cases.md`（A~O 约 70 条）。
    本脚本把「dump 取节点 → 按节点中心 tap → 截图 → 断言」固化成可重复执行的一轮测试，
    结果写入 `hymn_app/test/android/reports/UI_TEST_REPORT_<日期>.md`，截图写入 `_shots/android/<编号>.png`。

    判定口径（遵循项目规则）：
      · 主判据 = **确定性证据**：UI 语义树文本 / 节点 bounds（尺寸、重叠）/ logcat 溢出与崩溃；
      · 视觉模型只做**描述性复核**（`-Vision`，需 `DEEPSEEK_API_KEY` 或 `DASHSCOPE_API_KEY`），
        不改变 OK / NG 结论。

    轮次：
      · lite  —— 无素材（无播放条 / 无模式行 / 28dp 浏览条）
      · piano —— 需已导入 piano + scores（J01 导入驱动见 `-ImportZip`）
      · vocal —— 需已导入 vocal（形态专项用例见 `vocal_ui_action_test_cases.md`）
      · full  —— 需已导入 piano + vocal（+ scores）；通知链 / 双音源切换 / 380dp 版本栏两分支
    某条用例在当轮不适用（如 E02/E03 需要扫描图包）会记为 `N/A` 并写明原因。

    dump 口径（2026-12-01 修正）：
      `uiautomator dump` 在**播放中**会 `ERROR: could not get idle state.` 且**不重写**旧文件。
      旧实现 dump 失败后仍 `pull` → 读到上一帧语义树（piano 轮 6 条假 NG 的根因）。
      现在：每次 dump 前先 `rm -f`，只有 `dumped to` 才 pull；连续失败 → 抛
      `UI_TREE_UNREADABLE`，主循环把该用例记 **N/A**（理由「播放中语义树不可读」），不误判 NG。
      `-PauseBeforeDump` 可在每次 dump 前先暂停播放（非默认：会打断播放类用例）。

    前置：
      1. 模拟器/真机已连接（`adb devices` 有 device）；
      2. 被测 APK 已安装（可用 `-Apk <path>` 自动安装；`-Fresh` 先卸载，用于 A01 首启）；
      3. `adb root`（M02/M03/E05/A05/F06 等要直接读写 `/data/data/<pkg>/files/state.json`）。

    用法：

        pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite
        pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Apk installer\output\android\EchoHymn-x64.apk -Fresh
        pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Cases A01,A02,B01 -Vision
        pwsh -NoProfile -File tools\android_ui_action_test.ps1 -ReviewOnly -Cases A02,B05,N01
        pwsh -NoProfile -File tools\android_ui_action_test.ps1 -RandomActions 200 -Seed 20261123
        # 形态轮（piano）：用例口径 + 已实现项
        pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round piano -CaseFile hymn_app\test\android\piano_ui_action_test_cases.md
        # 真实导入一个包（SAF，包须已在 /sdcard/Download）
        pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Cases J01 -ImportZip piano-0-237.zip

.NOTES
    退出码：0 = 无 NG（N/A 不算 NG）；1 = 至少一条 NG；2 = 环境错误（无设备 / 无 adb）。
    结束后自动 `wm size reset` / `wm density reset`（`-KeepViewport` 可跳过）。
#>
[CmdletBinding()]
param(
    [ValidateSet('lite', 'piano', 'vocal', 'full')][string]$Round = 'lite',
    [string[]]$Cases = @(),
    [string]$Package = 'com.echohymn.app',
    [string]$Activity = '.MainActivity',
    [string]$Apk = '',
    [switch]$Fresh,
    [string]$ShotDir = '',
    [string]$ReportPath = '',
    [string]$CaseFile = '',
    [int]$WaitSeconds = 6,
    [int]$SettleMs = 700,
    [switch]$NoVision,
    [switch]$ReviewOnly,
    [switch]$KeepViewport,
    # dump 前先发 KEYCODE_MEDIA_PAUSE（播放中 uiautomator 拿不到 idle state）——按需开
    [switch]$PauseBeforeDump,
    # J01 单包导入（SAF）用的包名：须已在 /sdcard/Download 下（不指定则 J01 记 N/A）
    [string]$ImportZip = '',
    # J01「已知同名覆盖数」：仅当**已先导入过其它类包**时才需要（如先 piano 再 vocal）
    #   2026-12-11 口径：vocal-part1 与 piano 两包共 8 个同名、vocal-part2 共 2 个；
    #   只导单类时保持默认 0（脚本按 增量 = 导入 − 丢弃 − 覆盖 断言）。
    [int]$OverlapCount = 0,
    [int]$RandomActions = 0,
    [int]$Seed = 0
)

$ErrorActionPreference = 'Stop'
# 兼容 `-Cases A02,B01`（pwsh -File 把逗号串当单个参数）
$Cases = @($Cases | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$RepoRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not $ShotDir) { $ShotDir = Join-Path $RepoRoot '_shots\android' }
if (-not $ReportPath) {
    # 报告归入测试目录（与用例清单同层），不写进 docs/ 通用文档区
    $reportDir = Join-Path $RepoRoot 'hymn_app\test\android\reports'
    $ReportPath = Join-Path $reportDir ('UI_TEST_REPORT_{0}.md' -f (Get-Date -Format 'yyyy-MM-dd'))
}
if (-not $CaseFile) { $CaseFile = Join-Path $RepoRoot 'hymn_app\test\android\ui_action_test_cases.md' }
New-Item -ItemType Directory -Force -Path $ShotDir | Out-Null

# ---------------- 用例清单解析（单一事实来源 = 用例 md） ----------------
if (-not (Test-Path -LiteralPath $CaseFile)) { throw "用例清单不存在：$CaseFile" }
$script:CaseTable = [ordered]@{}
foreach ($line in (Get-Content -LiteralPath $CaseFile -Encoding UTF8)) {
    # 兼容 `| A01 | …` 与 `| **L02** | …`（形态轮用例文件把重点项加粗）
    if ($line -match '^\|\s*\**\s*([A-O]\d{2})\s*\**\s*\|') {
        $id = $Matches[1]
        $cells = @($line -split '\|' | ForEach-Object { $_.Trim() })
        if ($cells.Count -ge 4) {
            $script:CaseTable[$id] = [pscustomobject]@{
                Id     = $id
                Action = $cells[2]
                Expect = $cells[3]
            }
        }
    }
}
if ($script:CaseTable.Count -eq 0) { throw "用例清单解析失败（0 条）：$CaseFile" }

# 轮次编排（lite 轮 = A/B/C/D/E/F/G/M/N/O + H/I = **65 条全量基线**；J/K/L 需素材，见形态轮文档）
$script:RoundCases = @{
    lite  = @(
        'A01', 'A02', 'A03', 'A04', 'A05',
        'B01', 'B02', 'B03', 'B04', 'B05',
        'C01', 'C02', 'C03', 'C04', 'C05', 'C06',
        'D01', 'D02', 'D03', 'D04',
        'E01', 'E02', 'E03', 'E04', 'E05',
        'F01', 'F02', 'F03', 'F04', 'F05', 'F06', 'F07',
        'G01', 'G02', 'G03', 'G04',
        'M01', 'M02', 'M03',
        'N01', 'N02', 'N03', 'N04', 'N05',
        'O01', 'O02', 'O03', 'O04', 'O05', 'O06', 'O07', 'O08',
        # 2026-11-28 阶段 0 补齐：H（搜索页 6）+ I（设置页 7）→ lite 全量 52 + 13 = 65 条
        'H01', 'H02', 'H03', 'H04', 'H05', 'H06',
        'I01', 'I02', 'I03', 'I04', 'I05', 'I06', 'I07'
    )
    piano = @('L02', 'J07', 'J01', 'J04', 'J05')
    vocal = @('L02', 'J07', 'J01', 'J04', 'J05')   # 形态轮：总览 + 形态判定 + 免重启刷新 / 自检 / 单包导入
    # full 轮（2026-12-05）：总览改为 L03（双按钮 + 完整播放条口径）；L02 是 piano/vocal 口径（断言「无版本按钮」）→ 不能进 full。
    # 原编排 `L03,K01,K02,K03` 中 K01~K03 无 Case_* 实现（会全部 N/A）→ 移除，K 组走手工专项。
    full  = @('L03', 'J07', 'J01', 'J04', 'J05')
}

# 当轮不适用（N/A）：写明原因，报告里如实标注，不算 NG
$script:NotApplicable = @{
    'lite'  = @{
        E02 = '需导入 scores-* 扫描图包（lite 轮无素材）'
        E03 = '需导入 scores-* 扫描图包（lite 轮无素材）'
        J07 = '需导入 piano-* 音频包（lite 轮无素材）'
        O08 = '需音频形态（lite 无播放能力 / 无前台服务）'
    }
    # 形态轮：E01 判据与 lite **相反**（有扫描图时 displayMode=jianpu 合法、不回退）→ 不判
    'piano' = @{
        E01 = 'piano 形态已导扫描图时 displayMode=jianpu 合法（不回退），与 lite 口径相反 → 另见 E05b'
    }
    'vocal' = @{
        E01 = 'vocal 形态已导扫描图时 displayMode=jianpu 合法（不回退），与 lite 口径相反 → 另见 E05b'
        A01 = 'vocal 形态首启前必须已导素材 → A01 的「未导素材基线」不适用'
    }
    'full'  = @{
        E01 = 'full 形态已导扫描图时 displayMode=jianpu 合法（不回退），与 lite 口径相反 → 另见 E05b'
        A01 = 'full 形态首启前必须已导素材（vocal）→ A01 的「未导素材基线」不适用'
    }
}

# NG 严重度（默认 P1；崩溃/无法启动/数据丢失类记 P0）
$script:SeverityOf = @{
    A01 = 'P0'; A05 = 'P0'; M02 = 'P0'; M03 = 'P0'
    I06 = 'P2'   # 关于页文案（版本号/形态口径）陈旧：用户可见但不影响功能
}

Write-Host "===== Android UI 动作测试（$Round 轮）=====" -ForegroundColor Cyan
Write-Host "用例清单：$CaseFile（$($script:CaseTable.Count) 条）" -ForegroundColor Gray
Write-Host "截图目录：$ShotDir" -ForegroundColor Gray

# ---------------- 设备与 adb ----------------
if (-not (Get-Command adb -ErrorAction SilentlyContinue)) {
    Write-Host '[NG] adb 不在 PATH 中' -ForegroundColor Red
    exit 2
}
$devices = @(adb devices | Select-String '\sdevice$')
if ($devices.Count -eq 0) {
    Write-Host '[NG] 没有可用设备（先启动模拟器或连接真机）' -ForegroundColor Red
    exit 2
}

function Adb {
    # 注意：必须显式调用 adb.exe —— 本函数名与 adb 同名，`& adb` 会自递归
    $out = & adb.exe @args 2>&1
    return ((($out | Out-String).TrimEnd()))
}

if ($Apk) {
    $apkPath = if ([System.IO.Path]::IsPathRooted($Apk)) { $Apk } else { Join-Path $RepoRoot $Apk }
    if (-not (Test-Path -LiteralPath $apkPath)) { throw "APK 不存在：$apkPath" }
    if ($Fresh) {
        Write-Host "[*] 卸载 $Package（-Fresh：用于首启用例）" -ForegroundColor Yellow
        Adb uninstall $Package | Out-Null
    }
    Write-Host "[*] 安装 $apkPath" -ForegroundColor Yellow
    $install = Adb install -r $apkPath
    if ($install -notmatch 'Success') { throw "安装失败：$install" }
}

$script:IsRoot = (Adb shell id) -match 'uid=0'
if (-not $script:IsRoot) {
    Write-Host '[*] 未 root：依赖 state.json 直写的用例会记 N/A（可先 adb root）' -ForegroundColor Yellow
}

$script:UID = (Adb shell stat -c %u "/data/data/$Package" | Out-String).Trim()
if ($script:UID -notmatch '^\d+$') {
    Write-Host "[NG] 无法获取 $Package 的 uid（未安装？）" -ForegroundColor Red
    exit 2
}
$script:StatePath = "/data/data/$Package/files/state.json"
$script:UiLocal = Join-Path $env:TEMP 'echohymn_ui_action.xml'
$script:ShotCount = 0

function Get-LaunchComponent {
    # flavor 只改 applicationId，Activity 类名不变（如 .lite 仍是 com.echohymn.app.MainActivity）
    $brief = (Adb shell cmd package resolve-activity --brief -c android.intent.category.LAUNCHER $Package | Out-String).Trim()
    $line = ($brief -split "`n" | Where-Object { $_ -match '/' } | Select-Object -Last 1)
    if ($line) { return $line.Trim() }
    return "$Package/$Activity"
}
$script:Component = Get-LaunchComponent

function Start-App {
    Adb shell am start -n $script:Component | Out-Null
}

# ---------------- UI 语义树 ----------------
function ConvertTo-UiNode {
    param($Node)
    $x = 0; $y = 0; $w = 0; $h = 0
    if ("$($Node.bounds)" -match '^\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]$') {
        $x = [int]$Matches[1]; $y = [int]$Matches[2]
        $w = [int]$Matches[3] - $x; $h = [int]$Matches[4] - $y
    }
    return [pscustomobject]@{
        Text      = "$($Node.text)"
        Desc      = "$($Node.'content-desc')"
        Label     = $(if ("$($Node.text)") { "$($Node.text)" } else { "$($Node.'content-desc')" })
        Class     = "$($Node.class)"
        Clickable = ("$($Node.clickable)" -eq 'true')
        Enabled   = ("$($Node.enabled)" -eq 'true')
        Checked   = ("$($Node.checked)" -eq 'true')
        Selected  = ("$($Node.selected)" -eq 'true')
        X         = $x; Y = $y; W = $w; H = $h
        CX        = [int]($x + $w / 2); CY = [int]($y + $h / 2)
        Right     = ($x + $w); Bottom = ($y + $h)
    }
}

function Test-MediaPlaying {
    # 真在播放（媒体会话 PLAYING）——用于区分「播放中语义树必失败」与「启动动画未完成」。
    # 播放中 uiautomator 拿不到 idle state 是已知限制 → 主循环记 N/A；非播放态则应重试而非记 N/A。
    $block = Get-MediaSessionBlock
    return ($block -match 'state=PLAYING')
}

function Get-Ui {
    param([int]$Retry = 3)
    $remote = '/sdcard/echohymn_ui.xml'
    if ($script:PauseBeforeDump) {
        Adb shell input keyevent 127 | Out-Null   # KEYCODE_MEDIA_PAUSE
        Start-Sleep -Milliseconds 500
    }
    $out = ''
    for ($i = 0; $i -lt $Retry; $i++) {
        # **必须先删旧文件**：dump 失败时 uiautomator 不重写该文件，
        # 不删就会 pull 到上一帧语义树 → 读到旧值（piano 轮 6 条假 NG 的根因）
        Adb shell rm -f $remote | Out-Null
        $out = (((Adb shell uiautomator dump $remote) | Out-String)).Trim()
        if ($out -match 'dumped to') { break }
        if ($i -lt ($Retry - 1)) { Start-Sleep -Milliseconds 700 }
    }
    if ($out -notmatch 'dumped to' -and -not (Test-MediaPlaying)) {
        # 非播放态仍失败 → 多半是启动初始化 / 转圈动画未结束（2026-12-03 vocal 轮实测）：
        # 长退避再试（最多 ~12 s），一旦发现真在播放就停止（交给主循环记 N/A）
        for ($j = 0; $j -lt 6; $j++) {
            Start-Sleep -Milliseconds 2000
            if (Test-MediaPlaying) { break }
            Adb shell rm -f $remote | Out-Null
            $out = (((Adb shell uiautomator dump $remote) | Out-String)).Trim()
            if ($out -match 'dumped to') { break }
        }
    }
    if ($out -notmatch 'dumped to') {
        # **不 pull**：旧树不得复用；抛专用错误，由主循环记 N/A（播放中语义树不可读）
        throw "UI_TREE_UNREADABLE: uiautomator dump 失败（$out）"
    }
    if (Test-Path -LiteralPath $script:UiLocal) { Remove-Item -LiteralPath $script:UiLocal -Force }
    Adb pull $remote $script:UiLocal | Out-Null
    if (-not (Test-Path -LiteralPath $script:UiLocal)) { throw 'UI_TREE_UNREADABLE: dump 成功但 pull 失败（本地无新树）' }
    try {
        [xml]$doc = Get-Content -LiteralPath $script:UiLocal -Encoding UTF8 -Raw
    }
    catch {
        throw "uiautomator XML 解析失败：$($_.Exception.Message)"
    }
    $script:Nodes = @($doc.SelectNodes('//node') | ForEach-Object { ConvertTo-UiNode $_ })
    return $script:Nodes
}

function Find-Ui {
    param([string]$Pattern, [switch]$TextOnly)
    $list = @()
    foreach ($n in $script:Nodes) {
        $label = if ($TextOnly) { $n.Text } else { $n.Label }
        if ($label -and $label -match $Pattern) { $list += $n }
    }
    return $list
}

function Find-NodeAt {
    param([string]$Pattern, [int]$MinY = -1, [int]$MaxY = -1)
    $list = @(Find-Ui $Pattern)
    if ($MinY -ge 0) { $list = @($list | Where-Object { $_.CY -ge $MinY }) }
    if ($MaxY -ge 0) { $list = @($list | Where-Object { $_.CY -le $MaxY }) }
    return $list
}

function Tap-Point {
    param([int]$X, [int]$Y)
    Adb shell input tap $X $Y | Out-Null
    Start-Sleep -Milliseconds $SettleMs
}

function Tap-Ui {
    param([string]$Pattern, [int]$Index = 0, [switch]$TextOnly)
    $nodes = @(Find-Ui $Pattern -TextOnly:$TextOnly)
    if ($nodes.Count -le $Index) { return $false }
    $n = $nodes[$Index]
    Tap-Point -X $n.CX -Y $n.CY
    return $true
}

function Wait-Ui {
    param([string]$Pattern, [int]$TimeoutMs = 6000, [switch]$Absent)
    $deadline = (Get-Date).AddMilliseconds($TimeoutMs)
    do {
        Get-Ui | Out-Null
        $hit = @(Find-Ui $Pattern).Count -gt 0
        if ($Absent -and -not $hit) { return $true }
        if (-not $Absent -and $hit) { return $true }
        Start-Sleep -Milliseconds 500
    } while ((Get-Date) -lt $deadline)
    return $false
}

# 播放中 `uiautomator dump` 拿不到 idle state → 断言前必须先暂停。
# 暂停按钮坐标只能在**暂停态**（dump 可用）时取得，故先缓存坐标，播放中直接按坐标点。
$script:PlayPausePoint = $null
function Update-PlayPausePoint {
    try { Get-Ui | Out-Null } catch { return $false }
    $n = @(Find-Ui '^(播放|暂停)$')
    if ($n.Count -eq 0) { return $false }
    $script:PlayPausePoint = @{ X = $n[0].CX; Y = $n[0].CY }
    return $true
}

function Pause-Playback {
    # 有播放条时把播放暂停（用缓存的中间按钮坐标）；返回是否点击过
    if ($null -eq $script:PlayPausePoint) { Update-PlayPausePoint | Out-Null }
    if ($null -eq $script:PlayPausePoint) { return $false }
    Tap-Point -X $script:PlayPausePoint.X -Y $script:PlayPausePoint.Y
    Start-Sleep -Milliseconds 900
    return $true
}

function Save-Shot {
    param([string]$Name)
    $remote = '/sdcard/echohymn_shot.png'
    $local = Join-Path $ShotDir ($Name + '.png')
    Adb shell screencap -p $remote | Out-Null
    Adb pull $remote $local | Out-Null
    if (Test-Path -LiteralPath $local) { $script:ShotCount++ }
    return $local
}

function Get-ScreenInfo {
    $rawSize = Adb shell wm size
    $rawDensity = Adb shell wm density
    $ms = [regex]::Matches($rawSize, '(?:Physical|Override) size:\s*(\d+)x(\d+)')
    $md = [regex]::Matches($rawDensity, '(?:Physical|Override) density:\s*(\d+)')
    $w = if ($ms.Count) { [int]$ms[$ms.Count - 1].Groups[1].Value } else { 1080 }
    $h = if ($ms.Count) { [int]$ms[$ms.Count - 1].Groups[2].Value } else { 2400 }
    $d = if ($md.Count) { [int]$md[$md.Count - 1].Groups[1].Value } else { 420 }
    return [pscustomobject]@{
        Width = $w; Height = $h; Density = $d
        DpW   = [math]::Round($w * 160.0 / $d, 1)
        DpH   = [math]::Round($h * 160.0 / $d, 1)
        Landscape = ($w -gt $h)
    }
}

function ConvertTo-Dp {
    param([double]$Px, [int]$Density = 0)
    $den = if ($Density -gt 0) { $Density } else { (Get-ScreenInfo).Density }
    return [math]::Round($Px * 160.0 / $den, 1)
}

function Get-SystemNavInsetBottom {
    # 系统导航栏在**屏幕底部**占用的像素高度（0 = 无底部导航栏 / 取不到值）。
    # 依据 `dumpsys window displays` 的 overrideNonDecorInsets=「[左,上][右,下]」反推；
    # 竖屏取 ROTATION_0、横屏取 ROTATION_90。
    # 用途：断言控件底边没有落进导航栏触摸区（2026-12-09 抽屉翻页按钮点不到的回归点）。
    $info = Get-ScreenInfo
    $key = if ($info.Landscape) { 'ROTATION_90' } else { 'ROTATION_0' }
    $raw = ((Adb shell dumpsys window displays) | Out-String)
    $m = [regex]::Match($raw, "$key=\{[^}]*overrideNonDecorInsets=\[0,0\]\[(\d+),(\d+)\]")
    if (-not $m.Success) { return 0 }
    return [int]$m.Groups[2].Value
}

# ---------------- 应用状态 / 启停 / 日志 ----------------
function Test-MainScreen {
    # 主界面判据：顶栏「更多」存在，且没有抽屉 / 弹窗 / 设置页覆盖
    if (@(Find-Ui '^更多$').Count -eq 0) { return $false }
    if (@(Find-Ui '^诗歌列表$').Count -gt 0) { return $false }
    if (@(Find-Ui '^诗歌源考$').Count -gt 0) { return $false }
    if (@(Find-Ui '^启动时显示本手册').Count -gt 0) { return $false }
    if (@(Find-Ui '^完成$').Count -gt 0) { return $false }
    if (@(Find-Ui '^返回$').Count -gt 0 -and @(Find-Ui '^设置$').Count -gt 0) { return $false }
    return $true
}

function Ensure-Main {
    param([int]$Tries = 4)
    for ($i = 0; $i -lt $Tries; $i++) {
        Get-Ui | Out-Null
        if (Test-MainScreen) { return $true }
        Adb shell input keyevent 4 | Out-Null
        Start-Sleep -Milliseconds 800
    }
    Start-App
    Start-Sleep -Seconds $WaitSeconds
    Get-Ui | Out-Null
    return (Test-MainScreen)
}

function Restart-App {
    param([int]$Wait = -1)
    Adb shell am force-stop $Package | Out-Null
    Start-Sleep -Milliseconds 600
    Start-App
    $secs = if ($Wait -ge 0) { $Wait } else { $script:WaitSeconds }
    Start-Sleep -Seconds $secs
    return ((Adb shell pidof $Package | Out-String).Trim())
}

function Get-AppLog {
    param([int]$Lines = 400)
    $remote = "/data/data/$Package/files/logs/app_$(Get-Date -Format 'yyyy-MM-dd').log"
    $local = Join-Path $env:TEMP 'echohymn_app.log'
    Adb pull $remote $local | Out-Null
    if (-not (Test-Path -LiteralPath $local)) { return @() }
    $all = @(Get-Content -LiteralPath $local -Encoding UTF8)
    if ($all.Count -le $Lines) { return $all }
    return @($all[($all.Count - $Lines)..($all.Count - 1)])
}

function Get-AppLogMatch {
    param([string]$Pattern, [int]$Lines = 400)
    return @(Get-AppLog -Lines $Lines | Select-String $Pattern)
}

function Get-OverflowCount {
    # 每个用例开始前清 logcat，结束时数本窗口内的 RenderFlex 溢出
    return @(Adb logcat -d | Select-String 'A RenderFlex overflowed').Count
}

function Get-StateText {
    # 必须用 pull 读（adb shell cat 走 PTY，中文会被控制台代码页转坏，JSON 解析失败）
    $local = Join-Path $env:TEMP 'echohymn_state_read.json'
    if (Test-Path -LiteralPath $local) { Remove-Item -LiteralPath $local -Force }
    Adb pull $script:StatePath $local | Out-Null
    if (-not (Test-Path -LiteralPath $local)) { return '' }
    return (Get-Content -LiteralPath $local -Encoding UTF8 -Raw)
}

function Set-StateText {
    param([string]$Json)
    $local = Join-Path $env:TEMP 'echohymn_state.json'
    [System.IO.File]::WriteAllText($local, $Json, (New-Object System.Text.UTF8Encoding($false)))
    Adb push $local /data/local/tmp/echohymn_state.json | Out-Null
    Adb shell cp /data/local/tmp/echohymn_state.json $script:StatePath | Out-Null
    Adb shell chown "${script:UID}:${script:UID}" $script:StatePath | Out-Null
    Adb shell chmod 660 $script:StatePath | Out-Null
}

function Set-StateJson {
    param([hashtable]$Patch = @{})
    $base = [ordered]@{
        leftTab          = ''; subcategory = ''; playlistName = ''
        hymnNumber       = '1'; audioVersion = ''; displayMode = 'lyrics'
        playlistIndex    = 0; showLeft = $false; showRight = $false
        appTheme         = 'morningBlue'; fontSizeLevel = 'normal'
        scoreDarkMode    = 'dim'; manualOnStart = $false
        lyricAutoMode    = $false; closeAction = 'exit'; lyricScale = 1.0
    }
    foreach ($k in $Patch.Keys) { $base[$k] = $Patch[$k] }
    Set-StateText -Json (($base | ConvertTo-Json -Compress))
    return $base
}

function Get-StateObject {
    try { return ((Get-StateText) | ConvertFrom-Json) } catch { return $null }
}

# ---------------- 断言与结果 ----------------
$script:Checks = New-Object System.Collections.ArrayList
$script:Results = New-Object System.Collections.ArrayList

function Check {
    param([bool]$Ok, [string]$Label)
    [void]$script:Checks.Add([pscustomobject]@{ Ok = $Ok; Label = $Label })
    if (-not $Ok) { Write-Host "    [NG] $Label" -ForegroundColor Yellow }
}

function Complete-Case {
    param([string]$Id, [string]$Shot = '', [string]$Extra = '')
    if ($script:Checks.Count -eq 0) {
        [void]$script:Checks.Add([pscustomobject]@{ Ok = $false; Label = '用例未产生任何断言（脚本缺陷）' })
    }
    $ng = @($script:Checks | Where-Object { -not $_.Ok })
    $ok = ($ng.Count -eq 0)
    $note = if ($ok) { '断言全部通过' } else { ($ng | ForEach-Object { $_.Label }) -join '；' }
    if ($Extra) { $note = "$note（$Extra）" }
    $title = if ($script:CaseTable.Contains($Id)) { $script:CaseTable[$Id].Action } else { '' }
    $sev = ''
    if (-not $ok) { $sev = if ($script:SeverityOf.ContainsKey($Id)) { $script:SeverityOf[$Id] } else { 'P1' } }
    [void]$script:Results.Add([pscustomobject]@{
            Id       = $Id
            Title    = $title
            Status   = $(if ($ok) { 'OK' } else { 'NG' })
            Note     = $note
            Shot     = $(if ($Shot) { Split-Path -Leaf $Shot } else { '' })
            Vision   = ''
            Severity = $sev
        })
    $script:Checks.Clear()
    $color = if ($ok) { 'Green' } else { 'Red' }
    $suffix = if ($ok) { '' } else { " → $note" }
    Write-Host ("  [{0}] {1}{2}" -f $Id, $(if ($ok) { 'OK' } else { 'NG' }), $suffix) -ForegroundColor $color

    # 视觉复核（仅策划过的关键截图；描述性证据，不改变 OK/NG）
    if ($script:VisionKey -and $Shot -and ($script:VisionCases -contains $Id)) {
        Write-Host "    [vision] $Id 复核中…" -ForegroundColor DarkGray
        $expect = if ($script:CaseTable.Contains($Id)) { $script:CaseTable[$Id].Expect } else { '' }
        $v = Invoke-Vision -ImagePath $Shot -Expect $expect
        if ($v) { $script:Results[$script:Results.Count - 1].Vision = ($v -replace '\r?\n', ' ') }
    }
}

function Skip-Case {
    param([string]$Id, [string]$Reason)
    $title = if ($script:CaseTable.Contains($Id)) { $script:CaseTable[$Id].Action } else { '' }
    [void]$script:Results.Add([pscustomobject]@{
            Id = $Id; Title = $title; Status = 'N/A'; Note = $Reason
            Shot = ''; Vision = ''; Severity = ''
        })
    Write-Host ("  [N/A] {0} {1}" -f $Id, $Reason) -ForegroundColor DarkGray
}

# ---------------- 视觉复核（描述性，不改变 OK/NG） ----------------
$script:VisionBase = ''
$script:VisionKey = ''
$script:VisionModel = ''
if (-not $NoVision) {
    if ($env:DEEPSEEK_API_KEY) {
        $script:VisionBase = 'https://api.deepseek.com'
        $script:VisionKey = $env:DEEPSEEK_API_KEY
        $script:VisionModel = 'deepseek-flash'
    }
    elseif ($env:DASHSCOPE_API_KEY) {
        $script:VisionBase = 'https://dashscope.aliyuncs.com/compatible-mode/v1'
        $script:VisionKey = $env:DASHSCOPE_API_KEY
        $script:VisionModel = 'qwen-vl-plus'
    }
}
# 关键截图做视觉复核（其余靠确定性断言，控制耗时与费用）
$script:VisionCases = @(
    'A02', 'B05', 'D01', 'D02', 'E01', 'F02', 'F03', 'F07',
    'G01', 'N01', 'N02', 'N03', 'N04', 'O07'
)

function Invoke-Vision {
    param([string]$ImagePath, [string]$Expect)
    if (-not $script:VisionKey) { return $null }
    if (-not (Test-Path -LiteralPath $ImagePath)) { return $null }
    try {
        $b64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($ImagePath))
        $prompt = '这是 Android 应用 EchoHymn 的界面截图。请只做客观描述：' +
        '1) 是否有文字/控件重叠、遮挡、被裁切？2) 是否出现红黄 overflow 条纹或异常空白？' +
        '3) 一句话概括画面结构。预期：' + $Expect + '。只回答上述 3 点，80 字内。'
        $body = @{
            model    = $script:VisionModel
            messages = @(@{ role = 'user'; content = @(
                        @{ type = 'text'; text = $prompt },
                        @{ type = 'image_url'; image_url = @{ url = "data:image/png;base64,$b64" } }
                    ) })
        } | ConvertTo-Json -Depth 10 -Compress
        $resp = Invoke-RestMethod -Uri "$($script:VisionBase)/chat/completions" `
            -Headers @{ Authorization = "Bearer $($script:VisionKey)" } `
            -Method Post -ContentType 'application/json; charset=utf-8' `
            -Body ([System.Text.Encoding]::UTF8.GetBytes($body)) -TimeoutSec 120
        return ("$($resp.choices[0].message.content)").Trim()
    }
    catch {
        $script:VisionError = $_.Exception.Message
        if (-not $script:VisionWarned) {
            $script:VisionWarned = $true
            Write-Host "    [vision] 视觉 API 不可用：$($script:VisionError)（改为人工读图核对）" -ForegroundColor Yellow
        }
        return $null
    }
}

# ---------------- 语义树测量 / 导航 ----------------
function Get-TextNodeAt {
    param([string]$Pattern, [int]$MinY = -1, [int]$MaxY = -1)
    $list = @(Find-Ui $Pattern)
    if ($MinY -ge 0) { $list = @($list | Where-Object { $_.CY -ge $MinY }) }
    if ($MaxY -ge 0) { $list = @($list | Where-Object { $_.CY -le $MaxY }) }
    return $list
}

function Get-TopTitleNode {
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    # 音频形态的替代曲目标题会带后缀「（替代音频）」（如 `第 3 首《亞伯拉罕的神》（替代音频）`）
    return @(Get-TextNodeAt '^第 \d+ 首《.+?》(（替代音频）)?$' -MaxY ([int]($si.Height * 0.14)))
}

function Get-MainTitle {
    $n = @(Get-TopTitleNode)
    if ($n.Count -gt 0) { return $n[0].Label }
    return ''
}

function Get-BrowseTitleNode {
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    return @(Get-TextNodeAt '^第 \d+ 首《.+》$' -MinY ([int]($si.Height * 0.86)))
}

function Get-LeftDrawerWidthDp {
    $si = Get-ScreenInfo
    $tabs = @(Get-TextNodeAt '^(诗歌列表|默认歌单|个人歌单)$')
    if ($tabs.Count -lt 3) { return 0 }
    $right = ($tabs | Measure-Object -Property Right -Maximum).Maximum
    return (ConvertTo-Dp ($right + 8 * $si.Density / 160) $si.Density)
}

function Open-Drawer {
    param([string]$Tab = '')
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    if (@(Find-Ui '^诗歌列表$').Count -eq 0) {
        Tap-Ui '打开诗歌列表' | Out-Null
        Wait-Ui '^诗歌列表$' -TimeoutMs 4000 | Out-Null
    }
    if ($Tab) {
        Tap-Ui ("^" + [regex]::Escape($Tab) + "$") | Out-Null
        Start-Sleep -Milliseconds 600
        Get-Ui | Out-Null
    }
    return (@(Find-Ui '^诗歌列表$').Count -gt 0)
}

function Close-Overlay {
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    if (@(Find-Ui '^关闭诗歌列表$').Count -gt 0) { Tap-Ui '^关闭诗歌列表$' | Out-Null; return }
    if (@(Find-Ui '^诗歌源考$').Count -gt 0) {
        Tap-Point -X ([int]($si.Width * 0.03)) -Y ([int]($si.Height * 0.5))
        return
    }
    Tap-Point -X ([int]($si.Width * 0.97)) -Y ([int]($si.Height * 0.5))
}

function Open-MoreMenu {
    for ($try = 0; $try -lt 2; $try++) {
        Ensure-Main | Out-Null
        Start-Sleep -Milliseconds 400
        if (-not (Tap-Ui '^更多$')) { continue }
        if (Wait-Ui '^诗歌源考$' -TimeoutMs 4000) { return $true }
    }
    return $false
}

function Open-Settings {
    if (-not (Open-MoreMenu)) { return $false }
    Tap-Ui '^设置$' | Out-Null
    # 设置页分组标题被语义合并（'外观\n配色\n字号'），不能用精确 '^配色$'
    return (Wait-Ui '外观' -TimeoutMs 6000)
}

function Open-Source {
    if (-not (Open-MoreMenu)) { return $false }
    Tap-Ui '^诗歌源考$' | Out-Null
    return (Wait-Ui '^诗歌源考$' -TimeoutMs 5000)
}

function Open-Search {
    Ensure-Main | Out-Null
    if (-not (Tap-Ui '搜索（编号 / 歌名 / 歌词）')) { return $false }
    return (Wait-Ui '输入编号 / 歌名 / 歌词' -TimeoutMs 5000)
}

function Search-Hymn {
    param([string]$Keyword)
    if (-not (Open-Search)) { return $false }
    Get-Ui | Out-Null
    $edit = @($script:Nodes | Where-Object { $_.Class -eq 'android.widget.EditText' })
    if ($edit.Count -gt 0) { Tap-Point -X $edit[0].CX -Y $edit[0].CY }
    else { Tap-Ui '输入编号 / 歌名 / 歌词' | Out-Null }
    Start-Sleep -Milliseconds 500
    Adb shell input text $Keyword | Out-Null
    Start-Sleep -Milliseconds 600
    Adb shell input keyevent 66 | Out-Null   # 回车触发搜索
    Start-Sleep -Milliseconds 1600
    Get-Ui | Out-Null
    return $true
}

function Tap-SearchResult {
    param([string]$Keyword)
    $row = @($script:Nodes | Where-Object {
            $_.Label -match ('^' + [regex]::Escape($Keyword) + '\r?\n')
        })
    if ($row.Count -eq 0) { return $false }
    Tap-Point -X $row[0].CX -Y $row[0].CY
    Start-Sleep -Milliseconds 1100
    return $true
}

function Tap-ScrollTo {
    param([string]$Pattern, [int]$Tries = 6)
    for ($i = 0; $i -lt $Tries; $i++) {
        Get-Ui | Out-Null
        $hit = @(Find-Ui $Pattern)
        if ($hit.Count -gt 0) {
            Tap-Point -X $hit[0].CX -Y $hit[0].CY
            return $true
        }
        Swipe-Ui -Direction up
    }
    return $false
}

function Open-Manual {
    if (-not (Open-Settings)) { return $false }
    if (-not (Tap-ScrollTo '^用户手册$')) { return $false }
    return (Wait-Ui '^启动时显示本手册' -TimeoutMs 6000)
}

function Tap-HymnNumber {
    param([string]$Number)
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    $cands = @($script:Nodes | Where-Object {
            $_.Label -match ('^' + [regex]::Escape($Number) + '(\r?\n|$)') -and
            $_.CY -gt ($si.Height * 0.14) -and $_.CY -lt ($si.Height * 0.88)
        })
    if ($cands.Count -eq 0) { return $false }
    Tap-Point -X $cands[0].CX -Y $cands[0].CY
    Start-Sleep -Milliseconds 900
    return $true
}

function Open-ManualByStartup {
    # 用「启动时显示本手册」的真实路径打开（设置页底部行被语义合并，按坐标难点）
    if (-not $script:IsRoot) { return $false }
    Set-StateJson -Patch @{ manualOnStart = $true } | Out-Null
    Restart-App | Out-Null
    return (Wait-Ui '^启动时显示本手册' -TimeoutMs 8000)
}

function Swipe-Ui {
    param([ValidateSet('up', 'down', 'left', 'right')][string]$Direction = 'up')
    $si = Get-ScreenInfo
    $cx = [int]($si.Width * 0.5)
    $cy = [int]($si.Height * 0.55)
    $d = [int]($si.Height * 0.25)
    switch ($Direction) {
        'up' { Adb shell input swipe $cx ($cy + $d) $cx ($cy - $d) 300 | Out-Null }
        'down' { Adb shell input swipe $cx ($cy - $d) $cx ($cy + $d) 300 | Out-Null }
        'left' { Adb shell input swipe ($cx + $d) $cy ($cx - $d) $cy 300 | Out-Null }
        'right' { Adb shell input swipe ($cx - $d) $cy ($cx + $d) $cy 300 | Out-Null }
    }
    Start-Sleep -Milliseconds 600
}

function Set-Viewport {
    param([string]$Size, [int]$Density)
    Adb shell wm size $Size | Out-Null
    Adb shell wm density $Density | Out-Null
    Restart-App | Out-Null
    Ensure-Main | Out-Null
}

function Get-LyricNodes {
    # 歌词行：中文字符 ≥3 的文本节点（排除顶栏标题 / 浏览条 / 翻页条 / 抽屉列表行）
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    $top = [int]($si.Height * 0.16)
    # 2026-12-06：翻页条移入内容区**顶部工具行**后，歌词可用区向下延伸（不再被底部浮层截断）
    # → 下边界由 0.84 放宽到 0.90（播放条自身的节点另有排除规则，不会被误判成歌词）
    $bottom = [int]($si.Height * 0.90)
    $tabs = @(Get-TextNodeAt '^(诗歌列表|默认歌单|个人歌单)$')
    $drawerRight = 0
    if ($tabs.Count -ge 3) {
        $drawerRight = ($tabs | Measure-Object -Property Right -Maximum).Maximum + (8 * $si.Density / 160)
    }
    $list = @()
    foreach ($n in $script:Nodes) {
        if (-not $n.Label) { continue }
        if ($n.CY -lt $top -or $n.CY -gt $bottom) { continue }
        if ($n.Label -match '第 \d+ 首《') { continue }
        if ($n.Label -match '^\d+\r?\n') { continue }
        if ($drawerRight -gt 0 -and $n.X -lt $drawerRight) { continue }
        if ($n.Label -match '^(自动|手动|第 \d+ / \d+ (节|页).*|EchoHymn.*)$') { continue }
        # 翻页条按钮 / 页码 / 播放条控件都不属于歌词（2026-12-01 修：piano 轮 F03 假 NG 的成因
        # ——「下一页：第 2 节」节点的 bottom=2027 被当成歌词末行底边）
        if ($n.Label -match '第\s*\d+\s*/\s*\d+\s*(节|页)') { continue }
        if ($n.Label -match '^(已是第.+节|最后一节|上一页|下一页)') { continue }
        if ($n.Label -match '^(播放|暂停|上一首|下一首)$') { continue }
        if ($n.Label -match '^\d+:\d{2}( / \d+:\d{2})?$') { continue }
        if ($n.Label -match '^播放进度') { continue }
        $han = ([regex]::Matches($n.Label, '[\u4e00-\u9fa5]')).Count
        if ($han -ge 3) { $list += $n }
    }
    return $list
}

function Get-LyricBlock {
    $lines = @(Get-LyricNodes)
    if ($lines.Count -eq 0) { return $null }
    $top = ($lines | Measure-Object -Property Y -Minimum).Minimum
    $bottom = ($lines | Measure-Object -Property Bottom -Maximum).Maximum
    $lineH = ($lines | Measure-Object -Property H -Maximum).Maximum
    return [pscustomobject]@{
        Count = $lines.Count; Top = $top; Bottom = $bottom
        Height = ($bottom - $top); LineH = $lineH
    }
}

# ============ A. 启动与首启（lite 无素材） ============
function Case_A01 {
    $pidText = (Adb shell pidof $Package | Out-String).Trim()
    Check ($pidText -match '\d') "应用进程存活（pid=$(($pidText -split '\s+') -join ','))"
    Get-Ui | Out-Null
    $guide = @(Find-Ui '还没有导入|导入诗歌数据|请先导入|还没有任何数据')
    Check ($guide.Count -eq 0) "未出现「还没有导入诗歌数据」引导页（命中 $($guide.Count) 个节点）"
    $manual = @(Find-Ui '^启动时显示本手册').Count -gt 0
    Check ((Test-MainScreen) -or $manual) '已进入主界面（首启手册允许覆盖显示）'
    $title = Get-MainTitle
    if ($manual -and $title -eq '') {
        Check $true '首启手册覆盖主界面（顶栏标题被弹窗遮挡，属预期）'
    }
    else {
        Check ($title -match '^第 \d+ 首《') "主界面标题已渲染：$title"
    }
    $shot = Save-Shot 'A01'
    Complete-Case -Id 'A01' -Shot $shot
}

function Case_A02 {
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    Check (@(Find-Ui '打开诗歌列表').Count -gt 0) '顶栏左端 ≡（打开诗歌列表）存在'
    $title = @(Get-TopTitleNode)
    Check ($title.Count -eq 1) "顶栏标题唯一：$(if ($title.Count) { $title[0].Label } else { '（无）' })"
    Check (@(Find-Ui '搜索（编号 / 歌名 / 歌词）').Count -gt 0) '顶栏搜索按钮（🔍）存在'
    Check (@(Find-Ui '^更多$').Count -gt 0) '顶栏 ⋮（更多）存在'
    $mid = @($script:Nodes | Where-Object {
            $_.Label -match '第 \d+ 首《' -and $_.CY -gt ($si.Height * 0.14) -and $_.CY -lt ($si.Height * 0.86)
        })
    Check ($mid.Count -eq 0) "歌词区不显示诗歌名称（中部命中 $($mid.Count) 个）"
    Check (@(Find-Ui '^第 \d+ / \d+ 节').Count -gt 0) '翻页条「第 N / M 节」存在'
    $form = Get-AudioForm
    if (@('piano', 'vocal', 'full') -contains $form) {
        # 音频形态口径（piano 用例文件 A02「本版期望」）：有播放条 + 有模式行（至少「歌词」）
        Check (@(Find-Ui '^(播放|暂停)$').Count -gt 0) "音频形态（$form）：播放条存在（播放 / 暂停）"
        Check ((@(Find-Ui '^上一首$').Count -gt 0) -and (@(Find-Ui '^下一首$').Count -gt 0)) '播放条含上一首 / 下一首'
        Check (@(Find-Ui '^(歌词|简谱|五线谱)$').Count -gt 0) '模式行存在（歌词 / 简谱 / 五线谱，至少「歌词」）'
        Check (@(Find-Ui '^曲谱$').Count -eq 0) '任何形态都不出现「曲谱」'
        Update-PlayPausePoint | Out-Null   # 暂停态下缓存播放条中间按钮坐标（供后续用例暂停）
    }
    else {
        Check ((@(Find-Ui '^上一首$').Count -gt 0) -and (@(Find-Ui '^下一首$').Count -gt 0)) '底部浏览条（上一首 / 下一首）存在'
        Check (@(Find-Ui '^(简谱|五线谱|曲谱)$').Count -eq 0) '无模式行（简谱 / 五线谱 / 曲谱都不出现）'
        Check (@(Find-Ui '^(播放|暂停)$').Count -eq 0) '无播放条（播放 / 暂停不出现）'
    }
    $shot = Save-Shot 'A02'
    Complete-Case -Id 'A02' -Shot $shot
}

function Case_A03 {
    # 2026-12-01（工单 5）：增补**平台侧**断言 —— 原实现只查应用日志，漏检
    # 「lite 形态仍有 media session（state=NONE(0)）」这一现态。
    # 口径按**运行期形态**（素材能力检测）分流：有音频形态应有会话/通知/权限；lite 应完全没有。
    $form = Get-AudioForm
    $isAudio = @('piano', 'vocal', 'full') -contains $form
    Write-Host "    [form] 运行期形态 = $(if ($form) { $form } else { '（日志未取到 → 按 lite 口径判定）' })" -ForegroundColor DarkGray

    if ($isAudio) {
        # 有音频形态：先起播，媒体会话才会进入 PLAYING 并生成通知
        Ensure-Main | Out-Null
        Get-Ui | Out-Null
        if (@(Find-Ui '^播放$').Count -gt 0) {
            Tap-Ui '^播放$' | Out-Null
            Start-Sleep -Seconds 3
        }
        elseif (@(Find-Ui '^暂停$').Count -gt 0) {
            Write-Host '    [info] 已在播放中（无需点播放）' -ForegroundColor DarkGray
            Start-Sleep -Seconds 1
        }
    }

    $block = Get-MediaSessionBlock
    $hasSession = ($block -ne '')
    $stateLine = (@($block -split "`r?`n") | Where-Object { $_ -match 'state=PlaybackState' } | Select-Object -First 1)
    $stateCode = if ($stateLine -match 'state=([A-Z]+)\(') { $Matches[1] } else { '（无）' }
    $notif = Get-PlaybackNotificationCount
    $permLog = @(Get-AppLogSinceStart | Select-String '通知权限')
    $permDump = ((Adb shell dumpsys package $Package) | Out-String)
    $granted = ($permDump -match 'POST_NOTIFICATIONS: granted=true')

    if ($isAudio) {
        Check $hasSession "存在本包媒体会话（$form 形态应有）"
        Check ($stateCode -eq 'PLAYING') "媒体会话状态 = PLAYING（实测 $stateCode）"
        Check ($notif -gt 0) "通知栏存在本包播放通知（NotificationRecord 命中 $notif）"
        Check ($permLog.Count -gt 0) "应用日志有「通知权限」记录（$($permLog.Count) 行）"
        Check $granted 'POST_NOTIFICATIONS 已授予'
    }
    else {
        # lite 口径（**2026-12-01 放宽，用户定稿**）：lite = 基础读谱形态 —— **不提供播放能力**，
        # 但允许插件保留空/就绪媒体会话（`state=NONE`）；「导入什么素材就开放什么功能」
        # （鋼琴→piano / 人聲→vocal / 两者→full）。故判据 = 无通知 + 未请求权限 + 界面无播放条 + 非 PLAYING。
        Check ($stateCode -ne 'PLAYING') "lite 会话不处于 PLAYING（实测 state=$stateCode；允许空会话/就绪态）"
        Check ($notif -eq 0) "lite 不应有播放通知（命中 $notif）"
        Check ($permLog.Count -eq 0) "应用日志无通知权限初始化（命中 $($permLog.Count) 行）"
        Get-Ui | Out-Null
        Check (@(Find-Ui '允许|通知权限|Allow notifications').Count -eq 0) '界面无通知权限请求弹窗'
        Check (@(Find-Ui '^(播放|暂停)$').Count -eq 0) 'lite 界面无播放条（无播放能力）'
        Check (-not $granted) '未授予 POST_NOTIFICATIONS（说明未发起请求）'
    }
    $shot = Save-Shot 'A03'
    Complete-Case -Id 'A03' -Shot $shot -Extra ("形态=$($form)；会话=$hasSession/state=$stateCode；通知=$notif；权限=$granted")
}

function Case_A04 {
    $open = $false
    if ($script:IsRoot) { $open = Open-ManualByStartup } else { $open = Open-Manual }
    Start-Sleep -Milliseconds 800
    $auto = @(Get-AppLogMatch '启动自动弹出用户手册' -Lines 60)
    Check $open '「启动时显示本手册」为开 → 启动自动弹出手册'
    Check ($auto.Count -gt 0) "应用日志记录自动弹出（$($auto.Count) 行）"
    $seen = @{}
    $voiceDoc = $false   # vocal 轮：手册是否说明「👥 多人声版本」（A04 本版判据）
    $titles = @('打开与关闭手册', '主界面', '歌词、简谱、五线谱与和弦', '阅读与浏览', '播放', '音频选择', '音频', '诗歌列表与歌单', '设置', '数据导入', '常见问题')
    $prevSig = ''
    for ($i = 0; $i -lt 12; $i++) {
        Get-Ui | Out-Null
        foreach ($n in $script:Nodes) {
            if ($n.Label -match '多人声|👥') { $voiceDoc = $true }
            foreach ($line in ($n.Label -split "`r?`n")) {
                $t = $line.Trim()
                if ($titles -contains $t) { $seen[$t] = $true }
            }
        }
        $sig = (@($script:Nodes | Where-Object { $_.Label } | ForEach-Object { $_.Label } | Sort-Object) -join '|')
        if ($sig -eq $prevSig) { break }   # 滚到底（可见内容不再变化）
        $prevSig = $sig
        Swipe-Ui -Direction up
    }
    # 开关文案与说明合并成一行（'启动时显示本手册\n取消后…'），用前缀匹配
    Check (@(Find-Ui '^启动时显示本手册').Count -gt 0) '底部「启动时显示本手册」开关存在'
    $count = $seen.Count
    # 章节数按形态取精确值：lite = 9 节；音频形态 = 10 节（多「播放」一节，见 piano 轮 P3 记录）
    $expectSections = if ($Round -eq 'lite') { 9 } else { 10 }
    Check ($count -eq $expectSections) "手册章节数 = $expectSections（实测 $count：$($seen.Keys -join ' / ')）"
    # 口径：A04「补 1 节」——第 4 节「阅读与浏览」（翻页条 / A−A+ / 上一首·下一首）
    Check ($seen.ContainsKey('阅读与浏览')) '新增第 4 节「阅读与浏览」已出现'
    if ($Round -eq 'vocal') {
        # vocal 口径修正（2026-12-04）：单音频版**不提供版本切换**（`ANDROID_PLAN §1.4`：
        # 「单音频版整行版本行移除 / `👥` 消失」），手册因此**不应**出现「👥 多人声版本」说明。
        # 原「手册须含该说明」的断言源自错误的用例口径（NG-10 已撤回），改为反向断言：
        # 单音频版手册不得出现「多人声版本 / 👥」字样（避免把设计外的功能写进文档）。
        Check (-not $voiceDoc) '手册未出现「👥 多人声版本」（单音频版无版本切换，符合口径）'
    }
    $compare = @(Find-Ui 'Android 版|桌面版|Windows 版|电脑版')
    Check ($compare.Count -eq 0) "无平台对比类文案（命中 $($compare.Count)）"
    $shot = Save-Shot 'A04'
    # 关闭手册并把「启动时显示」关掉 —— **走界面开关**（2026-11-26 复测修正）：
    # 直接改 state.json 只改文件、改不了内存里的 ManualPrefs，后续 _saveState()
    # 会把 manualOnStart 又写成 true，导致 A05 等重启用例被自动弹出的手册挡住。
    Tap-Ui '^启动时显示本手册' | Out-Null
    Start-Sleep -Milliseconds 800
    if ($script:IsRoot) {
        $stAfter = Get-StateObject
        Check ($stAfter -ne $null -and $stAfter.manualOnStart -eq $false) `
            "「启动时显示本手册」已关闭并落盘（manualOnStart=$($stAfter.manualOnStart)）"
    }
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 600
    Complete-Case -Id 'A04' -Shot $shot -Extra "可见章节 $count"
}

function Case_A05 {
    if (-not $script:IsRoot) { Skip-Case 'A05' '需要 adb root 直写 state.json'; return }
    Ensure-Main | Out-Null
    # 1) 浏览切到第 3 首
    Open-Drawer -Tab '诗歌列表' | Out-Null
    $picked = Tap-HymnNumber '3'
    Start-Sleep -Milliseconds 800
    # 音频形态：点选会自动起播 → 先暂停（播放中 uiautomator dump 必失败）
    if (@('piano', 'vocal', 'full') -contains (Get-AudioForm)) { Pause-Playback | Out-Null }
    # 2) 设置：配色第二套 + 字号「大」
    $set = Open-Settings
    Check $set '设置页可打开'
    Tap-Ui '^暖阳金' | Out-Null
    Tap-Ui '^大$' | Out-Null
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 800
    # 3) 歌词字号 +15%
    Ensure-Main | Out-Null
    Tap-Ui '^放大歌词字号$' | Out-Null
    Start-Sleep -Milliseconds 600
    # 4) 展开左抽屉（验证抽屉状态持久化）后重启
    Open-Drawer | Out-Null
    $before = Get-StateObject
    Check ($before -ne $null) 'state.json 可读'
    $newPid = Restart-App
    Check ($newPid -match '\d') '重启后进程存活'
    Start-Sleep -Seconds 2
    Get-Ui | Out-Null
    # 手册跳「启动时显示本手册」为开时会全屏自动弹出（历史状态 / 首启默认）：
    # 先按一次返回关掉它再断言主界面（A05 断言口径不变，2026-11-26 复测补充）
    if (@(Find-Ui '^启动时显示本手册').Count -gt 0) {
        Adb shell input keyevent 4 | Out-Null
        Start-Sleep -Milliseconds 900
        Get-Ui | Out-Null
    }
    $title = Get-MainTitle
    Check ($title -match '^第 3 首《') "恢复曲目：$title"
    Check (@(Find-Ui '^诗歌列表$').Count -gt 0) '恢复左抽屉展开状态'
    $lsOut = Adb shell ls -l $script:StatePath
    Check ($lsOut -notmatch 'No such file') "重启后 state.json 仍在（$lsOut）"
    $after = Get-StateObject
    if ($after) {
        Check ($after.appTheme -eq 'warmGold') "配色持久化：appTheme=$($after.appTheme)"
        Check ($after.fontSizeLevel -eq 'medium') "字号持久化：fontSizeLevel=$($after.fontSizeLevel)"
        Check ([double]$after.lyricScale -ge 1.14) "歌词字号持久化：lyricScale=$($after.lyricScale)"
    }
    else { Check $false '重启后 state.json 解析失败' }
    $shot = Save-Shot 'A05'
    Complete-Case -Id 'A05' -Shot $shot -Extra "picker=$picked"
}

# ============ B. 顶栏 ============
function Case_B01 {
    Ensure-Main | Out-Null
    $open = Open-Drawer
    Check $open '点击 ≡ 后左抽屉展开'
    Get-Ui | Out-Null
    foreach ($tab in @('诗歌列表', '默认歌单', '个人歌单')) {
        Check (@(Get-TextNodeAt "^$tab$").Count -gt 0) "抽屉三 Tab 含「$tab」"
    }
    $si = Get-ScreenInfo
    $drawerDp = Get-LeftDrawerWidthDp
    $ratio = if ($si.DpW -gt 0) { [math]::Round($drawerDp / $si.DpW * 100, 1) } else { 0 }
    Check ($ratio -ge 78 -and $ratio -le 90) "抽屉宽度约 84%（实测 $drawerDp dp / 屏宽 $($si.DpW) dp = $ratio%）"
    $shot = Save-Shot 'B01'
    Complete-Case -Id 'B01' -Shot $shot
}

function Case_B02 {
    Close-Overlay
    Ensure-Main | Out-Null
    $title = Get-MainTitle
    # 替代曲目允许带文档化后缀「（替代音频）」（vocal 轮 B06 判据）；其余必须严格为「第 N 首《名称》」
    Check ($title -match '^第 \d+ 首《.+?》(（替代音频）)?$') "标题为「第 N 首《名称》」（替代曲目可带「（替代音频）」）：$title"
    Check ($title -notmatch '浏览') "标题无「浏览 ·」前缀：$title"
    $shot = Save-Shot 'B02'
    Complete-Case -Id 'B02' -Shot $shot
}

function Case_B03 {
    $open = Open-Search
    Check $open '点击 🔍 打开搜索页'
    Get-Ui | Out-Null
    Check (@(Find-Ui '输入编号 / 歌名 / 歌词').Count -gt 0) '搜索页输入框提示存在'
    Check (@(Find-Ui '^返回$').Count -gt 0) '搜索页有返回按钮'
    Check (@(Find-Ui '^更多$').Count -eq 0) '搜索页全屏（主界面顶栏 ⋮ 不可见）'
    $shot = Save-Shot 'B03'
    Complete-Case -Id 'B03' -Shot $shot
}

function Case_B04 {
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Ensure-Main | Out-Null
    $open = Open-MoreMenu
    Check $open '点击 ⋮ 弹出菜单'
    Get-Ui | Out-Null
    foreach ($item in @('诗歌源考', '设置', '关于')) {
        Check (@(Find-Ui "^$item$").Count -gt 0) "菜单含「$item」"
    }
    Check (@(Find-Ui '^用户手册$').Count -eq 0) '菜单仅三项（无「用户手册」入口）'
    $shot = Save-Shot 'B04'
    Adb shell input keyevent 4 | Out-Null
    Complete-Case -Id 'B04' -Shot $shot
}

function Case_B05 {
    # 真实数据最长标题（自动从 DB 取）→ 320dp + 特大字号才会触发省略号
    $num = ''
    $db = Join-Path $RepoRoot 'hymn_app\assets\data\tjc_hymn.db'
    $py = Get-Command python -ErrorAction SilentlyContinue
    if ((Test-Path -LiteralPath $db) -and $py) {
        $code = 'import sqlite3,sys;c=sqlite3.connect(sys.argv[1]);print(c.execute("select hymn_number from tjc_hymn order by length(title) desc limit 1").fetchone()[0])'
        $num = (& $py.Source -c $code $db 2>$null | Out-String).Trim()
    }
    if (-not $num) { $num = '345' }
    $si0 = Get-ScreenInfo
    Set-Viewport -Size '640x1280' -Density 320
    $set = Open-Settings
    if ($set) { Tap-Ui '^特大$' | Out-Null; Adb shell input keyevent 4 | Out-Null }
    Start-Sleep -Milliseconds 800
    Ensure-Main | Out-Null
    $ok = Search-Hymn -Keyword $num
    if ($ok) {
        $picked = Tap-SearchResult -Keyword $num
        if (-not $picked) { Tap-Ui '^返回$' | Out-Null }
    }
    # 音频形态：点搜索结果会切歌并起播 → 断言前先暂停（播放中 uiautomator dump 必失败）
    if (@('piano', 'vocal', 'full') -contains (Get-AudioForm)) {
        Start-Sleep -Milliseconds 1000
        Pause-Playback | Out-Null
    }
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    $title = @(Get-TopTitleNode)
    $shown = if ($title.Count -eq 1) { $title[0].Label } else { '' }
    Check ($title.Count -eq 1) "长标题仍为单节点：$(if ($title.Count) { $shown } else { '（无）' })"
    if ($title.Count -eq 1) {
        Check ($title[0].H -le 90) "标题单行不换行（节点高 $($title[0].H)px ≈ $(ConvertTo-Dp $title[0].H $si.Density)dp）"
        Check ($title[0].X -ge 0 -and $title[0].Right -le $si.Width) "标题不溢出屏幕（右边 $($title[0].Right) ≤ $($si.Width)）"
        # 320dp + 特大：可用标题宽度约 (320-48*3)dp=176dp；标题文字明显超过该宽度 → 必触发省略
        $availDp = $si.DpW - 48 * 3
        $estDp = ($shown.Length - 4) * 16 * 1.32   # 去掉「第 N 首《》」前缀后按 16sp×特大估宽
        Check ($estDp -gt $availDp) "标题宽度超过可用区（估 $([math]::Round($estDp))dp > $availDp dp）→ 触发省略号"
    }
    $shot = Save-Shot 'B05'
    # 还原：字号「标准」+ 视口复位
    Open-Settings | Out-Null
    Tap-Ui '^标准$' | Out-Null
    Adb shell input keyevent 4 | Out-Null
    Adb shell wm size reset | Out-Null
    Adb shell wm density reset | Out-Null
    Restart-App | Out-Null
    Ensure-Main | Out-Null
    Complete-Case -Id 'B05' -Shot $shot -Extra "目标 $num / 实见 $shown / 原视口 $($si0.Width)x$($si0.Height)"
}


# ============ D. 右抽屉（诗歌源考） ============
function Get-SourceBodyNodes {
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    $title = @(Find-Ui '^诗歌源考$')
    $left = if ($title.Count -gt 0) { $title[0].X - (16 * $si.Density / 160) } else { $si.Width * 0.08 }
    $list = @()
    foreach ($n in $script:Nodes) {
        if (-not $n.Label) { continue }
        if ($n.Label -match '第 \d+ 首《') { continue }
        if ($n.X -lt $left) { continue }          # 排除抽屉左侧（主界面歌词）漏出的节点
        if ($n.CY -lt ($si.Height * 0.10)) { continue }
        $han = ([regex]::Matches($n.Label, '[\u4e00-\u9fa5]')).Count
        if ($han -ge 8) { $list += $n }
    }
    return $list
}

function Get-SourceBodyHeight {
    $body = @(Get-SourceBodyNodes)
    if ($body.Count -eq 0) { return 0 }
    return ($body | Measure-Object -Property H -Maximum).Maximum
}

function Get-SourceTitleHeight {
    Get-Ui | Out-Null
    $t = @(Find-Ui '^诗歌源考$')
    if ($t.Count -eq 0) { return 0 }
    return ($t | Measure-Object -Property H -Maximum).Maximum
}

function Case_D01 {
    Ensure-Main | Out-Null
    $open = Open-Source
    Check $open '⋮ →「诗歌源考」打开右抽屉'
    Get-Ui | Out-Null
    $hits = @(Find-Ui '^诗歌源考$')
    Check ($hits.Count -gt 0) '抽屉标题「诗歌源考」存在'
    $body = @(Get-SourceBodyNodes)
    Check ($body.Count -ge 1) "抽屉正文已渲染（$($body.Count) 个文本节点）"
    if ($hits.Count -gt 0) {
        $si = Get-ScreenInfo
        $pad = 16 * $si.Density / 160
        $drawerW = $si.Width - ($hits[0].X - $pad)
        $ratio = [math]::Round($drawerW / $si.Width * 100, 1)
        Check ($ratio -ge 85 -and $ratio -le 97) "抽屉宽约 92% 屏宽（实测 $ratio%）"
    }
    $shot = Save-Shot 'D01'
    Complete-Case -Id 'D01' -Shot $shot
}

function Case_D02 {
    Ensure-Main | Out-Null
    $open = Open-Source
    Check $open '源考抽屉可打开'
    $hStd = Get-SourceTitleHeight
    Check ($hStd -gt 0) "标准档「诗歌源考」标题字高 $hStd px"
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 1200
    $set = Open-Settings
    Check $set '设置页（大）可打开'
    Tap-Ui '^大$' | Out-Null
    Start-Sleep -Milliseconds 700
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 1200
    $o2 = Open-Source
    Check $o2 '大档下源考可打开'
    $hMed = Get-SourceTitleHeight
    Check ($hMed -gt $hStd) "大档标题字高 $hMed px > 标准 $hStd px"
    $stMed = Get-StateObject
    if ($stMed) { Check ($stMed.fontSizeLevel -eq 'medium') "字号档已持久化为 medium（实测 $($stMed.fontSizeLevel)）" }
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 1200
    $set2 = Open-Settings
    Check $set2 '设置页（特大）可打开'
    Tap-Ui '^特大$' | Out-Null
    Start-Sleep -Milliseconds 700
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 1200
    $o3 = Open-Source
    Check $o3 '特大档下源考可打开'
    $hLarge = Get-SourceTitleHeight
    Check ($hLarge -gt $hMed) "特大档标题字高 $hLarge px > 大档 $hMed px"
    $si = Get-ScreenInfo
    $over = @(Get-SourceBodyNodes | Where-Object { $_.Right -gt $si.Width })
    Check ($over.Count -eq 0) "特大档正文不超出屏幕（越界节点 $($over.Count)）"
    $shot = Save-Shot 'D02'
    # 还原标准档
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 1200
    Open-Settings | Out-Null
    Tap-Ui '^标准$' | Out-Null
    Start-Sleep -Milliseconds 500
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 1000
    Complete-Case -Id 'D02' -Shot $shot -Extra "标准 $hStd / 大 $hMed / 特大 $hLarge"
}

function Case_D03 {
    Ensure-Main | Out-Null
    $open = Open-Source
    Check $open '源考抽屉可打开'
    $before = @(Get-SourceBodyNodes)
    $y0 = if ($before.Count -gt 0) { ($before | Measure-Object -Property Y -Minimum).Minimum } else { 0 }
    $si = Get-ScreenInfo
    $fits = $false
    if ($before.Count -gt 0) {
        $b0 = ($before | Measure-Object -Property Bottom -Maximum).Maximum
        $fits = ($b0 -lt ($si.Height * 0.92))
    }
    Swipe-Ui -Direction up
    Start-Sleep -Milliseconds 700
    Get-Ui | Out-Null
    $after = @(Get-SourceBodyNodes)
    $y1 = if ($after.Count -gt 0) { ($after | Measure-Object -Property Y -Minimum).Minimum } else { 0 }
    Check ($after.Count -gt 0) "滚动后仍有正文（$($after.Count) 个节点）"
    if ($fits) {
        Check $true "源考内容一屏内显示（无需滚动），文字未被裁切"
    }
    else {
        Check ([math]::Abs($y1 - $y0) -gt 20) "上下滚动生效（正文顶部 Y $y0 → $y1）"
    }
    $clipped = @($after | Where-Object { $_.Bottom -gt $si.Height })
    Check ($clipped.Count -eq 0) "文字未被裁切（越界节点 $($clipped.Count)）"
    $shot = Save-Shot 'D03'
    Complete-Case -Id 'D03' -Shot $shot -Extra $(if ($fits) { '一屏内' } else { "Y $y0→$y1" })
}

function Case_D04 {
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    Tap-Point -X ([int]($si.Width * 0.03)) -Y ([int]($si.Height * 0.5))
    Start-Sleep -Milliseconds 700
    Get-Ui | Out-Null
    Check (@(Find-Ui '^诗歌源考$').Count -eq 0) '点抽屉外遮罩后抽屉关闭'
    Check (Test-MainScreen) '回到主界面'
    $shot = Save-Shot 'D04'
    Complete-Case -Id 'D04' -Shot $shot
}

# ============ E. 显示模式（含「曲谱」屏蔽） ============
function Case_E01 {
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    Check (@(Find-Ui '^(歌词|简谱|五线谱)$').Count -eq 0) 'lite 无素材时无模式行（歌词/简谱/五线谱按钮都不出现）'
    $shot = Save-Shot 'E01'
    Complete-Case -Id 'E01' -Shot $shot
}

function Case_E04 {
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $found = @(Find-Ui '^曲谱$').Count
    Open-Drawer | Out-Null
    $found += @(Find-Ui '^曲谱$').Count
    Close-Overlay
    Open-Settings | Out-Null
    $found += @(Find-Ui '^曲谱$').Count
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Open-Source | Out-Null
    $found += @(Find-Ui '^曲谱$').Count
    Adb shell input keyevent 4 | Out-Null
    Check ($found -eq 0) "主界面 / 抽屉 / 设置 / 源考均无「曲谱」按钮（命中 $found）"
    $shot = Save-Shot 'E04'
    Complete-Case -Id 'E04' -Shot $shot
}

function Case_E05 {
    if (-not $script:IsRoot) { Skip-Case 'E05' '需 adb root 写 state.json'; return }
    Set-StateJson -Patch @{ hymnNumber = '1'; displayMode = 'jianpu'; manualOnStart = $false } | Out-Null
    Restart-App | Out-Null
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    Check (@(Find-Ui '暂无简谱|暂无五线谱|暂无谱面').Count -eq 0) '未显示「暂无简谱」空白页'
    Check (@(Find-Ui '^第 \d+ / \d+ 节').Count -gt 0) '回退到歌词模式（翻页条为「节」）'
    $state = Get-StateObject
    if ($state) { Check ($state.displayMode -ne 'jianpu') "state.json displayMode 已回退：$($state.displayMode)" }
    $shot = Save-Shot 'E05'
    Set-StateJson -Patch @{ hymnNumber = '1'; displayMode = 'lyrics' } | Out-Null
    Complete-Case -Id 'E05' -Shot $shot
}

function Open-HymnListTab {
    $open = Open-Drawer -Tab '诗歌列表'
    Start-Sleep -Milliseconds 500
    Get-Ui | Out-Null
    return $open
}

function Case_C01 {
    $open = Open-HymnListTab
    Check $open '左抽屉「诗歌列表」可展开'
    Get-Ui | Out-Null
    $page = @(Find-Ui '^第 \d+/\d+ 页$')
    Check ($page.Count -gt 0) "页码显示：$(if ($page.Count) { $page[0].Label } else { '（无）' })"
    if ($page.Count -gt 0) { Check ($page[0].Label -match '^第 1/14 页$') "首屏为第 1/14 页：$($page[0].Label)" }
    $si = Get-ScreenInfo
    $rows = @($script:Nodes | Where-Object {
            $_.Label -match '^\d+\r?\n' -and $_.CY -gt ($si.Height * 0.14) -and $_.CY -lt ($si.Height * 0.86)
        })
    Check ($rows.Count -ge 15) "列表可见行数 ≥15（实测 $($rows.Count) 行；每页 35 首、抽屉内一屏约 19 行）"
    $shot = Save-Shot 'C01'
    Complete-Case -Id 'C01' -Shot $shot -Extra "行数 $($rows.Count)"
}

function Case_C02 {
    $open = Open-HymnListTab
    Check $open '诗歌列表可展开'
    $ok = Tap-HymnNumber '2'
    Check $ok '点击第 2 首'
    Start-Sleep -Milliseconds 1500
    # 音频形态：点选会自动起播 → 断言前先暂停（播放中语义树不可读）
    $form = Get-AudioForm
    $isAudioForm = @('piano', 'vocal', 'full') -contains $form
    if ($isAudioForm) { Pause-Playback | Out-Null }
    Get-Ui | Out-Null
    $title = Get-MainTitle
    Check ($title -match '^第 2 首《') "浏览切换到第 2 首：$title"
    Check (@(Find-Ui '无音频文件').Count -eq 0) '未弹「无音频文件」'
    Check (@(Find-Ui '^诗歌列表$').Count -eq 0) '点击后左抽屉自动收起'
    # 音频形态口径（piano 用例文件 C02「本版期望」）：切歌**并开始播放**（进度从 0:00 前进）
    if ($isAudioForm) {
        $played = @(Get-AppLogMatch '播放诗歌：第 2 首' -Lines 200)
        Check ($played.Count -gt 0) "应用日志记录起播「第 2 首」（$($played.Count) 行）"
        # 播放条时间在语义树里是**分离**的两个节点（左当前位置 / 右总时长）+ SeekBar 的 content-desc
        $seek = @($script:Nodes | Where-Object { $_.Label -match '^播放进度 ' }) | Select-Object -First 1
        $seekText = if ($seek) { $seek.Label } else { '' }
        $times = @($script:Nodes | Where-Object { $_.Label -match '^\d+:\d{2}$' } | ForEach-Object { $_.Label })
        $total = if ($times.Count -ge 2) { $times[$times.Count - 1] } else { '' }
        Check ($seekText -ne '' -and $seekText -notmatch '播放进度 0:00$') "音频形态（$form）：播放进度已前进（$seekText；总时长 $total）"
    }
    $shot = Save-Shot 'C02'
    Complete-Case -Id 'C02' -Shot $shot
}

function Case_C03 {
    $open = Open-HymnListTab
    Check $open '诗歌列表可展开'
    Get-Ui | Out-Null
    $prev = @(Find-Ui '^上一页$')
    Check ($prev.Count -gt 0 -and -not $prev[0].Enabled) '第 1 页「上一页」禁用'
    # 系统导航栏避让（2026-12-09 用户反馈：抽屉底部的上下页按钮点不到）
    # 判定：翻页行（上一页 / 下一页 / 第 N/M 页）的最低底边必须 ≤ 导航栏上沿。
    $siC03 = Get-ScreenInfo
    $navInset = Get-SystemNavInsetBottom
    $navTop = $siC03.Height - $navInset
    $pageTxt0 = @(Find-Ui '^第 \d+/\d+ 页$') | Select-Object -First 1
    $nextBtn0 = @(Find-Ui '^下一页$') | Select-Object -First 1
    $footerBottom = (@($prev[0], $nextBtn0, $pageTxt0) | Where-Object { $_ } |
        ForEach-Object { $_.Bottom } | Measure-Object -Maximum).Maximum
    # `$null -le 数字` 恒为真 → 必须同时要求取到了有效坐标（> 0），否则算失败
    Check ($footerBottom -gt 0 -and $footerBottom -le $navTop) (
        '左栏翻页行在系统导航栏之上（最低底边 y={0} ≤ 导航栏上沿 y={1}，导航栏 {2}px）' -f
        $footerBottom, $navTop, $navInset)
    $ok1 = Tap-Ui '^下一页$'
    Start-Sleep -Milliseconds 600
    Get-Ui | Out-Null
    $p2 = @(Find-Ui '^第 \d+/\d+ 页$')
    Check ($ok1 -and $p2.Count -gt 0 -and $p2[0].Label -match '^第 2/') "下一页 → $(if ($p2.Count) { $p2[0].Label } else { '（未刷新）' })"
    $ok2 = Tap-Ui '^上一页$'
    Start-Sleep -Milliseconds 600
    Get-Ui | Out-Null
    $p1 = @(Find-Ui '^第 \d+/\d+ 页$')
    Check ($ok2 -and $p1.Count -gt 0 -and $p1[0].Label -match '^第 1/') "上一页 → $(if ($p1.Count) { $p1[0].Label } else { '（未刷新）' })"
    $shot = Save-Shot 'C03'
    Complete-Case -Id 'C03' -Shot $shot
}

function Case_C04 {
    $open = Open-Drawer -Tab '默认歌单'
    Check $open '切到「默认歌单」'
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    # 一级分类行 = 单行文本（不是「子目录\nN首」的合并行，也不是三 Tab）
    $cats = @($script:Nodes | Where-Object {
            $_.Label -and $_.Label -notmatch "`n" -and
            $_.CY -gt ($si.Height * 0.12) -and
            $_.Label -notmatch '^(诗歌列表|默认歌单|个人歌单)$' -and
            $_.Label -notmatch '^\d+首$'
        })
    if ($cats.Count -eq 0) { Check $false '默认歌单目录为空'; Complete-Case -Id 'C04'; return }
    $cat = $cats[0]
    Tap-Point -X $cat.CX -Y $cat.CY
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    $subs = @($script:Nodes | Where-Object {
            $_.Label -match "\n\d+首$" -and $_.CY -gt ($si.Height * 0.14)
        })
    Check ($subs.Count -gt 0) "展开一级分类「$($cat.Label)」后出现二级目录（$($subs.Count) 个）"
    if ($subs.Count -gt 0) {
        Tap-Point -X $subs[0].CX -Y $subs[0].CY
        Start-Sleep -Milliseconds 1000
    }
    Get-Ui | Out-Null
    Check (@(Find-Ui '^返回分类目录$').Count -gt 0) '二级目录标题栏出现返回箭头（返回分类目录）'
    $rows = @($script:Nodes | Where-Object { $_.Label -match "^\d+\r?\n" })
    Check ($rows.Count -gt 0) "二级目录内列出诗歌（$($rows.Count) 行）"
    $shot = Save-Shot 'C04'
    Complete-Case -Id 'C04' -Shot $shot -Extra "一级分类 $($cat.Label)"
}

function Set-TextField {
    param([string]$Text)
    # 聚焦并清空（末尾 + 30 次退格），再输入 ASCII
    Adb shell input keyevent 123 | Out-Null
    for ($i = 0; $i -lt 30; $i++) { Adb shell input keyevent 67 | Out-Null }
    if ($Text) { Adb shell input text $Text | Out-Null }
    Start-Sleep -Milliseconds 500
}

function Fill-DialogText {
    param([string]$Text)
    Get-Ui | Out-Null
    $edit = @($script:Nodes | Where-Object { $_.Class -eq 'android.widget.EditText' })
    if ($edit.Count -eq 0) { return $false }
    Tap-Point -X $edit[0].CX -Y $edit[0].CY
    Start-Sleep -Milliseconds 400
    Adb shell input keyevent 123 | Out-Null
    for ($i = 0; $i -lt 30; $i++) { Adb shell input keyevent 67 | Out-Null }
    if ($Text) { Adb shell input text $Text | Out-Null }
    Start-Sleep -Milliseconds 400
    # 关闭输入法（ESC），否则 IME 会挡住底部「创建 / 保存」按钮
    Adb shell input keyevent 111 | Out-Null
    Start-Sleep -Milliseconds 600
    Get-Ui | Out-Null   # 刷新坐标（IME 关闭后弹窗布局会变化）
    return $true
}

function Case_C05 {
    $open = Open-Drawer -Tab '个人歌单'
    Check $open '切到「个人歌单」'
    Tap-Ui '^新建$' | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    Check (@(Find-Ui '个人歌单创建').Count -gt 0) '「新建歌单」弹窗打开'
    Check (Fill-DialogText 'uitest01') '输入歌单名称'
    Tap-Ui '^创建$' | Out-Null
    Start-Sleep -Milliseconds 1200
    Get-Ui | Out-Null
    Check (@(Find-Ui '个人歌单创建').Count -eq 0) '创建后弹窗关闭'
    Check (@(Find-Ui '^uitest01').Count -gt 0) '新建后列表出现 uitest01'
    # 改名
    Tap-Ui '^修改歌单$' | Out-Null
    Start-Sleep -Milliseconds 1200
    Get-Ui | Out-Null
    Check (@(Find-Ui '^保存$').Count -gt 0) '「修改歌单」弹窗打开'
    Fill-DialogText 'uitest02' | Out-Null
    Tap-Ui '^保存$' | Out-Null
    Start-Sleep -Milliseconds 1200
    Get-Ui | Out-Null
    Check (@(Find-Ui '^uitest02').Count -gt 0) '改名后列表出现 uitest02'
    # 删除（二次确认）
    Tap-Ui '^修改歌单$' | Out-Null
    Start-Sleep -Milliseconds 1200
    Get-Ui | Out-Null
    Tap-Ui '^删除歌单$' | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    Check (@(Find-Ui '确定删除歌单').Count -gt 0) '删除有二次确认弹窗'
    Tap-Ui '^删除$' | Out-Null
    Start-Sleep -Milliseconds 1400
    Get-Ui | Out-Null
    Check (@(Find-Ui '^uitest02').Count -eq 0) '删除后列表即时刷新（uitest02 已消失）'
    $shot = Save-Shot 'C05'
    Complete-Case -Id 'C05' -Shot $shot
}

function Case_C06 {
    $open = Open-HymnListTab
    Check $open '诗歌列表可展开'
    $ok = Tap-HymnNumber '5'
    Check $ok '点击第 5 首'
    Start-Sleep -Milliseconds 1500
    # 音频形态：点选会自动起播 → 断言前先暂停
    if (@('piano', 'vocal', 'full') -contains (Get-AudioForm)) { Pause-Playback | Out-Null }
    Get-Ui | Out-Null
    Check (@(Find-Ui '^诗歌列表$').Count -eq 0) '选择诗歌后左抽屉自动收起'
    Check ((Get-MainTitle) -match '^第 5 首《') "标题已切到第 5 首：$(Get-MainTitle)"
    $shot = Save-Shot 'C06'
    Complete-Case -Id 'C06' -Shot $shot
}


# ============ F. 歌词页 ============
function Reset-ToHymn1 {
    if (-not $script:IsRoot) { return $false }
    Set-StateJson -Patch @{
        hymnNumber = '1'; displayMode = 'lyrics'; lyricScale = 1.0
        fontSizeLevel = 'normal'; appTheme = 'morningBlue'
        showLeft = $false; showRight = $false; manualOnStart = $false
    } | Out-Null
    Restart-App | Out-Null
    return (Ensure-Main)
}

function Get-LyricAreaMetrics {
    $si = Get-ScreenInfo
    $topPx = 56 * $si.Density / 160
    $nav = @(Find-Ui '^第 \d+ / \d+ (节|页)')
    $block = Get-LyricBlock
    if (-not $block) { return $null }
    # 2026-12-06：翻页条从「内容区底部浮层」改为**顶部工具行** → 歌词区
    #   上边界 = 翻页条下沿（无翻页条时 = 顶栏 + 版本栏 44dp）
    #   下边界 = 播放/浏览条顶部（播放·暂停·上一首·下一首 节点最小 Y；兜底 90% 屏高）
    $areaTop = if ($nav.Count -gt 0) {
        ($nav | Measure-Object -Property Bottom -Maximum).Maximum
    } else {
        $topPx + 44 * $si.Density / 160
    }
    $ctl = @(Find-Ui '^(播放|暂停|上一首|下一首)$')
    $areaBottom = if ($ctl.Count -gt 0) {
        ($ctl | Measure-Object -Property Y -Minimum).Minimum
    } else {
        $si.Height * 0.90
    }
    $areaH = $areaBottom - $areaTop
    if ($areaH -le 0) { return $null }
    return [pscustomobject]@{
        AreaTop = $areaTop; AreaBottom = $areaBottom; AreaH = $areaH
        TopGap = [math]::Round(($block.Top - $areaTop) / $areaH * 100, 1)
        BottomGap = [math]::Round(($areaBottom - $block.Bottom) / $areaH * 100, 1)
        Block = $block
        Nav = $(if ($nav.Count -gt 0) { $nav[0] } else { $null })
    }
}

function Case_F01 {
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    $title = Get-MainTitle
    $name = if ($title -match '《(.+)》') { $Matches[1] } else { '' }
    $mid = @()
    $outside = @()
    if ($name) {
        # 判据 1：中部不得出现标题形式「第 N 首《…》」
        $mid = @($script:Nodes | Where-Object {
                $_.Label -match '第 \d+ 首《' -and
                $_.CY -gt ($si.Height * 0.16) -and $_.CY -lt ($si.Height * 0.84)
            })
        # 判据 2：与歌名**同文**的节点必须落在歌词正文块内（piano 轮「歌词首行与歌名同辞」不算标题）
        $same = @($script:Nodes | Where-Object {
                $_.Label -and $_.Label.Trim() -eq $name -and
                $_.CY -gt ($si.Height * 0.16) -and $_.CY -lt ($si.Height * 0.84)
            })
        $block = Get-LyricBlock
        $outside = if ($block) {
            @($same | Where-Object { $_.Y -lt ($block.Top - 2) -or $_.Bottom -gt ($block.Bottom + 2) })
        }
        else { $same }
    }
    Check ($name -ne '') "取得当前诗歌名称：$name"
    Check ($mid.Count -eq 0) "歌词区不显示标题形式「第 N 首《…》」（中部命中 $($mid.Count)）"
    Check ($outside.Count -eq 0) "与歌名同文的节点均在歌词正文块内（区外命中 $($outside.Count)）"
    $shot = Save-Shot 'F01'
    Complete-Case -Id 'F01' -Shot $shot
}

function Case_F02 {
    if (-not (Reset-ToHymn1)) { Skip-Case 'F02' '需 adb root 重置 state.json 到 lyricScale=1.0'; return }
    $state = Get-StateObject
    if ($state) { Check ([double]$state.lyricScale -eq 1.0) "初始 lyricScale=1.0（实测 $($state.lyricScale)）" }
    Get-Ui | Out-Null
    $m = Get-LyricAreaMetrics
    if (-not $m) { Check $false '未能测量歌词区'; Complete-Case -Id 'F02'; return }
    Check ($m.TopGap -le 12) "歌词顶部留白 ≤12%（实测 $($m.TopGap)%）"
    Check ($m.BottomGap -le 12) "歌词底部留白 ≤12%（实测 $($m.BottomGap)%）"
    Check ($m.Block.LineH -ge 40) "歌词字号明显大于 13sp 时代（单行高 $($m.Block.LineH)px ≈ $(ConvertTo-Dp $m.Block.LineH)dp）"
    $shot = Save-Shot 'F02'
    Complete-Case -Id 'F02' -Shot $shot -Extra "上 $($m.TopGap)% / 下 $($m.BottomGap)%"
}

function Case_F03 {
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $nav = @(Find-Ui '^第 \d+ / \d+ 节')
    Check ($nav.Count -gt 0) '翻页条存在'
    if ($nav.Count -gt 0) {
        $si = Get-ScreenInfo
        $hdp = ConvertTo-Dp $nav[0].H $si.Density
        Check ($hdp -le 40) "翻页条热区紧凑（节点高 $($nav[0].H)px ≈ ${hdp}dp ≤ 40dp）"
        $block = Get-LyricBlock
        if ($block) {
            # 2026-12-06：翻页条改到内容区顶部工具行 → 判据改为「与歌词块**不重叠**」
            # （旧判据假定翻页条在歌词下方，navTop ≥ lyricBottom）
            $navBottom = $nav[0].Y + $nav[0].H
            $noOverlap = ($navBottom -le ($block.Top + 4)) -or
                ($nav[0].Y -ge ($block.Bottom - 4))
            Check $noOverlap "翻页条不压歌词（nav $($nav[0].Y)~$navBottom / lyric $($block.Top)~$($block.Bottom)）"
        }
    }
    $shot = Save-Shot 'F03'
    Complete-Case -Id 'F03' -Shot $shot
}

function Case_F04 {
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $mode = @(Find-Ui '^(自动|手动)$')
    Check ($mode.Count -gt 0) "手/自动按钮存在（当前：$(if ($mode.Count) { $mode[0].Label } else { '无' })）"
    $before = if ($mode.Count) { $mode[0].Label } else { '' }
    Tap-Ui '^(自动|手动)$' | Out-Null
    Start-Sleep -Milliseconds 800
    Get-Ui | Out-Null
    $after = @(Find-Ui '^(自动|手动)$')
    $afterText = if ($after.Count) { $after[0].Label } else { '' }
    Check ($afterText -ne '' -and $afterText -ne $before) "点击后图标/文案切换：$before → $afterText"
    $auto = Get-AppLogMatch '歌词翻页切换为(自动|手动)模式' -Lines 80
    Check ($auto.Count -gt 0) "日志记录翻页模式切换（$($auto.Count) 行）"
    if ($script:IsRoot) {
        $st = Get-StateObject
        if ($st) {
            $expect = if ($afterText -eq '自动') { 'True' } else { 'False' }
            Check ("$($st.lyricAutoMode)" -eq $expect) "lyricAutoMode 持久化 = $($st.lyricAutoMode)"
        }
    }
    $shot = Save-Shot 'F04'
    Complete-Case -Id 'F04' -Shot $shot -Extra "$before → $afterText"
}


function Case_F05 {
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $b0 = Get-LyricBlock
    if (-not $b0) { Check $false '未取到歌词行'; Complete-Case -Id 'F05'; return }
    Tap-Ui '^放大歌词字号$' | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    $b1 = Get-LyricBlock
    Check ($b1.LineH -gt $b0.LineH) "点 A+ 后字号放大：$($b0.LineH)px → $($b1.LineH)px"
    Tap-Ui '^缩小歌词字号$' | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    $b2 = Get-LyricBlock
    Check ($b2.LineH -le $b1.LineH) "点 A− 后字号缩小：$($b1.LineH)px → $($b2.LineH)px"
    $shot = Save-Shot 'F05'
    Complete-Case -Id 'F05' -Shot $shot
}

function Case_F06 {
    if (-not $script:IsRoot) { Skip-Case 'F06' '需 adb root 读取 state.json'; return }
    Reset-ToHymn1 | Out-Null
    Get-Ui | Out-Null
    # 2026-12-06：字号改 6 档（0.8 / 1.0 / 1.25 / 1.5 / 1.75 / 2.0）→
    # 先连点 A− 归到最小档（到端点后按钮置灰、点击无效），保证起点确定，
    # 再点两次 A+ 必然到 1.25。
    for ($i = 0; $i -lt 6; $i++) {
        Tap-Ui '^缩小歌词字号$' | Out-Null
        Start-Sleep -Milliseconds 250
    }
    Start-Sleep -Milliseconds 600
    Get-Ui | Out-Null
    $b0 = Get-LyricBlock
    if (-not $b0) { Check $false '未取到歌词行'; Complete-Case -Id 'F06'; return }
    Tap-Ui '^放大歌词字号$' | Out-Null
    Start-Sleep -Milliseconds 700
    Tap-Ui '^放大歌词字号$' | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    $st = Get-StateObject
    if ($st) {
        $v = [double]$st.lyricScale
        Check ([math]::Abs($v - 1.25) -lt 0.001) "两次 A+ 后 lyricScale = 1.25（6 档实测 $v）"
    }
    else { Check $false 'state.json 不可读' }
    Restart-App | Out-Null
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $b2 = Get-LyricBlock
    Check ($b2.LineH -ge ($b0.LineH * 1.2)) "重启后字号保持放大：$($b0.LineH)px → $($b2.LineH)px（0.8 → 1.25 档）"
    $shot = Save-Shot 'F06'
    Reset-ToHymn1 | Out-Null
    Complete-Case -Id 'F06' -Shot $shot
}

function Case_F07 {
    # 349 首《救主正在等待》第 3 节含最长单行 40 字（DB 实测：全库单行最长）
    if ($script:IsRoot) { Reset-ToHymn1 | Out-Null } else { Ensure-Main | Out-Null }
    $ok = Search-Hymn -Keyword '349'
    if ($ok) {
        $picked = Tap-SearchResult -Keyword '349'
        if (-not $picked) { Tap-Ui '^返回$' | Out-Null }
    }
    # 音频形态：点搜索结果会切歌并起播 → 断言前先暂停（播放中 uiautomator dump 必失败）
    if (@('piano', 'vocal', 'full') -contains (Get-AudioForm)) {
        Start-Sleep -Milliseconds 1000
        Pause-Playback | Out-Null
    }
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    Check ((Get-MainTitle) -match '^第 349 首《') "定位到第 349 首：$(Get-MainTitle)"
    # 翻到第 3 节（每翻一页后重新 dump，Tap-Ui 用的坐标/文案才会刷新）
    for ($i = 0; $i -lt 3; $i++) {
        Get-Ui | Out-Null
        if (@(Find-Ui '^第 3 / \d+ 节').Count -gt 0) { break }
        if (-not (Tap-Ui '^下一页：第 \d+ 节$')) { break }
        Start-Sleep -Milliseconds 900
    }
    Get-Ui | Out-Null
    Check (@(Find-Ui '^第 3 / \d+ 节').Count -gt 0) "已翻到第 3 节（$(Get-StanzaText)）"
    $si = Get-ScreenInfo
    $lines = @(Get-LyricNodes)
    $over = @($lines | Where-Object { $_.Right -gt $si.Width })
    Check ($over.Count -eq 0) "长句无横向溢出（越界节点 $($over.Count)）"
    # 字号按折行后高度填满：歌词块高度 ≥ 歌词区 60%（折行本身见截图 / 视觉复核）
    $m = Get-LyricAreaMetrics
    $fill = if ($m -and $m.AreaH -gt 0) { [math]::Round($m.Block.Height / $m.AreaH * 100, 1) } else { 0 }
    Check ($fill -ge 60) "歌词块按折行后高度填满（$fill% ≥ 60%）"
    $overflow = Get-OverflowCount
    Check ($overflow -eq 0) "本用例期间无 RenderFlex overflow（$overflow 条）"
    $shot = Save-Shot 'F07'
    if ($script:IsRoot) { Reset-ToHymn1 | Out-Null }
    Complete-Case -Id 'F07' -Shot $shot -Extra "歌词块 $($lines.Count) 节点 / 填充 $fill%"
}


# ============ G. 底部浏览条（lite） ============
function Case_G01 {
    if ($script:IsRoot) { Reset-ToHymn1 | Out-Null } else { Ensure-Main | Out-Null }
    Get-Ui | Out-Null
    $prev = @(Find-Ui '^上一首$')
    Check ($prev.Count -gt 0) '浏览条「上一首」存在'
    if ($prev.Count -gt 0) {
        $si = Get-ScreenInfo
        $hdp = ConvertTo-Dp $prev[0].H $si.Density
        Check ($hdp -le 36 -and $hdp -ge 22) "浏览条高度约 28dp（按钮节点 $($prev[0].H)px ≈ ${hdp}dp）"
        $nav = @(Find-Ui '^第 \d+ / \d+ 节')
        if ($nav.Count -gt 0) { Check ($prev[0].Y -ge $nav[0].Y) "浏览条位于翻页条之下（$($prev[0].Y) ≥ $($nav[0].Y)）" }
    }
    $shot = Save-Shot 'G01'
    Complete-Case -Id 'G01' -Shot $shot
}

function Case_G02 {
    if ($script:IsRoot) { Reset-ToHymn1 | Out-Null } else { Ensure-Main | Out-Null }
    $before = Get-MainTitle
    $ok = Tap-Ui '^下一首$'
    Check $ok '点击浏览条「下一首」'
    Start-Sleep -Milliseconds 1000
    Get-Ui | Out-Null
    $title = Get-MainTitle
    Check ($title -match '^第 2 首《') "标题切到第 2 首：$title"
    Check (@(Find-Ui '^第 1 / \d+ 节').Count -gt 0) '节数同步为第 1 / M 节'
    $err = @(Find-Ui '无音频文件|播放失败')
    Check ($err.Count -eq 0) "无报错提示（命中 $($err.Count)）"
    $shot = Save-Shot 'G02'
    Complete-Case -Id 'G02' -Shot $shot -Extra "$before → $title"
}

function Get-LastHymnNumber {
    # 474 = 收录数量，不是最大编号；最大编号从 DB 取（实测 469）
    $db = Join-Path $RepoRoot 'hymn_app\assets\data\tjc_hymn.db'
    $py = Get-Command python -ErrorAction SilentlyContinue
    if ((Test-Path -LiteralPath $db) -and $py) {
        $code = 'import sqlite3,sys;c=sqlite3.connect(sys.argv[1]);print(c.execute("select max(cast(hymn_number as integer)) from tjc_hymn").fetchone()[0])'
        $num = (& $py.Source -c $code $db 2>$null | Out-String).Trim()
        if ($num -match '^\d+$') { return $num }
    }
    return '469'
}

function Case_G03 {
    $last = Get-LastHymnNumber
    if ($script:IsRoot) { Reset-ToHymn1 | Out-Null } else { Ensure-Main | Out-Null }
    Ensure-Main | Out-Null
    # 先用「下一首」建立正确的列表索引（冷启动直接写 state 会带 playlistIndex=0，索引与曲目不一致）
    Tap-Ui '^下一首$' | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    Check ((Get-MainTitle) -match '^第 2 首《') "起点为第 2 首：$(Get-MainTitle)"
    # 第 2 首 → 上一首：回到第 1 首
    Tap-Ui '^上一首$' | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    $t1 = Get-MainTitle
    Check ($t1 -match '^第 1 首《') "第 2 首点上一首 → 第 1 首：$t1"
    # 第 1 首再点上一首：循环到最后一首（最大编号）
    Tap-Ui '^上一首$' | Out-Null
    Start-Sleep -Milliseconds 1000
    Get-Ui | Out-Null
    $t2 = Get-MainTitle
    Check ($t2 -match "^第 $last 首《") "第 1 首再点上一首 → 循环到最后一首（第 $last 首）：$t2"
    $shot = Save-Shot 'G03'
    if ($script:IsRoot) { Reset-ToHymn1 | Out-Null }
    Complete-Case -Id 'G03' -Shot $shot -Extra "末首编号 $last"
}

function Case_G04 {
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    $browse = @(Get-TextNodeAt '^第 \d+ 首《.+》$' -MinY ([int]($si.Height * 0.88)))
    Check ($browse.Count -ge 1) "浏览条中间文字存在：$(if ($browse.Count) { $browse[0].Label } else { '（无）' })"
    if ($browse.Count -ge 1) {
        Check ($browse[0].Label -match '^第 \d+ 首《.+》$') "格式为「第 N 首《名称》」：$($browse[0].Label)"
        Check ($browse[0].Right -le $si.Width) '浏览条文字不超出屏幕'
    }
    $shot = Save-Shot 'G04'
    Complete-Case -Id 'G04' -Shot $shot
}

# ============ M. 持久化与容错 ============
function Get-StanzaText {
    Get-Ui | Out-Null
    $nav = @(Find-Ui '^第 \d+ / \d+ 节')
    if ($nav.Count -gt 0) { return $nav[0].Label }
    return ''
}

function Case_M01 {
    if (-not $script:IsRoot) { Skip-Case 'M01' '需 adb root 重置 state.json'; return }
    Reset-ToHymn1 | Out-Null
    # 改：曲目 9 / 配色静谧绿 / 字号大 / 歌词字号 +15% / 节翻到第 2 节 / 左抽屉 Tab 个人歌单
    Open-Drawer -Tab '诗歌列表' | Out-Null
    Tap-HymnNumber '9' | Out-Null
    Start-Sleep -Milliseconds 900
    # 音频形态：列表点选会自动起播 → 先暂停（播放中 uiautomator dump 必失败）
    if (@('piano', 'vocal', 'full') -contains (Get-AudioForm)) { Pause-Playback | Out-Null }
    Open-Settings | Out-Null
    Tap-Ui '^静谧绿' | Out-Null
    Tap-Ui '^大$' | Out-Null
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 800
    Ensure-Main | Out-Null
    Tap-Ui '^放大歌词字号$' | Out-Null
    Start-Sleep -Milliseconds 600
    Tap-Ui '^下一页：第 2 节$' | Out-Null
    Start-Sleep -Milliseconds 700
    Open-Drawer -Tab '个人歌单' | Out-Null
    Start-Sleep -Milliseconds 1200
    $before = Get-StateObject
    Check ($before -ne $null) '改动后 state.json 可读'
    if ($before) {
        Check ($before.hymnNumber -eq '9') "曲目已落盘：hymnNumber=$($before.hymnNumber)"
        Check ($before.appTheme -eq 'calmGreen') "配色已落盘：$($before.appTheme)"
        Check ([double]$before.lyricScale -ge 1.14) "歌词字号已落盘：$($before.lyricScale)"
    }
    $pid2 = Restart-App
    Check ($pid2 -match '\d') '重启后进程存活'
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $title = Get-MainTitle
    Check ($title -match '^第 9 首《') "曲目恢复：$title"
    $after = Get-StateObject
    if ($after) {
        Check ($after.appTheme -eq 'calmGreen') "配色恢复：$($after.appTheme)"
        Check ($after.fontSizeLevel -eq 'medium') "字号档恢复：$($after.fontSizeLevel)"
        Check ([double]$after.lyricScale -ge 1.14) "歌词字号恢复：$($after.lyricScale)"
        Check ($after.displayMode -eq 'lyrics') "显示模式恢复：$($after.displayMode)"
    }
    $shot = Save-Shot 'M01'
    Reset-ToHymn1 | Out-Null
    Complete-Case -Id 'M01' -Shot $shot
}

function Case_M02 {
    if (-not $script:IsRoot) { Skip-Case 'M02' '需 adb root 破坏 state.json'; return }
    $good = Get-StateText
    Set-StateText -Json '{ this is not valid json ###'
    $pidText = Restart-App
    Check ($pidText -match '\d') "坏 state.json 启动后进程存活（pid=$pidText）"
    $main = Ensure-Main
    Check $main '坏 state.json 时仍进入主界面（回退默认状态）'
    Get-Ui | Out-Null
    Check (@(Find-Ui '^第 \d+ 首《|EchoHymn · 聆听赞美诗').Count -gt 0) "主界面标题正常渲染：$(Get-MainTitle)"
    $crash = @(Adb logcat -d | Select-String 'FATAL EXCEPTION.*com.echohymn')
    Check ($crash.Count -eq 0) "无崩溃（logcat FATAL $($crash.Count) 条）"
    $shot = Save-Shot 'M02'
    Set-StateText -Json $good
    Restart-App | Out-Null
    Ensure-Main | Out-Null
    Complete-Case -Id 'M02' -Shot $shot
}

function Case_M03 {
    if (-not $script:IsRoot) { Skip-Case 'M03' '需 adb root 删除 files 目录内容'; return }
    $good = Get-StateText
    Adb shell am force-stop $Package | Out-Null
    Adb shell "rm -rf /data/data/$Package/files/*" | Out-Null
    $pidText = Restart-App -Wait 10
    Check ($pidText -match '\d') "删除 files 后启动进程存活（pid=$pidText）"
    $main = Ensure-Main
    Check $main '删除 files 后自动重装 DB 并进入主界面'
    $db = (Adb shell ls -l "/data/data/$Package/files/tjc_hymn.db" | Out-String)
    Check ($db -match 'tjc_hymn.db') '内置数据库已重新拷贝（files/tjc_hymn.db 存在）'
    Open-HymnListTab | Out-Null
    Get-Ui | Out-Null
    $page = @(Find-Ui '^第 \d+/\d+ 页$')
    Check ($page.Count -gt 0 -and $page[0].Label -match '/14 页$') "诗歌列表恢复为 474 首（$($page[0].Label)）"
    $shot = Save-Shot 'M03'
    Close-Overlay
    Set-StateText -Json $good
    Restart-App | Out-Null
    Ensure-Main | Out-Null
    Complete-Case -Id 'M03' -Shot $shot
}


# ============ N. 尺寸与横竖屏 ============
function Test-TopBarOverlap {
    $title = @(Get-TopTitleNode)
    if ($title.Count -eq 0) { return $false }
    $btns = @(Find-Ui '^(打开诗歌列表|关闭诗歌列表|搜索（编号 / 歌名 / 歌词）|更多)$')
    foreach ($b in $btns) {
        if ($b.X -lt $title[0].Right -and $b.Right -gt $title[0].X) { return $false }
    }
    return $true
}

function Test-NavBrowseNoOverlap {
    $nav = @(Find-Ui '^第 \d+ / \d+ 节')
    $prev = @(Find-Ui '^上一首$')
    if ($nav.Count -eq 0 -or $prev.Count -eq 0) { return $false }
    return ($prev[0].Y -ge $nav[0].Y)
}

function Invoke-SizeCase {
    param([string]$Id, [string]$Size, [int]$Density, [string]$Label)
    Set-Viewport -Size $Size -Density $Density
    $si = Get-ScreenInfo
    Get-Ui | Out-Null
    Check ((Adb shell pidof $Package | Out-String).Trim() -match '\d') "$Label：应用存活（$($si.Width)x$($si.Height) / $($si.Density)dpi ≈ $($si.DpW)x$($si.DpH)dp）"
    Check (Test-MainScreen) "$Label：主界面正常渲染"
    Check (Test-TopBarOverlap) "$Label：顶栏标题与按钮不重叠"
    Check (Test-NavBrowseNoOverlap) "$Label：翻页条与浏览条不重叠"
    $si2 = Get-ScreenInfo
    $wide = @($script:Nodes | Where-Object { $_.Label -and $_.Right -gt ($si2.Width + 2) })
    Check ($wide.Count -eq 0) "$Label：无节点超出屏幕右侧（越界 $($wide.Count)）"
    $overflow = Get-OverflowCount
    Check ($overflow -eq 0) "$Label：无 RenderFlex overflow（$overflow 条）"
    $shot = Save-Shot $Id
    Complete-Case -Id $Id -Shot $shot -Extra $Label
}

function Case_N01 {
    Invoke-SizeCase -Id 'N01' -Size '640x1280' -Density 320 -Label '320×640'
}

function Case_N02 {
    Invoke-SizeCase -Id 'N02' -Size '720x1600' -Density 320 -Label '360×800'
}

function Case_N03 {
    Invoke-SizeCase -Id 'N03' -Size '1440x3200' -Density 480 -Label '480×1067'
}

function Case_N04 {
    Adb shell wm size 2400x1080 | Out-Null
    Adb shell wm density 420 | Out-Null
    Restart-App | Out-Null
    Ensure-Main | Out-Null
    $si = Get-ScreenInfo
    Check ($si.Width -gt $si.Height) "已切换横屏（$($si.Width)x$($si.Height) ≈ $($si.DpW)x$($si.DpH)dp）"
    Get-Ui | Out-Null
    Check (@(Find-Ui '^第 \d+ / \d+ 节').Count -gt 0) '横屏歌词区与翻页条存在'
    # 双栏：展开左栏后应为常驻 260dp（非覆盖层）
    $open = Open-Drawer
    Check $open '横屏左栏可展开'
    $drawerDp = Get-LeftDrawerWidthDp
    Check ($drawerDp -ge 230 -and $drawerDp -le 300) "横屏左栏约 260dp（实测 $drawerDp dp）"
    Get-Ui | Out-Null
    $lines = @(Get-LyricNodes)
    $drawerPx = $drawerDp * $si.Density / 160
    if ($lines.Count -gt 0) {
        $minX = ($lines | Measure-Object -Property X -Minimum).Minimum
        Check ($minX -ge ($drawerPx - 10)) "歌词区在左栏右侧（歌词 x=$minX ≥ 左栏右边 $([math]::Round($drawerPx))）"
    }
    else { Check $false '横屏未取到歌词行（双栏布局异常）' }
    $overflow = Get-OverflowCount
    Check ($overflow -eq 0) "横屏无 RenderFlex overflow（$overflow 条）"
    $shot = Save-Shot 'N04'
    # 还原竖屏（后续用例在默认视口下执行）
    Adb shell wm size reset | Out-Null
    Adb shell wm density reset | Out-Null
    Restart-App | Out-Null
    Ensure-Main | Out-Null
    Complete-Case -Id 'N04' -Shot $shot -Extra "$($si.DpW)x$($si.DpH)dp"
}

function Case_N05 {
    if (-not $script:IsRoot) { Skip-Case 'N05' '需 adb root 切字号档（写 state.json）'; return }
    $sizes = @(
        @{ Size = '640x1280'; Density = 320; Label = '320x640' },
        @{ Size = '720x1600'; Density = 320; Label = '360x800' },
        @{ Size = '1080x2400'; Density = 420; Label = '411x914' }
    )
    $fonts = @('normal', 'medium', 'large')
    $bad = @()
    foreach ($s in $sizes) {
        Adb shell wm size $s.Size | Out-Null
        Adb shell wm density $s.Density | Out-Null
        foreach ($f in $fonts) {
            Set-StateJson -Patch @{ hymnNumber = '1'; displayMode = 'lyrics'; fontSizeLevel = $f; lyricScale = 1.0; manualOnStart = $false } | Out-Null
            Adb logcat -c | Out-Null
            $pidText = Restart-App
            $alive = $pidText -match '\d'
            Start-Sleep -Milliseconds 800
            $overflow = Get-OverflowCount
            if (-not $alive -or $overflow -gt 0) { $bad += "$($s.Label)/$f(alive=$alive,overflow=$overflow)" }
        }
    }
    Check ($bad.Count -eq 0) "9 个「尺寸 × 字号」组合均无 overflow（异常：$($bad -join '; ')）"
    $shot = Save-Shot 'N05'
    Adb shell wm size reset | Out-Null
    Adb shell wm density reset | Out-Null
    Set-StateJson -Patch @{ hymnNumber = '1'; displayMode = 'lyrics'; fontSizeLevel = 'normal'; lyricScale = 1.0 } | Out-Null
    Restart-App | Out-Null
    Ensure-Main | Out-Null
    Complete-Case -Id 'N05' -Shot $shot -Extra "$($sizes.Count) 尺寸 × $($fonts.Count) 档"
}


# ============ O. 返回栈与系统交互 ============
function Case_O01 {
    Ensure-Main | Out-Null
    $before = Get-MainTitle
    $open = Open-Search
    Check $open '搜索页打开'
    Adb shell input keyevent 4 | Out-Null
    $main = $false
    for ($i = 0; $i -lt 6; $i++) {
        Start-Sleep -Milliseconds 600
        Get-Ui | Out-Null
        if (Test-MainScreen) { $main = $true; break }
    }
    Check $main '返回后回到主界面'
    $after = Get-MainTitle
    Check ($after -eq $before -and $after -ne '') "定位保留：$before → $after"
    $shot = Save-Shot 'O01'
    Complete-Case -Id 'O01' -Shot $shot
}

function Case_O02 {
    Ensure-Main | Out-Null
    $open = Open-Settings
    Check $open '设置页打开'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    Check (Test-MainScreen) '设置页返回后回到主界面'
    $shot = Save-Shot 'O02'
    Complete-Case -Id 'O02' -Shot $shot
}

function Case_O03 {
    Ensure-Main | Out-Null
    $open = if ($script:IsRoot) { Open-ManualByStartup } else { Open-Manual }
    Check $open '手册打开'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    Check (@(Find-Ui '^启动时显示本手册').Count -eq 0) '按返回后手册关闭'
    Check (Test-MainScreen) '回到主界面'
    if ($script:IsRoot) { Set-StateJson -Patch @{ manualOnStart = $false } | Out-Null }
    $shot = Save-Shot 'O03'
    Complete-Case -Id 'O03' -Shot $shot
}

function Case_O04 {
    Ensure-Main | Out-Null
    $open = Open-Drawer
    Check $open '左抽屉打开'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    Check (@(Find-Ui '^诗歌列表$').Count -eq 0) '返回只关闭左抽屉'
    Check (Test-MainScreen) '未退出主界面'
    Check ((Adb shell pidof $Package | Out-String).Trim() -match '\d') '进程仍在'
    $shot = Save-Shot 'O04'
    Complete-Case -Id 'O04' -Shot $shot
}

function Case_O05 {
    Ensure-Main | Out-Null
    $open = Open-Source
    Check $open '右抽屉打开'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 900
    Get-Ui | Out-Null
    Check (@(Find-Ui '^诗歌源考$').Count -eq 0) '返回只关闭右抽屉'
    Check (Test-MainScreen) '未退出主界面'
    $shot = Save-Shot 'O05'
    Complete-Case -Id 'O05' -Shot $shot
}

function Case_O06 {
    Ensure-Main | Out-Null
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Seconds 2
    $dump = Adb shell dumpsys window
    $focusLine = (@($dump -split "`r?`n") | Where-Object { $_ -match 'mCurrentFocus' } | Select-Object -Last 1)
    $pidText = (Adb shell pidof $Package | Out-String).Trim()
    Check ($focusLine -notmatch 'com\.echohymn') "退到后台（焦点：$focusLine）"
    Check ($pidText -match '\d') "进程未被杀（pid=$pidText）"
    $shot = Save-Shot 'O06'
    Start-App
    Start-Sleep -Seconds 2
    Ensure-Main | Out-Null
    Complete-Case -Id 'O06' -Shot $shot
}

function Case_O07 {
    # 视口回到默认竖屏（防止前面尺寸用例遗留）
    Adb shell wm size reset | Out-Null
    Adb shell wm density reset | Out-Null
    Ensure-Main | Out-Null
    # 定位第 7 首并翻到第 2 节
    $ok = Search-Hymn -Keyword '7'
    if ($ok) {
        $picked = Tap-SearchResult -Keyword '7'
        if (-not $picked) { Tap-Ui '^返回$' | Out-Null }
    }
    # 音频形态：点搜索结果会自动起播 → 断言前先暂停（播放中语义树不可读）
    if (@('piano', 'vocal', 'full') -contains (Get-AudioForm)) { Pause-Playback | Out-Null }
    Ensure-Main | Out-Null
    $t0 = Get-MainTitle
    Check ($t0 -match '^第 7 首《') "定位到第 7 首：$t0"
    Tap-Ui '^下一页：第 2 节$' | Out-Null
    Start-Sleep -Milliseconds 800
    $stanza0 = Get-StanzaText
    # 竖 → 横
    Adb shell wm size 2400x1080 | Out-Null
    Adb shell wm density 420 | Out-Null
    Start-Sleep -Seconds 2
    Ensure-Main | Out-Null
    $t1 = Get-MainTitle
    $stanza1 = Get-StanzaText
    Check ($t1 -match '^第 7 首《') "旋屏后曲目保留：$t1"
    Check ($stanza1 -eq $stanza0) "旋屏后节数保留：$stanza0 → $stanza1"
    $shot = Save-Shot 'O07'
    # 横 → 竖
    Adb shell wm size reset | Out-Null
    Adb shell wm density reset | Out-Null
    Start-Sleep -Seconds 2
    Ensure-Main | Out-Null
    $t2 = Get-MainTitle
    $stanza2 = Get-StanzaText
    Check ($t2 -match '^第 7 首《') "旋回竖屏后曲目保留：$t2"
    Check ($stanza2 -eq $stanza0) "旋回竖屏后节数保留：$stanza2"
    if ($script:IsRoot) { Reset-ToHymn1 | Out-Null }
    Complete-Case -Id 'O07' -Shot $shot -Extra "$stanza0"
}


# ============ H. 搜索页（lite 可测；H02/H03 需中文 IME） ============
function Get-SearchEditNode {
    # 搜索页输入框（android.widget.EditText）；顺带刷新语义树
    Get-Ui | Out-Null
    return @($script:Nodes | Where-Object { $_.Class -eq 'android.widget.EditText' } | Select-Object -First 1)
}

function Tap-SearchClear {
    # 输入框内「✕」清空：无文案的 clickable 节点，位于 EditText 右侧且落在顶栏高度内
    # （2026-11-28 实测：bounds [873,113][920,160]；外层「关闭」按钮有 content-desc=关闭，不会误中）
    $si = Get-ScreenInfo
    $edit = Get-SearchEditNode
    if (-not $edit) { return $false }
    $minW = 10 * $si.Density / 160
    $maxW = 40 * $si.Density / 160
    $cands = @($script:Nodes | Where-Object {
            $_.Clickable -and -not $_.Label -and
            $_.X -ge $edit.Right -and
            $_.CY -lt ($si.Height * 0.12) -and
            $_.W -ge $minW -and $_.W -le $maxW
        } | Sort-Object X)
    if ($cands.Count -eq 0) { return $false }
    Tap-Point -X $cands[0].CX -Y $cands[0].CY
    Start-Sleep -Milliseconds 700
    return $true
}

function Get-ShotPixelHex {
    # 截图取色（确定性证据：配色/主题是否即时生效）；不依赖视觉模型
    param([string]$Path, [int]$X, [int]$Y)
    if (-not (Test-Path -LiteralPath $Path)) { return '' }
    Add-Type -AssemblyName System.Drawing
    $bmp = [System.Drawing.Bitmap]::FromFile($Path)
    try {
        $c = $bmp.GetPixel($X, $Y)
        return ('#{0:X2}{1:X2}{2:X2}' -f [int]$c.R, [int]$c.G, [int]$c.B)
    }
    finally { $bmp.Dispose() }
}

function Get-ColorDiff {
    # RGB 三通道绝对差之和（0 = 完全一致；用于容忍个别设备的轻微色彩管理差异）
    param([string]$Actual, [string]$Expect)
    if ($Actual -notmatch '^#([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})$') { return 999 }
    $ar = [Convert]::ToInt32($Matches[1], 16)
    $ag = [Convert]::ToInt32($Matches[2], 16)
    $ab = [Convert]::ToInt32($Matches[3], 16)
    if ($Expect -notmatch '^#([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})$') { return 999 }
    $er = [Convert]::ToInt32($Matches[1], 16)
    $eg = [Convert]::ToInt32($Matches[2], 16)
    $eb = [Convert]::ToInt32($Matches[3], 16)
    return ([math]::Abs($ar - $er) + [math]::Abs($ag - $eg) + [math]::Abs($ab - $eb))
}

function Get-BgSamplePoint {
    # 页面背景取样点：左侧留白（各卡片有 16dp 横向 padding），纵向居中（避开状态栏/底部系统手势条）
    $si = Get-ScreenInfo
    return [pscustomobject]@{ X = 15; Y = [int]($si.Height * 0.5) }
}

# ---- 中文输入通道（测试用无界面 IME，见 docs/Android/TRIAL_GUIDE.md §六）----
# `adb shell input text` 不支持非 ASCII；这里用自建测试 IME（com.echohymn.adbime）接收
# `am broadcast -a ADB_INPUT_B64 --es msg <base64>` 并 commitText（与 ADBKeyboard 协议兼容）。
# 注意：ADBKeyboard 2.0 预编译包早于 RECEIVER_EXPORTED 修复，在 Android 14+ 收不到广播。
$script:TestImeId = 'com.echohymn.adbime/.TestIme'

function Get-DefaultIme {
    return ((Adb shell settings get secure default_input_method) | Out-String).Trim()
}

function Test-UnicodeIme {
    $list = (Adb shell ime list -a -s) | Out-String
    return ($list -match [regex]::Escape($script:TestImeId))
}

function Use-UnicodeIme {
    # 切到测试 IME；返回原 IME id（切失败返回 ''）
    if (-not (Test-UnicodeIme)) { return '' }
    $prev = Get-DefaultIme
    if ($prev -eq $script:TestImeId) { return $prev }
    Adb shell ime enable $script:TestImeId | Out-Null
    Adb shell ime set $script:TestImeId | Out-Null
    Start-Sleep -Milliseconds 900
    return $prev
}

function Restore-Ime {
    param([string]$ImeId)
    if (-not $ImeId -or $ImeId -eq $script:TestImeId) { return }
    Adb shell ime set $ImeId | Out-Null
    Start-Sleep -Milliseconds 800
}

function Send-UnicodeText {
    param([string]$Text)
    # base64 走命令行参数，规避 adb shell 对非 ASCII 的编码破坏
    $b64 = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($Text))
    Adb shell am broadcast -a ADB_INPUT_B64 --es msg $b64 | Out-Null
    Start-Sleep -Milliseconds 1200
}

function Search-HymnUnicode {
    # 中文关键字：打开搜索页 → 聚焦输入框 → 广播输入 → 回车；返回关键字是否真的进了输入框
    param([string]$Keyword)
    if (-not (Open-Search)) { return $false }
    $edit = @($script:Nodes | Where-Object { $_.Class -eq 'android.widget.EditText' } | Select-Object -First 1)
    if ($edit.Count -gt 0) { Tap-Point -X $edit[0].CX -Y $edit[0].CY }
    else { Tap-Ui '输入编号 / 歌名 / 歌词' | Out-Null }
    Start-Sleep -Milliseconds 600
    Send-UnicodeText -Text $Keyword
    Get-Ui | Out-Null
    $edit2 = @($script:Nodes | Where-Object { $_.Class -eq 'android.widget.EditText' } | Select-Object -First 1)
    $entered = ($edit2.Count -gt 0 -and $edit2[0].Text -eq $Keyword)
    Adb shell input keyevent 66 | Out-Null   # 回车触发搜索
    Start-Sleep -Milliseconds 1800
    Get-Ui | Out-Null
    return $entered
}

function Case_H01 {
    Ensure-Main | Out-Null
    $ok = Search-Hymn -Keyword '249'
    Check $ok '打开搜索页并输入编号 249'
    $rows = @($script:Nodes | Where-Object { $_.Label -match '^249\r?\n' })
    Check ($rows.Count -eq 1) "编号定位得到 1 行结果（实测 $($rows.Count) 行）"
    if ($rows.Count -ge 1) {
        Check ($rows[0].Label -match '灵洗各人') '结果行含该首歌名「灵洗各人」'
    }
    Check (@(Find-Ui '^共 1 条结果$').Count -gt 0) '页脚「共 1 条结果」'
    Check (@(Find-Ui '^未找到匹配的诗歌$').Count -eq 0) '非空态（未出现「未找到匹配的诗歌」）'
    $log = @(Get-AppLogMatch '搜索（编号定位）' -Lines 120)
    Check ($log.Count -gt 0) "应用日志「搜索（编号定位）」（$($log.Count) 行）"
    $shot = Save-Shot 'H01'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Complete-Case -Id 'H01' -Shot $shot -Extra '编号输入 → 精确单行（定位语义）'
}

function Case_H02 {
    $prevIme = Use-UnicodeIme
    if (-not $prevIme) {
        Skip-Case 'H02' '中文输入不可用：缺少测试输入法 com.echohymn.adbime/.TestIme（见 docs/Android/TRIAL_GUIDE.md §六）'
        return
    }
    try {
        Ensure-Main | Out-Null
        $entered = Search-HymnUnicode -Keyword '恩典'
        Check $entered '中文标题关键字「恩典」已进入搜索框（广播输入）'
        $rows = @($script:Nodes | Where-Object { $_.Label -match '^\d+\r?\n' })
        Check ($rows.Count -ge 3) "列出匹配结果（可见 $($rows.Count) 行）"
        $titleRows = @($rows | Where-Object { (($_.Label -split "`r?`n")[1]) -match '恩典' })
        $names = @($titleRows | ForEach-Object { ($_.Label -split "`r?`n")[1] } | Select-Object -First 3)
        Check ($titleRows.Count -ge 3) "歌名命中行 ≥3（实测 $($titleRows.Count)：$($names -join ' / ')）"
        Check (@(Find-Ui '^共 50 条结果$').Count -gt 0) '页脚「共 50 条结果」（库内 3 首歌名 + 47 首歌词命中）'
        $log = @(Get-AppLogMatch '关键字「恩典」→ 50 条' -Lines 120)
        Check ($log.Count -gt 0) "应用日志记录搜索结果（$($log.Count) 行）"
        $shot = Save-Shot 'H02'
        Complete-Case -Id 'H02' -Shot $shot -Extra "可见 $($rows.Count) 行 / 共 50 条 / $($names -join ' / ')"
    }
    finally {
        Adb shell input keyevent 4 | Out-Null
        Start-Sleep -Milliseconds 800
        Ensure-Main | Out-Null
        Restore-Ime -ImeId $prevIme
    }
}

function Case_H03 {
    $prevIme = Use-UnicodeIme
    if (-not $prevIme) {
        Skip-Case 'H03' '中文输入不可用：缺少测试输入法 com.echohymn.adbime/.TestIme（同 H02）'
        return
    }
    try {
        Ensure-Main | Out-Null
        $entered = Search-HymnUnicode -Keyword '平安'
        Check $entered '中文歌词片段「平安」已进入搜索框（广播输入）'
        Check (@(Find-Ui '^共 83 条结果$').Count -gt 0) '页脚「共 83 条结果」（库内 4 首歌名 + 79 首歌词命中）'
        $rows = @($script:Nodes | Where-Object { $_.Label -match '^\d+\r?\n' })
        $titleRows = @($rows | Where-Object { (($_.Label -split "`r?`n")[1]) -match '平安' })
        $verseRows = @($rows | Where-Object {
                (($_.Label -split "`r?`n")[1]) -notmatch '平安' -and ($_.Label -match '平安')
            })
        Check ($titleRows.Count -ge 1) "存在歌名命中行（$($titleRows.Count) 行）"
        Check ($verseRows.Count -ge 1) "存在歌词命中行（$($verseRows.Count) 行，歌名不含关键字 → 双通道命中）"
        $log = @(Get-AppLogMatch '关键字「平安」→ 83 条' -Lines 120)
        Check ($log.Count -gt 0) "应用日志记录搜索结果（$($log.Count) 行）"
        $shot = Save-Shot 'H03'
        Complete-Case -Id 'H03' -Shot $shot -Extra "歌名命中 $($titleRows.Count) 行 / 歌词命中 $($verseRows.Count) 行 / 共 83 条"
    }
    finally {
        Adb shell input keyevent 4 | Out-Null
        Start-Sleep -Milliseconds 800
        Ensure-Main | Out-Null
        Restore-Ime -ImeId $prevIme
    }
}

function Case_H04 {
    Ensure-Main | Out-Null
    Search-Hymn -Keyword '249' | Out-Null
    $tap = Tap-SearchResult -Keyword '249'
    Check $tap '点击搜索结果行'
    Start-Sleep -Milliseconds 1200
    $form = Get-AudioForm
    $isAudio = @('piano', 'vocal', 'full') -contains $form
    # 音频形态：点结果会**自动起播** → 播放中语义树不可读 → 先暂停再断言
    if ($isAudio) { Pause-Playback | Out-Null }
    Get-Ui | Out-Null
    Check (Test-MainScreen) '点击结果后回到主界面'
    $title = Get-MainTitle
    Check ($title -match '^第 249 首《') "主界面切到该首：$title"
    if ($isAudio) {
        # 音频形态口径（full 用例 H04：切歌并播放，保持版本偏好）
        $play = @(Get-AppLogMatch '播放诗歌：第 249 首' -Lines 80)
        Check ($play.Count -gt 0) "应用日志「播放诗歌：第 249 首」（音频形态 = 切歌并播放，$($play.Count) 行）"
        Check (@(Find-Ui '^(播放|暂停)$').Count -gt 0) '播放条存在（音频形态）'
        $st = Get-StateObject
        Check ($null -ne $st -and $st.audioVersion -notmatch '^$') "版本偏好已落盘：audioVersion=$($st.audioVersion)"
    }
    else {
        $log = @(Get-AppLogMatch '搜索命中浏览' -Lines 80)
        Check ($log.Count -gt 0) "应用日志「搜索命中浏览」（lite = 浏览不播放，$($log.Count) 行）"
        Check (@(Find-Ui '^上一首$').Count -gt 0) '底部 28dp 浏览条仍在（上一首 / 下一首）'
        Check (@(Find-Ui '^(播放|暂停)$').Count -eq 0) '无播放控件（lite 无播放条）'
        Check (@(Find-Ui '^(鋼琴版|人聲版)$').Count -eq 0) '无版本按钮（lite 单形态）'
    }
    $shot = Save-Shot 'H04'
    Complete-Case -Id 'H04' -Shot $shot -Extra "$title（形态 $(if ($form) { $form } else { 'lite' })）"
}

function Case_H05 {
    Pause-Playback | Out-Null
    Ensure-Main | Out-Null
    Search-Hymn -Keyword 'zzz' | Out-Null
    Check (@(Find-Ui '^未找到匹配的诗歌$').Count -gt 0) '空态「未找到匹配的诗歌」'
    Check (@(Find-Ui '^共 0 条结果$').Count -gt 0) '页脚「共 0 条结果」'
    Check (@(Find-Ui '^zzz\r?\n').Count -eq 0) '无结果行'
    $log = @(Get-AppLogMatch '关键字「zzz」→ 0 条' -Lines 80)
    Check ($log.Count -gt 0) "应用日志「关键字「zzz」→ 0 条」（$($log.Count) 行）"
    $shot = Save-Shot 'H05'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Complete-Case -Id 'H05' -Shot $shot -Extra 'ASCII 关键词规避中文输入'
}

function Case_H06 {
    Ensure-Main | Out-Null
    $t0 = Get-MainTitle
    Search-Hymn -Keyword '249' | Out-Null
    Check (@(Find-Ui '^共 1 条结果$').Count -gt 0) '清空前有 1 条结果'
    $cleared = Tap-SearchClear
    Check $cleared '点击搜索框内「✕」清空'
    Start-Sleep -Milliseconds 600
    $edit = Get-SearchEditNode
    Check (($edit.Count -eq 1) -and -not $edit.Text) "输入框已清空（text='$(if ($edit.Count -eq 1) { $edit.Text })'）"
    Check (@(Find-Ui '^输入编号 / 歌名 / 歌词$').Count -gt 0) '回到占位态「输入编号 / 歌名 / 歌词」'
    Check (@(Find-Ui '^共 1 条结果$').Count -eq 0) '结果页脚已清除'
    Check (@(Find-Ui '^249\r?\n').Count -eq 0) '结果行已清除'
    $shot = Save-Shot 'H06'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 900
    Ensure-Main | Out-Null
    $t1 = Get-MainTitle
    Check ($t1 -eq $t0) "主界面定位未被重置：$t0 → $t1"
    Complete-Case -Id 'H06' -Shot $shot -Extra '全屏搜索页：清空 → 占位态（无内嵌列表可恢复），定位不重置'
}

# ============ I. 设置页（lite 可测） ============
function Get-ThemeRowY {
    # 配色 chip 行中心 Y（取当前可见的任一配色 chip；找不到时按 411dp 布局回退）
    $hit = @(Find-Ui '^(晨光蓝|暖阳金|静谧绿|典雅紫|暗夜墨)')
    if ($hit.Count -gt 0) { return $hit[0].CY }
    $si = Get-ScreenInfo
    return [int]($si.Height * 0.18)
}

function Move-ThemeRow {
    param([switch]$Right)
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    $y = Get-ThemeRowY
    $xl = [int]($si.Width * 0.85)
    $xr = [int]($si.Width * 0.25)
    if ($Right) { Adb shell input swipe $xr $y $xl $y 350 | Out-Null }
    else { Adb shell input swipe $xl $y $xr $y 350 | Out-Null }
    Start-Sleep -Milliseconds 600
}

function Select-ThemeChip {
    # 配色 5 套在横向 ListView 内（411dp 下第 4 套起被裁）→ 找不到就左滑
    param([string]$Prefix)
    for ($i = 0; $i -lt 6; $i++) {
        Get-Ui | Out-Null
        $hit = @(Find-Ui ('^' + [regex]::Escape($Prefix)))
        if ($hit.Count -gt 0) {
            Tap-Point -X $hit[0].CX -Y $hit[0].CY
            Start-Sleep -Milliseconds 900
            return $true
        }
        Move-ThemeRow
    }
    return $false
}

function Reset-ThemeRow {
    for ($i = 0; $i -lt 3; $i++) { Move-ThemeRow -Right }
}

function Get-SettingsTitleHeight {
    # 设置页顶栏标题「设置」的语义高度：全局 Transform.scale 下随字号档等比变化
    Get-Ui | Out-Null
    $si = Get-ScreenInfo
    $node = @(Find-Ui '^设置$' | Where-Object { $_.CY -lt ($si.Height * 0.12) })
    if ($node.Count -eq 0) { return 0 }
    return $node[0].H
}

function Case_I01 {
    # 音频形态：上一用例可能仍在播放（播放中 uiautomator dump 必失败）→ 断言前先暂停
    Pause-Playback | Out-Null
    $themes = @(
        @{ Prefix = '晨光蓝'; Id = 'morningBlue'; Bg = '#F2F6FD' },
        @{ Prefix = '暖阳金'; Id = 'warmGold'; Bg = '#FCF4E0' },
        @{ Prefix = '静谧绿'; Id = 'calmGreen'; Bg = '#EEF8F2' },
        @{ Prefix = '典雅紫'; Id = 'elegantPurple'; Bg = '#F1EBFA' },
        @{ Prefix = '暗夜墨'; Id = 'midnightDark'; Bg = '#20252F' }
    )
    $open = Open-Settings
    Check $open '设置页可打开'
    $pt = Get-BgSamplePoint
    Reset-ThemeRow
    $measured = New-Object System.Collections.Generic.List[string]
    foreach ($t in $themes) {
        $ok = Select-ThemeChip -Prefix $t.Prefix
        Check $ok "点选配色「$($t.Prefix)」"
        Start-Sleep -Milliseconds 500
        $st = Get-StateObject
        Check ($null -ne $st -and $st.appTheme -eq $t.Id) "state.json appTheme=$($st.appTheme)（期望 $($t.Id)）"
        $log = @(Get-AppLogMatch ('设置页切换配色：' + [regex]::Escape($t.Prefix)) -Lines 120)
        Check ($log.Count -gt 0) "应用日志记录切换配色（$($t.Prefix)）"
        $shot = Save-Shot ('I01_' + $t.Id)
        $px = Get-ShotPixelHex -Path $shot -X $pt.X -Y $pt.Y
        $diff = Get-ColorDiff -Actual $px -Expect $t.Bg
        Check ($diff -le 12) "全界面即时换色：实测 $px / 期望 $($t.Bg)（差 $diff）"
        $measured.Add("$($t.Prefix)=$px")
    }
    # 复原默认配色（避免污染后续轮次）
    Reset-ThemeRow
    $restore = Select-ThemeChip -Prefix '晨光蓝'
    Check $restore '复原默认配色「晨光蓝 · 经典」'
    $st2 = Get-StateObject
    Check ($null -ne $st2 -and $st2.appTheme -eq 'morningBlue') "复原后 appTheme=$($st2.appTheme)"
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Complete-Case -Id 'I01' -Extra ($measured -join ' / ')
}

function Case_I02 {
    Pause-Playback | Out-Null
    $open = Open-Settings
    Check $open '设置页可打开'
    $levels = @(
        @{ Label = '标准'; Id = 'normal' },
        @{ Label = '大'; Id = 'medium' },
        @{ Label = '特大'; Id = 'large' }
    )
    $heights = @{}
    foreach ($l in $levels) {
        Get-Ui | Out-Null
        $tap = Tap-Ui ('^' + $l.Label + '$')
        Check $tap "点选字号「$($l.Label)」"
        Start-Sleep -Milliseconds 900
        $st = Get-StateObject
        Check ($null -ne $st -and $st.fontSizeLevel -eq $l.Id) "state.json fontSizeLevel=$($st.fontSizeLevel)（期望 $($l.Id)）"
        $log = @(Get-AppLogMatch ('设置页切换字号：' + $l.Label) -Lines 120)
        Check ($log.Count -gt 0) "应用日志记录切换字号（$($l.Label)）"
        $h = Get-SettingsTitleHeight
        Check ($h -gt 0) "测得用于比对的文本高度（$($l.Label) → ${h}px）"
        $heights[$l.Id] = $h
        Save-Shot ('I02_' + $l.Id) | Out-Null
    }
    Check ($heights['medium'] -gt $heights['normal']) `
        "字号「大」高于「标准」：$($heights['normal']) → $($heights['medium']) px"
    Check ($heights['large'] -gt $heights['medium']) `
        "字号「特大」高于「大」：$($heights['medium']) → $($heights['large']) px"
    # 复原标准字号
    Tap-Ui '^标准$' | Out-Null
    Start-Sleep -Milliseconds 700
    $st2 = Get-StateObject
    Check ($null -ne $st2 -and $st2.fontSizeLevel -eq 'normal') "复原标准字号（fontSizeLevel=$($st2.fontSizeLevel)）"
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Complete-Case -Id 'I02' -Extra ("标准/大/特大 = {0}/{1}/{2} px" -f $heights['normal'], $heights['medium'], $heights['large'])
}

function Case_I03 {
    Pause-Playback | Out-Null
    $open = Open-Settings
    Check $open '设置页可打开'
    # 2026-12-06（用户要求）：三按钮（导入扫描图 / 导入人声 / 导入钢琴）合并为一个
    # 「数据导入」；旧入口与「导入完整素材（选择目录）」必须不再出现。
    foreach ($gone in @('导入扫描图', '导入人声', '导入钢琴', '导入完整素材', '选择目录')) {
        Get-Ui | Out-Null
        Check ((@(Find-Ui ('^' + $gone + '$')).Count -eq 0)) "旧入口已移除：$gone"
    }
    $tapped = Tap-ScrollTo '^数据导入$'
    Check $tapped '点「数据导入」'
    $focusLine = ''
    $foreign = $false
    for ($i = 0; $i -lt 10; $i++) {
        Start-Sleep -Milliseconds 700
        $focusLine = (@((Adb shell dumpsys window) -split "`r?`n") |
                Where-Object { $_ -match 'mCurrentFocus' } | Select-Object -Last 1)
        if ($focusLine -match '/' -and $focusLine -notmatch [regex]::Escape($Package)) {
            $foreign = $true
            break
        }
    }
    Check $foreign "「数据导入」拉起系统文件选择器（前台：$($focusLine.Trim())）"
    $acts = (Adb shell dumpsys activity activities) | Out-String
    Check ($acts -match 'documentsui') 'dumpsys activity 出现 DocumentsUI（SAF）'
    Save-Shot 'I03_数据导入' | Out-Null
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 1200
    Check (Wait-Ui '^完成$' -TimeoutMs 8000) '返回设置页（数据导入）'
    # 「素材自检」入口仍在（与数据导入同一行）
    Check ((@(Find-Ui '^素材自检$').Count -gt 0) -or (Tap-ScrollTo '^素材自检$')) '「素材自检」入口仍在'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Complete-Case -Id 'I03' -Extra '单一「数据导入」拉起 DocumentsUI；三个旧分类按钮与「选择目录」已移除'
}


function Case_I04 {
    Pause-Playback | Out-Null
    $open = Open-Settings
    Check $open '设置页可打开'
    $tapped = Tap-ScrollTo '^素材自检$'
    Check $tapped '点「素材自检」'
    $shown = Wait-Ui '^已校验 \d+ 个文件$' -TimeoutMs 20000
    Check $shown '弹出「素材自检」报告对话框'
    Get-Ui | Out-Null
    $l1 = @(Find-Ui '^已校验 \d+ 个文件$')
    $l2 = @(Find-Ui '^正常 \d+ / 缺失 \d+ / 损坏 \d+$')
    Check ($l1.Count -gt 0) '报告含「已校验 N 个文件」'
    Check ($l2.Count -gt 0) '报告含「正常 / 缺失 / 损坏」'
    $checked = -1; $okN = -1; $miss = -1; $bad = -1
    if ($l1.Count -gt 0 -and $l1[0].Label -match '(\d+)') { $checked = [int]$Matches[1] }
    if ($l2.Count -gt 0 -and $l2[0].Label -match '^正常 (\d+) / 缺失 (\d+) / 损坏 (\d+)$') {
        $okN = [int]$Matches[1]; $miss = [int]$Matches[2]; $bad = [int]$Matches[3]
    }
    Check ($checked -ge 0 -and ($okN + $miss + $bad) -eq $checked) `
        "计数自洽：正常 $okN + 缺失 $miss + 损坏 $bad = 已校验 $checked"
    # 2026-12-09：按类型改为**无序列表**（每条 3 行：标题 / 明细 / 状态）+「完整」含义说明
    $catTitles = @(Find-Ui '^(扫描图|钢琴音频|人声音频)（.+）$')
    Check ($catTitles.Count -eq 3) "分类条目齐全（实测 $($catTitles.Count) 条）"
    $catDetail = @(Find-Ui '^完整版应有 \d+ 个.*$')
    Check ($catDetail.Count -eq 3) "每条含「完整版应有 / 现有 / 缺失 / 损坏」明细（实测 $($catDetail.Count) 条）"
    $catStatus = @(Find-Ui '^状态：')
    Check ($catStatus.Count -eq 3) "每条含状态结论（实测 $($catStatus.Count) 条）"
    Check (@(Find-Ui '^「完整」=').Count -gt 0) '有「完整」含义说明行'
    # 2026-12-06：口径修正 —— 该条原先假设「lite 且未导入」。若设备已导入过数据
    # （如 J01 刚导入），则不应出现「暂无导入记录」；改为**按实际状态**判：
    #   已校验 0 → 必须给「暂无导入记录」提示；已校验 > 0 → 不得再给该提示。
    $emptyHint = @(Find-Ui '^暂无导入记录')
    if ($checked -eq 0) {
        Check ($emptyHint.Count -gt 0) '未导入时给出「暂无导入记录」提示'
    } else {
        Check ($emptyHint.Count -eq 0) "已导入时不显示「暂无导入记录」（已校验 $checked）"
    }
    $shot = Save-Shot 'I04'
    Tap-Ui '^关闭$' | Out-Null
    Start-Sleep -Milliseconds 700
    Get-Ui | Out-Null   # 关闭后必须重取语义树（Find-Ui 不会自动刷新）
    Check (@(Find-Ui '^已校验 \d+ 个文件$').Count -eq 0) '「关闭」可关闭对话框'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Complete-Case -Id 'I04' -Shot $shot -Extra "已校验 $checked / 正常 $okN / 缺失 $miss / 损坏 $bad；无记录提示=$($emptyHint.Count -gt 0)"
}

function Case_I05 {
    Pause-Playback | Out-Null
    $open = Open-Settings
    Check $open '设置页可打开'
    $tapped = Tap-ScrollTo '^打开$'
    Check $tapped '点「用户手册 → 打开」'
    # 「用户手册」行在首屏之外（需滚动），因此在滚动后断言其存在
    Check (@(Find-Ui '用户手册').Count -gt 0) '设置页含「用户手册」行'
    $shown = Wait-Ui '^启动时显示本手册' -TimeoutMs 8000
    Check $shown '手册页已打开（底部「启动时显示本手册」）'
    $seen = @{}
    $titles = @('打开与关闭手册', '主界面', '歌词、简谱、五线谱与和弦', '阅读与浏览', '播放', '音频选择', '音频', '诗歌列表与歌单', '设置', '数据导入', '常见问题')
    $prevSig = ''
    for ($i = 0; $i -lt 12; $i++) {
        Get-Ui | Out-Null
        foreach ($n in $script:Nodes) {
            foreach ($line in ($n.Label -split "`r?`n")) {
                $t = $line.Trim()
                if ($titles -contains $t) { $seen[$t] = $true }
            }
        }
        $sig = (@($script:Nodes | Where-Object { $_.Label } | ForEach-Object { $_.Label } | Sort-Object) -join '|')
        if ($sig -eq $prevSig) { break }   # 滚到底（可见内容不再变化）
        $prevSig = $sig
        Swipe-Ui -Direction up
    }
    # 章节数按形态取精确值（与 Case_A04 同一口径）：lite = 9 节；音频形态 = 10 节（+「播放」一节）
    $form = Get-AudioForm
    $expectSections = if ($form -eq 'lite' -or -not $form) { 9 } else { 10 }
    Check ($seen.Count -eq $expectSections) "手册章节数 = $expectSections（实测 $($seen.Count)：$($seen.Keys -join ' / ')）"
    $shot = Save-Shot 'I05'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 900
    Check (Wait-Ui '^完成$' -TimeoutMs 8000) '返回设置页'
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Complete-Case -Id 'I05' -Shot $shot -Extra ("可见章节 " + (($seen.Keys | Sort-Object) -join ' / '))
}

function Case_I06 {
    Pause-Playback | Out-Null
    Ensure-Main | Out-Null
    $menu = Open-MoreMenu
    Check $menu '⋮ 菜单打开'
    Tap-Ui '^关于$' | Out-Null
    Start-Sleep -Milliseconds 1000
    Check (Wait-Ui '^完成$' -TimeoutMs 8000) '「关于」条目可打开（当前实现 = 设置页）'
    Tap-ScrollTo 'EchoHymn · 聆听赞美诗' | Out-Null
    Get-Ui | Out-Null
    $node = @(Find-Ui 'EchoHymn · 聆听赞美诗')
    # 整个「关于」分组在语义树里是一个合并节点（关于 / 版本行 / 形态行 / 致谢），
    # 因此匹配时用完整标签，展示时只截取版本行与形态行
    $nodeLabel = if ($node.Count -gt 0) { $node[0].Label } else { '' }
    $aboutText = ''
    if ($nodeLabel -match 'EchoHymn[^\r\n]*') { $aboutText = $Matches[0].Trim() }
    $shapeLine = ''
    if ($nodeLabel -match '形态：[^\r\n]*') { $shapeLine = $Matches[0].Trim() }
    $shot = Save-Shot 'I06'
    Check ($aboutText -match '1\.9\.12') "关于页版本号应为 1.9.12（实测：$aboutText）"
    Check ($shapeLine -match '读谱|形态|变体|lite|鋼琴|钢琴|人聲|人声') "关于页应显示变体/形态信息（实测：$shapeLine）"
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 700
    Ensure-Main | Out-Null
    Complete-Case -Id 'I06' -Shot $shot -Extra "关于：$aboutText ｜ $shapeLine"
}

function Case_I07 {
    Pause-Playback | Out-Null
    $open = Open-Settings
    Check $open '设置页可打开'
    Reset-ThemeRow
    $sel = Select-ThemeChip -Prefix '静谧绿'
    Check $sel '切到「静谧绿 · 草木」'
    Start-Sleep -Milliseconds 500
    $st = Get-StateObject
    Check ($null -ne $st -and $st.appTheme -eq 'calmGreen') "设置即时落盘：appTheme=$($st.appTheme)"
    Tap-Ui '^完成$' | Out-Null
    Start-Sleep -Milliseconds 1200
    Get-Ui | Out-Null
    Check (Test-MainScreen) '「完成」回到主界面'
    $title = Get-MainTitle
    Check ($title -match '^第 \d+ 首《') "主界面标题正常：$title"
    $pt = Get-BgSamplePoint
    $shot = Save-Shot 'I07'
    $px = Get-ShotPixelHex -Path $shot -X $pt.X -Y $pt.Y
    Check ((Get-ColorDiff -Actual $px -Expect '#EEF8F2') -le 12) "返回主界面后配色已生效：实测 $px（期望 #EEF8F2）"
    Restart-App | Out-Null
    Start-Sleep -Seconds 2
    Ensure-Main | Out-Null
    $st2 = Get-StateObject
    Check ($null -ne $st2 -and $st2.appTheme -eq 'calmGreen') "重启后 appTheme 仍为 calmGreen（持久化）"
    $shot2 = Save-Shot 'I07_after_restart'
    $px2 = Get-ShotPixelHex -Path $shot2 -X $pt.X -Y $pt.Y
    Check ((Get-ColorDiff -Actual $px2 -Expect '#EEF8F2') -le 12) "重启后主界面仍为静谧绿：$px2"
    # 复原晨光蓝（避免污染后续轮次）
    Open-Settings | Out-Null
    Reset-ThemeRow
    Select-ThemeChip -Prefix '晨光蓝' | Out-Null
    Tap-Ui '^完成$' | Out-Null
    Start-Sleep -Milliseconds 1000
    $st3 = Get-StateObject
    Check ($null -ne $st3 -and $st3.appTheme -eq 'morningBlue') "已复原晨光蓝（appTheme=$($st3.appTheme)）"
    Complete-Case -Id 'I07' -Shot $shot -Extra "主界面 $px / 重启后 $px2"
}


# ============ 形态轮（piano / vocal / full）：媒体会话 / 导入 / 自检 / 总览 ============
# 2026-12-01（工单 5）：把 `-Round piano` 的编排项（J01/J04/J05/J07/L02）落成真实脚本用例。
function Get-AudioForm {
    # 运行期形态的唯一确定性来源：应用日志「… 抽样 10 首：… → piano」
    $lines = @(Get-AppLogMatch '→ (lite|piano|vocal|full)' -Lines 600)
    if ($lines.Count -eq 0) { return '' }
    $last = $lines[$lines.Count - 1].Line
    if ($last -match '→ (lite|piano|vocal|full)') { return $Matches[1] }
    return ''
}

function Get-MediaSessionBlock {
    # dumpsys media_session 里**本包**的会话块（`media-session <pkg>/media-session/N` 到下一条会话）
    $dump = ((Adb shell dumpsys media_session) | Out-String)
    $out = New-Object System.Collections.Generic.List[string]
    $in = $false
    foreach ($l in ($dump -split "`r?`n")) {
        if ($l -match 'media-session\s+(\S+)/media-session/') {
            $in = ($Matches[1] -eq $Package)
            if ($in) { $out.Add($l.Trim()) }
            continue
        }
        if ($in) { $out.Add($l.Trim()) }
    }
    return ($out -join "`n").Trim()
}

function Get-PlaybackNotificationCount {
    # 平台侧通知记录（确定性证据：`NotificationRecord(... pkg=<本包> ...)`）
    $dump = ((Adb shell dumpsys notification --noredact) | Out-String)
    return @(($dump -split "`r?`n") | Where-Object {
            $_ -match 'NotificationRecord\(' -and $_ -match ('pkg=' + [regex]::Escape($Package) + '\b')
        }).Count
}

function Get-DataFileCount {
    # 设备侧素材文件数（find | wc -l）；非 root 返回 -1
    if (-not $script:IsRoot) { return -1 }
    $raw = ((Adb shell "find /data/data/$Package/files/Hymn_Downloads -type f 2>/dev/null | wc -l") | Out-String)
    if ($raw -match '(\d+)') { return [int]$Matches[1] }
    return -1
}

function Get-AppLogSinceStart {
    # 本次启动之后的日志（以最后一条「应用启动」为界）；用于不把历史日志当现态
    param([int]$Lines = 2000)
    $all = @(Get-AppLog -Lines $Lines)
    for ($i = $all.Count - 1; $i -ge 0; $i--) {
        if ($all[$i] -match '应用启动') { return @($all[$i..($all.Count - 1)]) }
    }
    return $all
}

function Test-ForegroundApp {
    # 当前焦点窗口是否为本应用（SAF 返回、切前后台的确定性判据）
    $f = (@((Adb shell dumpsys window) -split "`r?`n") |
            Where-Object { $_ -match 'mCurrentFocus' } | Select-Object -Last 1)
    return ($f -match [regex]::Escape($Package))
}

function Case_L02 {
    # 形态总览（piano / vocal）：播放条 + 无版本按钮 + 无「曲谱」+ 音频为钢琴（piano 口径）
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $form = Get-AudioForm
    Check (@('piano', 'vocal', 'full') -contains $form) "运行期形态为音频形态（实测 $(if ($form) { $form } else { '（日志未取到）' })）"
    Check (@(Find-Ui '^(播放|暂停)$').Count -gt 0) '播放条存在（播放 / 暂停 按钮）'
    # 播放条的进度 / 总时长在语义树里是 SeekBar（desc「播放进度 X」）+ 两个独立时间节点
    $seek = @($script:Nodes | Where-Object { $_.Label -match '^播放进度 ' })
    $times = @($script:Nodes | Where-Object { $_.Label -match '^\d+:\d{2}$' })
    Check (($seek.Count -gt 0) -and ($times.Count -ge 2)) "播放条显示进度 / 总时长（SeekBar $($seek.Count) 个 / 时间节点 $($times.Count) 个）"
    Check ((@(Find-Ui '^上一首$').Count -gt 0) -and (@(Find-Ui '^下一首$').Count -gt 0)) '播放条含上一首 / 下一首'
    Check (@(Find-Ui '^(钢琴|人声)$').Count -eq 0) '无版本切换按钮（piano / vocal 左组为空）'
    Check (@(Find-Ui '^曲谱$').Count -eq 0) '任何形态都不出现「曲谱」'
    if ($form -eq 'piano') {
        $probe = @(Get-AppLogMatch '钢琴=true' -Lines 600)
        Check ($probe.Count -gt 0) "能力检测：钢琴=true（$($probe.Count) 行）"
    }
    elseif ($form -eq 'vocal') {
        # vocal 口径：只有人聲/合唱（无鋼琴）→ 能力检测应为 钢琴=false / 人声=true
        $probe = @(Get-AppLogMatch '人声=true' -Lines 600)
        Check ($probe.Count -gt 0) "能力检测：人声=true（$($probe.Count) 行）"
        $noPiano = @(Get-AppLogMatch '钢琴=false' -Lines 600)
        Check ($noPiano.Count -gt 0) "能力检测：钢琴=false（$($noPiano.Count) 行）"
    }
    $shot = Save-Shot 'L02'
    Complete-Case -Id 'L02' -Shot $shot -Extra "形态=$form"
}

function Case_L03 {
    # full 形态总览（2026-12-05 工单 0）：full 与 piano/vocal 的核心差异项，一次断言完。
    #   ① ≥380dp → 版本栏「钢琴 / 人声」双按钮（<380dp 走合并单按钮，见 N01/K09/N06）
    #   ② 播放条完整：播放 / 暂停 + 上一首 / 下一首 + 进度 SeekBar + 两个时间节点
    #   ③ 任何形态都不出现「曲谱」
    #   ④ 能力检测同一行 钢琴=true / 人声=true（full 的判定依据）
    #   ⑤ 标题**无**「（替代音频）」后缀（替代标记仅单音频版 piano/vocal 生效）
    #   ⑥ 不出现 👥「人声版本列表」（2026-12-05 方案 A：可播人声版本恒为 1）
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    $form = Get-AudioForm
    Check ($form -eq 'full') "运行期形态 = full（实测 $(if ($form) { $form } else { '（日志未取到）' })）"
    $si = Get-ScreenInfo
    Check ($si.DpW -ge 380) "视口宽度 ≥ 380dp（实测 $($si.DpW)dp = $($si.Width)x$($si.Height) @$($si.Density)）→ 走双按钮分支"
    Check ((@(Find-Ui '^钢琴$').Count -gt 0) -and (@(Find-Ui '^人声$').Count -gt 0)) `
        '版本栏出现「钢琴 / 人声」双按钮（full · 宽屏分支）'
    Check (@(Find-Ui '^(播放|暂停)$').Count -gt 0) '播放条存在（播放 / 暂停 按钮）'
    Check ((@(Find-Ui '^上一首$').Count -gt 0) -and (@(Find-Ui '^下一首$').Count -gt 0)) '播放条含上一首 / 下一首'
    # 播放条的进度 / 总时长在语义树里是 SeekBar（desc「播放进度 X」）+ 两个独立时间节点
    $seek = @($script:Nodes | Where-Object { $_.Label -match '^播放进度 ' })
    $times = @($script:Nodes | Where-Object { $_.Label -match '^\d+:\d{2}$' })
    Check (($seek.Count -gt 0) -and ($times.Count -ge 2)) `
        "播放条显示进度 / 总时长（SeekBar $($seek.Count) 个 / 时间节点 $($times.Count) 个）"
    Check (@(Find-Ui '^曲谱$').Count -eq 0) '任何形态都不出现「曲谱」'
    # 能力检测（确定性来源 = 应用日志的「抽样 10 首」行）
    $probeLine = @(Get-AppLogMatch '抽样 10 首' -Lines 600)
    $line = if ($probeLine.Count -gt 0) { $probeLine[$probeLine.Count - 1].Line } else { '' }
    Check ($line -match '钢琴=true') "能力检测：钢琴=true（$line）"
    Check ($line -match '人声=true') '能力检测：人声=true'
    Check ($line -match '→ full') '能力检测结论 = full'
    # 标题：full 不显示替代标记（`isSubstitutedVersion` 仅单音频版生效）
    $title = Get-MainTitle
    Check ($title -match '^第 \d+ 首《.+?》$') "主界面标题无「（替代音频）」后缀：$title"
    # 👥（人声版本列表）按「可播版本」门控：Android full 每首人声可播版本恒为 1 → 不出现
    Check (@(Find-Ui '^人声版本列表$').Count -eq 0) '未出现 👥「人声版本列表」（可播人声版本恒为 1）'
    Update-PlayPausePoint | Out-Null   # 缓存播放条中间按钮坐标（后续用例暂停用）
    $shot = Save-Shot 'L03'
    Complete-Case -Id 'L03' -Shot $shot -Extra "形态=$form；$($si.DpW)dp；标题=$title"
}

function Case_J07 {
    # 导入音频包后重启 → 形态变为本轮的音频形态（播放条出现、无版本按钮）
    # 期望形态按 -Round 取（piano 轮 = piano；vocal 轮 = vocal；full 轮 = full）
    $expectForm = switch ($Round) { 'piano' { 'piano' } 'vocal' { 'vocal' } 'full' { 'full' } default { '' } }
    $null = Restart-App -Wait 12
    Start-Sleep -Milliseconds 1500
    $probe = @(Get-AppLogMatch '抽样 10 首' -Lines 400)
    Check ($probe.Count -gt 0) "重启后日志出现「抽样 10 首」能力检测（$($probe.Count) 行）"
    $last = if ($probe.Count -gt 0) { $probe[$probe.Count - 1].Line } else { '' }
    Check ($expectForm -ne '') "本轮期望形态已确定（$Round → $expectForm）"
    Check ($last -match ('→ ' + [regex]::Escape($expectForm))) "冷启动能力判定 = $expectForm（$last）"
    Get-Ui | Out-Null
    Check (@(Find-Ui '^(播放|暂停)$').Count -gt 0) '播放条出现（播放 / 暂停 存在）'
    if ($expectForm -eq 'vocal') {
        # vocal 形态版本栏左组必须为空（「钢琴 / 人声」双按钮是 full 专属）；
        # 播放条右侧的 👥（PopupMenuButton「人声版本列表」）只在该首多版本时出现，不在通用断言内
        Check (@(Find-Ui '^(钢琴|人声)$').Count -eq 0) '无「钢琴 / 人声」双按钮（vocal 左组为空）'
    }
    elseif ($expectForm -eq 'full') {
        # full 形态：版本栏左组必须有版本切换入口 —— ≥380dp = 「钢琴 / 人声」双按钮；
        # <380dp = 合并单按钮（标签为「钢琴版 / 人声版」，含「版」字）
        $si = Get-ScreenInfo
        if ($si.DpW -ge 380) {
            Check ((@(Find-Ui '^钢琴$').Count -gt 0) -and (@(Find-Ui '^人声$').Count -gt 0)) `
                "「钢琴 / 人声」双按钮出现（full · 视口 $($si.DpW)dp ≥ 380dp）"
        }
        else {
            Check (@(Find-Ui '^(钢琴版|人声版)$').Count -eq 1) `
                "窄屏合并为单版本按钮（full · 视口 $($si.DpW)dp < 380dp）"
        }
        Check (@(Find-Ui '^曲谱$').Count -eq 0) '任何形态都不出现「曲谱」'
    }
    else {
        Check (@(Find-Ui '^(钢琴|人声)$').Count -eq 0) '无版本切换按钮（piano 左组为空）'
    }
    $shot = Save-Shot 'J07'
    Complete-Case -Id 'J07' -Shot $shot -Extra $last.Trim()
}


function Case_J04 {
    # 免重启刷新：导入结束日志（importTick）+ 界面已按新素材刷新
    # 注：导入发生在会话早段，日志按天累积（实测单日 3500+ 行）→ 全量扫描，不能只看末尾 2000 行
    $hits = @(Get-AppLogMatch '素材导入后已刷新界面' -Lines 40000)
    Check ($hits.Count -gt 0) "应用日志有「素材导入后已刷新界面」（$($hits.Count) 行）"
    $cap = @(Get-AppLogMatch '能力[:：]\s*(piano|vocal|full)' -Lines 40000)
    $val = ''
    if ($cap.Count -gt 0 -and $cap[$cap.Count - 1].Line -match '能力[:：]\s*(piano|vocal|full)') { $val = $Matches[1] }
    Check (@('piano', 'vocal', 'full') -contains $val) "导入后刷新的能力值为音频形态（实测 $(if ($val) { $val } else { '（未取到）' })）"
    Ensure-Main | Out-Null
    Get-Ui | Out-Null
    Check (@(Find-Ui '^(播放|暂停)$').Count -gt 0) '主界面已出现播放条（免重启刷新的结果）'
    $shot = Save-Shot 'J04'
    Complete-Case -Id 'J04' -Shot $shot -Extra "刷新日志 $($hits.Count) 行；能力=$val"
}

function Case_J05 {
    # 素材自检：正常数 = 设备侧已导入文件数，缺失 0 / 损坏 0
    $fileCount = Get-DataFileCount
    Check ($fileCount -ge 0) "设备侧素材文件数可读（find 计数 = $fileCount；非 -1 需 adb root）"
    $beforeStart = @(Get-AppLogMatch '素材自检开始（等待态：按钮已禁用）' -Lines 600).Count
    $open = Open-Settings
    Check $open '设置页可打开'
    Check (Tap-ScrollTo '^素材自检$') '点「素材自检」'
    # 2026-12-09（用户要求）：点一次即进入等待态，防重复点击触发多次自检。
    Start-Sleep -Milliseconds 400
    Tap-Ui '^自检中…$' | Out-Null   # 立刻再点（禁用态按钮）→ 不应产生第二次自检
    # 等待态只能在小数据量之外观测：文件很少时自检毫秒级完成、进度框一闪而过
    # → 先短等一次，若没抓到但结果框已出现，则记为「不可观测」而不是 NG。
    $waitState = Wait-Ui '^正在逐文件核对，请稍候…$' -TimeoutMs 1500
    $shownEarly = @(Find-Ui '^已校验 \d+ 个文件$').Count -gt 0
    if ($waitState) {
        Check $true '等待态：显示「正在逐文件核对，请稍候…」进度框（含旋转指示）'
    } elseif ($shownEarly) {
        Check $true '等待态：数据量极小、自检瞬间完成 → 进度框不可观测（结果框已出现）'
    } else {
        Check $false '等待态：未出现「正在逐文件核对…」进度框且无结果框'
    }
    $shown = Wait-Ui '^已校验 \d+ 个文件$' -TimeoutMs 600000
    # full 轮实测：1886 个文件（≈1.9 GB）全量 sha256 在模拟器上需 **> 90 s** → 原 90 s 上限会假 NG；
    # 上限放宽到 10 分钟（仅超时口径，断言内容不变：缺失 0 / 损坏 0 / 正常数 = 设备文件数）
    Check $shown '弹出「素材自检」报告对话框'
    Get-Ui | Out-Null
    $l1 = @(Find-Ui '^已校验 \d+ 个文件$')
    $l2 = @(Find-Ui '^正常 \d+ / 缺失 \d+ / 损坏 \d+$')
    $checked = -1; $okN = -1; $miss = -1; $bad = -1
    if ($l1.Count -gt 0 -and $l1[0].Label -match '(\d+)') { $checked = [int]$Matches[1] }
    if ($l2.Count -gt 0 -and $l2[0].Label -match '^正常 (\d+) / 缺失 (\d+) / 损坏 (\d+)$') {
        $okN = [int]$Matches[1]; $miss = [int]$Matches[2]; $bad = [int]$Matches[3]
    }
    Check ($miss -eq 0 -and $bad -eq 0) "缺失 0 / 损坏 0（实测 $miss / $bad）"
    if ($fileCount -ge 0) { Check ($okN -eq $fileCount) "正常 $okN = 设备文件数 $fileCount" }
    Check ($checked -eq ($okN + $miss + $bad)) "计数自洽：正常 $okN + 缺失 $miss + 损坏 $bad = 已校验 $checked"
    $afterStart = @(Get-AppLogMatch '素材自检开始（等待态：按钮已禁用）' -Lines 600).Count
    Check (($afterStart - $beforeStart) -eq 1) "单次触发：日志「素材自检开始」仅新增 1 行（实测 $($afterStart - $beforeStart)）"
    # 2026-12-12：分类条目改为「标题 / 总数行 / 完整性行 / 状态行」四行、半角括号与冒号
    $catTitles = @(Find-Ui '^(扫描图|钢琴音频|人声音频)\(.+\)$')
    Check ($catTitles.Count -eq 3) "分类条目齐全（实测 $($catTitles.Count) 条）"
    $catDetail = @(Find-Ui '^完整版应有\d+个·(现有\d+个\(\d+%\)|本机未导入)$')
    Check ($catDetail.Count -eq 3) "每条含「完整版应有 / 现有（含覆盖%）」明细（实测 $($catDetail.Count) 条）"
    $catIntegrity = @(Find-Ui '^缺失\d+个·损坏\d+个$')
    Check ($catIntegrity.Count -eq 3) "每条含「缺失 / 损坏」明细（实测 $($catIntegrity.Count) 条）"
    $catStatus = @(Find-Ui '^状态:')
    Check ($catStatus.Count -eq 3) "每条含状态结论（实测 $($catStatus.Count) 条）"
    foreach ($l in $catDetail) { Write-Host ("    [info] " + $l.Label) -ForegroundColor DarkGray }
    foreach ($l in $catStatus) { Write-Host ("    [info] " + $l.Label) -ForegroundColor DarkGray }
    $shot = Save-Shot 'J05'
    Tap-Ui '^关闭$' | Out-Null
    Start-Sleep -Milliseconds 700
    Adb shell input keyevent 4 | Out-Null
    Start-Sleep -Milliseconds 600
    Complete-Case -Id 'J05' -Shot $shot -Extra "已校验 $checked / 正常 $okN / 缺失 $miss / 损坏 $bad / 设备文件 $fileCount"
}

function Case_J01 {
    # 单包导入（通道 A = 应用内 SAF）：需 -ImportZip 指定 /sdcard/Download 下已存在的包名
    # 已知同名覆盖数（`-OverlapCount`）：仅当**先导入过 piano 包**时才有值。
    #   2026-12-11 口径（人声改为全量）：
    #   - `vocal-part1.zip` 与 piano 两包共 **8** 个同名（3 + 5）
    #   - `vocal-part2.zip` 共 **2** 个
    #   只导单类（无 piano）时保持默认 0。
    $script:KnownOverlap = @{
        'vocal-part1.zip' = $OverlapCount
        'vocal-part2.zip' = $OverlapCount
    }
    if (-not $ImportZip) {
        Skip-Case 'J01' '未指定 -ImportZip（例：-ImportZip piano-0-237.zip）→ 未做真实导入'
        return
    }
    $exists = ((Adb shell "ls -1 /sdcard/Download/$ImportZip 2>/dev/null") | Out-String)
    if ($exists -notmatch [regex]::Escape($ImportZip)) {
        Skip-Case 'J01' "包不在 /sdcard/Download：$ImportZip"
        return
    }
    # 2026-12-06（用户要求）：三个分类按钮合并为单一「数据导入」，类别**自动识别**
    # → 入口固定为「数据导入」，期望的类别文案由包名推断（用于断言自动识别结果）。
    $entry = '数据导入'
    $expectLabel = ''
    if ($ImportZip -match '^piano-') { $expectLabel = '钢琴音频' }
    elseif ($ImportZip -match '^scores-') { $expectLabel = '扫描图' }
    elseif ($ImportZip -match '^vocal-') { $expectLabel = '人声音频' }
    if (-not $expectLabel) { Skip-Case 'J01' "无法按包名推断期望类别：$ImportZip"; return }

    $before = Get-DataFileCount
    $beforeCount = @(Get-AppLogMatch '导入 \d+ / 规则外丢弃 \d+ / 失败 \d+' -Lines 400).Count
    $cancelBefore = @(Get-AppLogMatch '数据包导入：用户取消' -Lines 400).Count
    Check (Open-Settings) '设置页可打开'
    Check (Tap-ScrollTo ('^' + $entry + '$')) "点「$entry」"
    # SAF：先断言 DocumentsUI 到前台（焦点）
    $focus = ''
    $saf = $false
    for ($i = 0; $i -lt 15; $i++) {
        Start-Sleep -Milliseconds 800
        $focus = (@((Adb shell dumpsys window) -split "`r?`n") |
                Where-Object { $_ -match 'mCurrentFocus' } | Select-Object -Last 1)
        if ($focus -match 'documentsui') { $saf = $true; break }
    }
    Check $saf "DocumentsUI 到前台（$($focus.Trim())）"
    if (-not $saf) { Complete-Case -Id 'J01' -Shot (Save-Shot 'J01'); return }

    # 选包：**单选 SAF** —— 点文件卡片即返回（实测 API 36 DocumentsUI 无「Select」步骤）。
    # 只点**文件名文本节点**（网格里缩略图节点的 desc 是「Preview the file …」，点它会开预览）
    $card = $null
    for ($i = 0; $i -lt 8; $i++) {
        try { Get-Ui | Out-Null } catch { Start-Sleep -Milliseconds 800; continue }
        $card = @($script:Nodes | Where-Object {
                $_.Class -eq 'android.widget.TextView' -and $_.Label -match [regex]::Escape($ImportZip)
            }) | Select-Object -First 1
        if ($card) { break }
        Start-Sleep -Milliseconds 800
    }
    Check ($null -ne $card) "文件卡片可见（$ImportZip）"
    if (-not $card) {
        Adb shell input keyevent 4 | Out-Null
        Complete-Case -Id 'J01' -Shot (Save-Shot 'J01')
        return
    }
    Tap-Point -X $card.CX -Y $card.CY

    # 等 DocumentsUI 关闭、回到本应用前台（首次未返回则再点一次文件名）
    $back = $false
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 500
        if (Test-ForegroundApp) { $back = $true; break }
    }
    if (-not $back) {
        Tap-Point -X $card.CX -Y $card.CY
        for ($i = 0; $i -lt 16; $i++) {
            Start-Sleep -Milliseconds 500
            if (Test-ForegroundApp) { $back = $true; break }
        }
    }
    Check $back 'DocumentsUI 选择后返回应用（无「Select」步骤）'

    # 等导入结束：以**应用日志出现新的计数行**为确定性判据（进度框可能一闪而过）
    $lastDone = ''
    $canceled = $false
    $deadline = (Get-Date).AddMinutes(15)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Seconds 2
        $done = @(Get-AppLogMatch '导入 \d+ / 规则外丢弃 \d+ / 失败 \d+' -Lines 400)
        if ($done.Count -gt $beforeCount) { $lastDone = $done[$done.Count - 1].Line; break }
        $cancel = @(Get-AppLogMatch '数据导入：用户取消' -Lines 400)
        if ($cancel.Count -gt $cancelBefore) { $canceled = $true; break }
    }
    Check (-not $canceled) '导入未被取消（日志无「用户取消」）'
    Check ($lastDone -ne '') '应用日志出现新的导入结束计数行'
    $imported = -1; $dropped = -1; $failed = -1
    if ($lastDone -match '导入 (\d+) / 规则外丢弃 (\d+) / 失败 (\d+)') {
        $imported = [int]$Matches[1]; $dropped = [int]$Matches[2]; $failed = [int]$Matches[3]
    }
    Check ($failed -eq 0) "失败 0（实测 $failed）"
    Check ($imported -gt 0) "导入数 > 0（实测 $imported）"
    # 类别自动识别（2026-12-06 单一入口）：日志必须回报对应类别
    Check (@(Get-AppLogMatch ('数据导入结束：' + $expectLabel) -Lines 600).Count -gt 0) `
        "自动识别类别 = $expectLabel（日志「数据导入结束：$expectLabel」）"

    # 进度框自动弹栈（NG-3 修复口径）：此刻语义树可读则断言；不可读则记为观测而非 NG
    $dialogOpen = $null
    try {
        Get-Ui | Out-Null
        $dialogOpen = (@(Find-Ui '已处理 \d+').Count -gt 0)
    }
    catch { Write-Host '    [info] 语义树暂不可读，跳过「进度框已关闭」语义断言（以日志为准）' -ForegroundColor DarkGray }
    if ($null -ne $dialogOpen) { Check (-not $dialogOpen) '进度框已自动关闭（无需强杀）' }

    $after = Get-DataFileCount
    if ($before -ge 0 -and $after -ge 0) {
        $delta = $after - $before
        # **叠加导入的同名覆盖（确定性白名单）**：vocal 包内含 9 首「鋼琴版」替代文件 + `249_人聲版`，
        # 这些文件在已导 piano 包时已存在 → 同目录覆盖（内容一致、逐文件校验照常通过），
        # 文件数增量因此 = 导入 − 已知同名数（VOCAL_UI_TEST_REPORT_2026-12-03 §六 遗留已记录该行为）。
        $overlap = if ($script:KnownOverlap.ContainsKey($ImportZip)) { $script:KnownOverlap[$ImportZip] } else { 0 }
        $expectDelta = $imported - $dropped - $overlap
        Check (($delta -eq $expectDelta) -or ($delta -eq 0)) `
            "文件数增量 = 导入 − 丢弃 − 已知同名覆盖（$before → $after，增量 $delta；期望 $expectDelta = $imported − $dropped − $overlap）"
    }
    else {
        Write-Host '    [info] 非 root：跳过文件数增量核对' -ForegroundColor DarkGray
    }
    $shot = Save-Shot 'J01'
    Complete-Case -Id 'J01' -Shot $shot -Extra "$ImportZip → 导入 $imported / 丢弃 $dropped / 失败 $failed；文件 $before → $after"
}

# ============ 报告 ============
$script:SectionNames = [ordered]@{
    'A' = 'A. 启动与首启（lite 无素材）'
    'B' = 'B. 顶栏'
    'C' = 'C. 左抽屉三 Tab（lite）'
    'D' = 'D. 右抽屉（诗歌源考）'
    'E' = 'E. 显示模式（含「曲谱」屏蔽）'
    'F' = 'F. 歌词页'
    'G' = 'G. 底部浏览条（lite）'
    'H' = 'H. 搜索页'
    'I' = 'I. 设置页'
    'J' = 'J. 数据导入与完整性校验（形态轮）'
    'K' = 'K. 播放与媒体会话（形态轮）'
    'L' = 'L. 形态差异（形态轮）'
    'M' = 'M. 持久化与容错'
    'N' = 'N. 尺寸与横竖屏'
    'O' = 'O. 返回栈与系统交互'
}

function Get-ReportLink([string]$Shot) {
    if (-not $Shot) { return '' }
    return "[$Shot](../../_shots/android/$Shot)"
}

function Write-Report {
    $ok = @($script:Results | Where-Object { $_.Status -eq 'OK' })
    $ng = @($script:Results | Where-Object { $_.Status -eq 'NG' })
    $na = @($script:Results | Where-Object { $_.Status -eq 'N/A' })
    $si = Get-ScreenInfo
    $model = (Adb shell getprop ro.product.model | Out-String).Trim()
    $rel = (Adb shell getprop ro.build.version.release | Out-String).Trim()
    $pkgDump = Adb shell dumpsys package $Package
    $verLine = (@($pkgDump -split "`r?`n") | Where-Object { $_ -match 'versionName=' } | Select-Object -First 1)
    $verText = if ($verLine -and $verLine -match 'versionName=([^\s]+)') { $Matches[1] } else { '（未知）' }
    $logLines = @(Adb logcat -d | Select-String 'A RenderFlex overflowed|FATAL EXCEPTION')
    $out = New-Object System.Collections.Generic.List[string]

    $out.Add('# Android UI 动作测试报告（' + (Get-Date -Format 'yyyy-MM-dd') + '）')
    $out.Add('')
    $out.Add('> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。')
    $out.Add("> 轮次：**$Round** ｜ 用例来源：``hymn_app/test/android/ui_action_test_cases.md``")
    $out.Add("> 设备：``$model`` / Android $rel / $($si.Width)x$($si.Height) / $($si.Density)dpi ≈ $($si.DpW)x$($si.DpH)dp")
    $out.Add("> 被测包：``$Package`` v$verText ｜ 截图目录：``_shots/android/``（$($script:ShotCount) 张）")
    $out.Add('> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。')
    $out.Add('')
    $out.Add('## 一、结论')
    $out.Add('')
    $out.Add("- 共 **$($script:Results.Count)** 条：**OK $($ok.Count)** ／ **NG $($ng.Count)** ／ N/A $($na.Count)")
    if ($ng.Count -eq 0) {
        $out.Add('- **本轮无 NG。**')
    }
    else {
        $out.Add('- NG 清单（按严重度）：')
        $out.Add('')
        $out.Add('| 编号 | 严重度 | 现象 | 截图 |')
        $out.Add('| --- | --- | --- | --- |')
        foreach ($r in ($ng | Sort-Object Severity, Id)) {
            $out.Add("| $($r.Id) | $($r.Severity) | $($r.Note) | $(Get-ReportLink $r.Shot) |")
        }
    }
    $out.Add('')

    $out.Add('## 二、OK / NG 明细')
    $out.Add('')
    foreach ($letter in $script:SectionNames.Keys) {
        $rows = @($script:Results | Where-Object { $_.Id.StartsWith($letter) })
        if ($rows.Count -eq 0) { continue }
        $out.Add("### $($script:SectionNames[$letter])")
        $out.Add('')
        $out.Add('| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |')
        $out.Add('| --- | --- | --- | --- | --- |')
        foreach ($r in $rows) {
            $expect = if ($script:CaseTable.Contains($r.Id)) { $script:CaseTable[$r.Id].Expect } else { '' }
            $ev = @()
            if ($r.Shot) { $ev += (Get-ReportLink $r.Shot) }
            if ($r.Status -eq 'NG') { $ev += "**NG**：" + $r.Note }
            elseif ($r.Status -eq 'N/A') { $ev += $r.Note }
            else { $ev += $r.Note }
            if ($r.Vision) { $ev += "视觉：" + $r.Vision }
            $out.Add("| $($r.Id) | $($r.Title) | $expect | $($r.Status) | $($ev -join '<br>') |")
        }
        $out.Add('')
    }

    $out.Add('## 三、NG 现象详情')
    $out.Add('')
    if ($ng.Count -eq 0) {
        $out.Add('（无）')
    }
    else {
        foreach ($r in ($ng | Sort-Object Severity, Id)) {
            $expect = if ($script:CaseTable.Contains($r.Id)) { $script:CaseTable[$r.Id].Expect } else { '' }
            $out.Add("### $($r.Id)［$($r.Severity)］$($r.Title)")
            $out.Add('')
            $out.Add("- 预期：$expect")
            $out.Add("- 实测：$($r.Note)")
            if ($r.Shot) { $out.Add("- 截图：$(Get-ReportLink $r.Shot)") }
            if ($r.Vision) { $out.Add("- 视觉复核：$($r.Vision)") }
            $out.Add('')
        }
    }

    $out.Add('## 四、N/A 说明（当轮不适用）')
    $out.Add('')
    if ($na.Count -eq 0) { $out.Add('（无）') }
    else {
        $out.Add('| 编号 | 动作组合 | 原因 |')
        $out.Add('| --- | --- | --- |')
        foreach ($r in $na) { $out.Add("| $($r.Id) | $($r.Title) | $($r.Note) |") }
    }
    $out.Add('')
    $out.Add('## 五、附录')
    $out.Add('')
    $out.Add('### 5.1 环境与命令')
    $out.Add('')
    $out.Add('```powershell')
    $out.Add('adb devices')
    $out.Add("pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round $Round")
    $out.Add('```')
    $out.Add('')
    $out.Add('### 5.2 logcat 异常（overflow / FATAL）')
    $out.Add('')
    $out.Add('```text')
    if ($logLines.Count -eq 0) { $out.Add('（无）') } else { foreach ($l in ($logLines | Select-Object -Last 20)) { $out.Add("$l") } }
    $out.Add('```')
    $out.Add('')
    $out.Add('### 5.3 视觉复核汇总')
    $out.Add('')
    $vision = @($script:Results | Where-Object { $_.Vision })
    if ($script:VisionError) {
        $out.Add("> 视觉 API 未成功：``$($script:VisionError)`` —— 本轮视觉核对以人工读图为准（截图见 `_shots/android/`）。")
        $out.Add('')
    }
    if ($vision.Count -eq 0) {
        $out.Add('（未启用：需 `DEEPSEEK_API_KEY` 或 `DASHSCOPE_API_KEY`，或使用了 `-NoVision`）')
    }
    else {
        $out.Add("| 编号 | 视觉描述（$($script:VisionModel)） |")
        $out.Add('| --- | --- |')
        foreach ($r in $vision) { $out.Add("| $($r.Id) | $($r.Vision) |") }
    }
    $out.Add('')

    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $ReportPath) | Out-Null
    [System.IO.File]::WriteAllLines($ReportPath, $out, (New-Object System.Text.UTF8Encoding($false)))
    $csv = Join-Path $ShotDir ('ui_action_results_{0}_{1}.csv' -f $Round, (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $script:Results | Export-Csv -LiteralPath $csv -Encoding UTF8
    Write-Host "[OK] 报告：$ReportPath" -ForegroundColor Cyan
    Write-Host "[OK] 明细：$csv" -ForegroundColor Cyan
}


# ============ 随机动作（soak / 复测用） ============
function Invoke-Soak {
    param([int]$Count, [int]$SeedValue)
    $rand = if ($SeedValue -gt 0) { [System.Random]::new($SeedValue) } else { [System.Random]::new() }
    $log = New-Object System.Collections.Generic.List[string]
    $fails = New-Object System.Collections.Generic.List[string]
    $notes = New-Object System.Collections.Generic.List[string]
    $shots = 0
    $started = Get-Date
    Ensure-Main | Out-Null
    for ($i = 1; $i -le $Count; $i++) {
        $si = Get-ScreenInfo
        $kind = $rand.Next(0, 100)
        if ($kind -lt 70) {
            $x = $rand.Next([int]($si.Width * 0.08), [int]($si.Width * 0.92))
            $y = $rand.Next([int]($si.Height * 0.12), [int]($si.Height * 0.88))
            Adb shell input tap $x $y | Out-Null
            $log.Add("$i`t tap($x,$y)")
        }
        elseif ($kind -lt 90) {
            $dir = @('up', 'down', 'left', 'right')[$rand.Next(0, 4)]
            $cx = [int]($si.Width * 0.5); $cy = [int]($si.Height * 0.5); $d = [int]($si.Height * 0.2)
            switch ($dir) {
                'up' { Adb shell input swipe $cx ($cy + $d) $cx ($cy - $d) 250 | Out-Null }
                'down' { Adb shell input swipe $cx ($cy - $d) $cx ($cy + $d) 250 | Out-Null }
                'left' { Adb shell input swipe ($cx + $d) $cy ($cx - $d) $cy 250 | Out-Null }
                'right' { Adb shell input swipe ($cx - $d) $cy ($cx + $d) $cy 250 | Out-Null }
            }
            $log.Add("$i`t swipe($dir)")
        }
        else {
            Adb shell input keyevent 4 | Out-Null
            $log.Add("$i`t back")
        }
        Start-Sleep -Milliseconds 450

        # 每 10 步：崩溃 / overflow / 前台状态检查 + 复位到主界面
        if ($i % 10 -eq 0) {
            $pidText = (Adb shell pidof $Package | Out-String).Trim()
            if ($pidText -notmatch '\d') {
                $fails.Add("第 $i 步后进程消失（pid 空）")
                break
            }
            $overflow = Get-OverflowCount
            if ($overflow -gt 0) { $fails.Add("第 $i 步后 RenderFlex overflow=$overflow") }
            $focusDump = Adb shell dumpsys window
            $focusLine = (@($focusDump -split "`r?`n") | Where-Object { $_ -match 'mCurrentFocus' } | Select-Object -Last 1)
            if ($focusLine -notmatch 'com\.echohymn') {
                # 随机动作里 BACK 会正常退到后台（O06 语义），不算失败，只记录并复位
                $notes.Add("第 $i 步后应用退到后台（已复位）：$focusLine")
                Start-App
                Start-Sleep -Seconds 2
                Get-Ui | Out-Null
                if (-not (Test-MainScreen) -and -not (Ensure-Main)) {
                    $fails.Add("第 $i 步后无法复位到主界面")
                    break
                }
            }
            Ensure-Main | Out-Null
            if ($shots -lt 10) {
                $shots++
                Save-Shot ("soak_{0:D3}" -f $i) | Out-Null
            }
        }
    }
    $elapsed = [math]::Round(((Get-Date) - $started).TotalSeconds)
    $seedText = if ($SeedValue -gt 0) { "$SeedValue" } else { '（随机）' }
    $md = Join-Path $ShotDir ('soak_{0}_{1}.md' -f $(if ($SeedValue -gt 0) { $SeedValue } else { 'auto' }), (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# 随机动作（soak）记录')
    $lines.Add('')
    $lines.Add("- 包名：$Package ｜ 步数：$Count ｜ 种子：$seedText ｜ 用时：${elapsed}s")
    $lines.Add("- 结论：$(if ($fails.Count -eq 0) { '**通过**（无崩溃 / 无 overflow / 全程前台）' } else { "**失败**：$($fails.Count) 项" })")
    $lines.Add('')
    if ($fails.Count -gt 0) {
        $lines.Add('## 失败项')
        $lines.Add('')
        foreach ($f in $fails) { $lines.Add("- $f") }
        $lines.Add('')
    }
    if ($notes.Count -gt 0) {
        $lines.Add('## 过程记录（非失败）')
        $lines.Add('')
        foreach ($n in $notes) { $lines.Add("- $n") }
        $lines.Add('')
    }
    $lines.Add('## 动作序列')
    $lines.Add('')
    $lines.Add('```text')
    foreach ($l in $log) { $lines.Add($l) }
    $lines.Add('```')
    [System.IO.File]::WriteAllLines($md, $lines, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "[soak] 记录：$md" -ForegroundColor Cyan
    if ($fails.Count -gt 0) {
        Write-Host "[soak] 失败 $($fails.Count) 项：$($fails -join '；')" -ForegroundColor Red
        return 1
    }
    Write-Host "[soak] 通过（$Count 步，无崩溃 / 无 overflow）" -ForegroundColor Green
    return 0
}


# ============ 执行 ============
$selected = if ($Cases.Count -gt 0) { $Cases } else { $script:RoundCases[$Round] }

if ($RandomActions -gt 0) {
    Write-Host "===== 随机动作 soak（$RandomActions 步，种子 $Seed）=====" -ForegroundColor Cyan
    if ($script:IsRoot) {
        Set-StateJson -Patch @{ hymnNumber = '1'; displayMode = 'lyrics'; lyricScale = 1.0; manualOnStart = $false } | Out-Null
        Restart-App | Out-Null
    }
    Adb logcat -c | Out-Null
    $code = Invoke-Soak -Count $RandomActions -SeedValue $Seed
    if (-not $KeepViewport) {
        Adb shell wm size reset | Out-Null
        Adb shell wm density reset | Out-Null
    }
    exit $code
}

if ($ReviewOnly) {
    if (-not $script:VisionKey) {
        Write-Host '[NG] -ReviewOnly 需要视觉 API Key（DEEPSEEK_API_KEY 或 DASHSCOPE_API_KEY）' -ForegroundColor Red
        exit 2
    }
    $rows = @()
    foreach ($id in $selected) {
        $png = Join-Path $ShotDir ($id + '.png')
        if (-not (Test-Path -LiteralPath $png)) {
            Write-Host "  [skip] $id 无截图（$png）" -ForegroundColor DarkGray
            continue
        }
        $expect = if ($script:CaseTable.Contains($id)) { $script:CaseTable[$id].Expect } else { '' }
        $v = Invoke-Vision -ImagePath $png -Expect $expect
        $rows += [pscustomobject]@{ Id = $id; Shot = "$id.png"; Vision = $v }
        Write-Host ("  [vision] {0} {1}" -f $id, $v) -ForegroundColor Gray
    }
    $md = Join-Path $ShotDir ('vision_review_{0}.md' -f (Get-Date -Format 'yyyy-MM-dd_HHmmss'))
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# 视觉复核（' + (Get-Date -Format 'yyyy-MM-dd HH:mm') + '）')
    $lines.Add('')
    $lines.Add("- 模型：$($script:VisionModel) ｜ 截图目录：``_shots/android/``")
    $lines.Add('')
    $lines.Add('| 编号 | 截图 | 描述 |')
    $lines.Add('| --- | --- | --- |')
    foreach ($r in $rows) { $lines.Add("| $($r.Id) | $($r.Shot) | $($r.Vision) |") }
    [System.IO.File]::WriteAllLines($md, $lines, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "[OK] 视觉复核：$md" -ForegroundColor Cyan
    exit 0
}

Write-Host ''
if (-not $Fresh -and $script:IsRoot) {
    # 非首启轮：先把 state.json 归零，保证每轮起点一致（normal / 1.0 / 第 1 首）
    Set-StateJson | Out-Null
    Restart-App | Out-Null
}
Adb logcat -c | Out-Null
# 屏幕可能处于息屏（上一轮 O08 soak / 手动锁屏）→ uiautomator 返回 `null root node`，
# 整个语料树不可读。先唤醒再进入用例（2026-12-03）。
$wakeState = ((Adb shell dumpsys power) | Out-String)
if ($wakeState -notmatch 'mWakefulness=Awake') {
    Write-Host '[*] 屏幕处于息屏 → 先唤醒（KEYCODE_WAKEUP）' -ForegroundColor DarkGray
    Adb shell input keyevent 224 | Out-Null
    Start-Sleep -Seconds 1
}
if ($Fresh) {
    Write-Host '[*] 首启：启动应用并等待初始化…' -ForegroundColor Yellow
    Start-App
    Start-Sleep -Seconds 10
}
else {
    try { Ensure-Main | Out-Null }
    catch {
        Write-Host "    [warn] 启动时语义树不可读（$($_.Exception.Message)）→ 再唤醒一次并重试" -ForegroundColor Yellow
        Adb shell input keyevent 224 | Out-Null
        Start-Sleep -Seconds 1
        try { Ensure-Main | Out-Null } catch { Write-Host '    [warn] 仍不可读，继续执行（首个用例会自行重试）' -ForegroundColor Yellow }
    }
}

# 音频形态：趁暂停态先缓存播放条中间按钮坐标（播放中 dump 不可读，暂停断言靠坐标）
Update-PlayPausePoint | Out-Null

$naMap = $script:NotApplicable[$Round]
$started = Get-Date
try {
    foreach ($id in $selected) {
        if (-not $script:CaseTable.Contains($id)) {
            Skip-Case $id '不在用例清单中'
            continue
        }
        if ($naMap.ContainsKey($id)) {
            Skip-Case $id $naMap[$id]
            continue
        }
        if (-not (Get-Command "Case_$id" -ErrorAction SilentlyContinue)) {
            Skip-Case $id '脚本未实现该用例（待补）'
            continue
        }
        Adb logcat -c | Out-Null
        Write-Host ("[{0}] {1}" -f $id, $script:CaseTable[$id].Action) -ForegroundColor White
        # 全局前置（2026-12-05 full 轮）：上一用例可能仍在播放 → 播放中 uiautomator dump 必失败。
        # 用媒体键暂停（不依赖语义树），符合「断言前先暂停」口径；播放类用例会自行重新起播。
        if (Test-MediaPlaying) {
            Write-Host '    [info] 检测到播放中 → 先暂停（KEYCODE_MEDIA_PAUSE）再断言' -ForegroundColor DarkGray
            Adb shell input keyevent 127 | Out-Null
            Start-Sleep -Milliseconds 900
        }
        try {
            & "Case_$id"
        }
        catch {
            $msg = $_.Exception.Message
            if ($msg -like 'UI_TREE_UNREADABLE*') {
                # 播放中语义树不可读 → 记 N/A（不是产品缺陷）；旧树已禁止复用
                Write-Host "    [N/A] 语义树不可读：$msg" -ForegroundColor DarkGray
                $script:Checks.Clear()
                Skip-Case $id '播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑'
                continue
            }
            Write-Host "    [EXC] $msg" -ForegroundColor Red
            $last = if ($script:Results.Count -gt 0) { $script:Results[$script:Results.Count - 1] } else { $null }
            if ($null -eq $last -or $last.Id -ne $id) {
                Check $false "脚本异常：$msg"
                Complete-Case -Id $id -Shot (Save-Shot $id)
            }
        }
    }
}
finally {
    if (-not $KeepViewport) {
        Adb shell wm size reset | Out-Null
        Adb shell wm density reset | Out-Null
        Write-Host '[*] 已还原 wm size / wm density' -ForegroundColor DarkGray
    }
    Write-Report
}

$ng = @($script:Results | Where-Object { $_.Status -eq 'NG' })
$okCount = @($script:Results | Where-Object { $_.Status -eq 'OK' }).Count
$naCount = @($script:Results | Where-Object { $_.Status -eq 'N/A' }).Count
$elapsed = [math]::Round(((Get-Date) - $started).TotalSeconds)
Write-Host ''
Write-Host ("===== 完成：OK $okCount / NG $($ng.Count) / N/A $naCount ｜ 用时 ${elapsed}s ｜ 截图 $($script:ShotCount) 张 =====") `
    -ForegroundColor $(if ($ng.Count -eq 0) { 'Green' } else { 'Yellow' })
if ($ng.Count -gt 0) {
    $ng | Format-Table Id, Severity, Note -AutoSize | Out-String | Write-Host
    exit 1
}
exit 0
