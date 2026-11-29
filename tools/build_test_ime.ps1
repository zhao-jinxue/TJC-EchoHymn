<#
.SYNOPSIS
    构建并安装「仅测试用」无界面输入法（`com.echohymn.adbime`），用于 UI 自动化向搜索框注入中文。

.DESCRIPTION
    为什么需要：`adb shell input text` 不支持非 ASCII（中文直接抛 NullPointerException），
    而 H02/H03（中文标题 / 歌词搜索）必须有中文输入通道。

    为什么不直接用 ADBKeyboard：其预编译 APK（v2.0，targetSdk 33）动态注册广播时未带
    `RECEIVER_EXPORTED`，在 Android 14+（本项目模拟器 API 36）上收不到 `am broadcast`
    （实测输入框始终为空；`dumpsys activity` 无 `ADB_INPUT` 接收器）。详见
    `docs/Android/TRIAL_GUIDE.md` §六。

    本脚本做的事：
        1. 把 `tools\test_ime\`（极小 Android 工程，入库）拷到构建目录（默认 `_shots\adbime_build`，gitignored）；
        2. 用 hymn_app 现成的 Gradle wrapper（Gradle 9.1 + AGP 9.0.1）`assembleDebug`；
        3. `adb install -r`（debug 签名，可调试）；
        4. `ime enable` + `ime set`（刚装完 PMS 可能还没登记，脚本会自动重试）；
        5. 校验当前默认输入法 = 本组件；`-SelfCheck` 时再发一条中文广播确认通道可用。

    协议（与 ADBKeyboard 兼容）：
        adb shell am broadcast -a ADB_INPUT_B64 --es msg <UTF-8 文本的 base64>
        adb shell am broadcast -a ADB_INPUT_TEXT --es msg <ASCII 文本>
        adb shell am broadcast -a ADB_ACTION_SEARCH / ADB_CLEAR_TEXT

    测试结束后请还原系统输入法（`tools\android_ui_action_test.ps1` 的 H02/H03 会自动还原）：
        adb shell ime set com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME

.PARAMETER BuildDir
    构建目录，默认 `<repo>\_shots\adbime_build`。

.PARAMETER Clean
    构建前清空构建目录（验证「从零可重建」时使用；不清则复用 Gradle 缓存，约 20 s）。

.PARAMETER NoInstall
    只构建，不安装 / 不切换输入法。

.PARAMETER SelfCheck
    安装后额外发一条中文广播（`自检`）确认广播通道返回 `Broadcast completed: result=0`。

.EXAMPLE
    pwsh -NoProfile -File tools\build_test_ime.ps1
    pwsh -NoProfile -File tools\build_test_ime.ps1 -Clean -SelfCheck
#>
param(
    [string]$BuildDir = '',
    [string]$SdkDir = '',
    [switch]$Clean,
    [switch]$NoInstall,
    [switch]$SelfCheck
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not $BuildDir) { $BuildDir = Join-Path $Root '_shots\adbime_build' }
$SrcDir = Join-Path $Root 'tools\test_ime'
$ImeId = 'com.echohymn.adbime/.TestIme'
$Pkg = 'com.echohymn.adbime'

if (-not (Test-Path -LiteralPath $SrcDir)) { throw "测试 IME 源码目录不存在：$SrcDir" }
if (-not $SdkDir) {
    $SdkDir = if ($env:ANDROID_HOME) { $env:ANDROID_HOME }
    elseif ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT }
    elseif (Test-Path 'D:\Android\Sdk') { 'D:\Android\Sdk' }
    else { '' }
}
if (-not $SdkDir -or -not (Test-Path -LiteralPath $SdkDir)) { throw '未找到 Android SDK（用 -SdkDir 指定，或设置 ANDROID_HOME）' }
$Gradlew = Join-Path $Root 'hymn_app\android\gradlew.bat'
if (-not (Test-Path -LiteralPath $Gradlew)) { throw "找不到 Gradle wrapper：$Gradlew" }

Write-Host '===== 构建测试用无界面 IME（仅供 UI 自动化）=====' -ForegroundColor Cyan
Write-Host "源码：$SrcDir" -ForegroundColor Gray
Write-Host "构建：$BuildDir" -ForegroundColor Gray
Write-Host "SDK ：$SdkDir" -ForegroundColor Gray

# ---- 1. 准备构建目录（把入库源码同步进去）----
if ($Clean -and (Test-Path -LiteralPath $BuildDir)) {
    Write-Host '[*] -Clean：清空构建目录' -ForegroundColor Yellow
    Remove-Item -LiteralPath $BuildDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path (Join-Path $BuildDir 'app') | Out-Null
Copy-Item -Path (Join-Path $SrcDir '*') -Destination $BuildDir -Recurse -Force

# ---- 2. 构建 ----
Write-Host '[*] gradlew assembleDebug ...' -ForegroundColor Cyan
$env:ANDROID_HOME = $SdkDir
$env:ANDROID_SDK_ROOT = $SdkDir
# 注意：不要把 gradlew 的输出接进管道 —— Gradle 守护进程会继承 stdout 句柄，管道迟迟不结束（表现为假死）。
# 统一重定向到日志文件，结束后读尾部。
$logPath = Join-Path $BuildDir 'build.log'
& $Gradlew -p $BuildDir assembleDebug --console=plain *> $logPath
$buildCode = $LASTEXITCODE
Get-Content -LiteralPath $logPath -Encoding UTF8 -Tail 25 | ForEach-Object { Write-Host $_ }
if ($buildCode -ne 0) { throw "构建失败（gradlew exit=$buildCode，日志：$logPath）" }
$apk = Join-Path $BuildDir 'app\build\outputs\apk\debug\app-debug.apk'
if (-not (Test-Path -LiteralPath $apk)) { throw "构建成功但找不到 APK：$apk" }
Write-Host ("[OK] APK：{0}（{1:N0} 字节）" -f $apk, (Get-Item $apk).Length) -ForegroundColor Green

if ($NoInstall) {
    Write-Host '[*] -NoInstall：跳过安装与输入法切换' -ForegroundColor Yellow
    exit 0
}

# ---- 3. 安装 ----
$devices = @(adb devices | Select-String '\sdevice$')
if ($devices.Count -eq 0) { throw '没有可用设备（先启动模拟器或连接真机）' }
$install = (adb install -r $apk 2>&1 | Out-String)
if ($install -notmatch 'Success') { throw "安装失败：$install" }
Write-Host "[OK] 已安装 $Pkg" -ForegroundColor Green

# ---- 4. 启用并切换（PMS 登记有延迟，自动重试）----
$enabled = $false
for ($i = 0; $i -lt 5; $i++) {
    $out = (adb shell ime enable $ImeId 2>&1 | Out-String)
    if ($out -notmatch 'Unknown input method') { $enabled = $true; break }
    Start-Sleep -Seconds 2
}
if (-not $enabled) { throw "ime enable 失败（5 次重试仍 Unknown）：$out" }
$setOut = (adb shell ime set $ImeId 2>&1 | Out-String)
Write-Host ("[OK] ime set：{0}" -f $setOut.Trim()) -ForegroundColor Green

$current = ((adb shell settings get secure default_input_method) | Out-String).Trim()
if ($current -ne 'com.echohymn.adbime/.TestIme') { throw "默认输入法未切换成功（当前：$current）" }
Write-Host "[OK] 当前输入法 = $current" -ForegroundColor Green

# ---- 5. 可选自检：发一条中文广播 ----
if ($SelfCheck) {
    $b64 = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes('自检'))
    $bc = (adb shell am broadcast -a ADB_INPUT_B64 --es msg $b64 2>&1 | Out-String)
    if ($bc -notmatch 'Broadcast completed: result=0') { throw "中文广播自检失败：$bc" }
    Write-Host '[OK] 中文广播自检通过（result=0；输入框内是否落字取决于当前焦点）' -ForegroundColor Green
}

Write-Host ''
Write-Host '完成。测试结束后可还原系统输入法：' -ForegroundColor Cyan
Write-Host '  adb shell ime set com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME' -ForegroundColor Gray
Write-Host '（tools\android_ui_action_test.ps1 的 H02/H03 会自动切换并还原）' -ForegroundColor Gray
exit 0
