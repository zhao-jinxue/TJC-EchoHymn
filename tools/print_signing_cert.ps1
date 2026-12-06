# 打印 Android 发布签名证书指纹（供「开发者验证」登记 / 核对安装包身份）
#
# 背景（2026-12-06）：Android 16 / HyperOS 系统在侧载安装时会提示
# 「开发者未验证 · 身份未经核实 / 签名来源不明」。该判定**不读 APK 内的元数据**，
# 而是拿「包名 + 签名证书指纹」去比对开发者已登记的记录 —— 因此需要在
# Google「Android 开发者验证」控制台登记**包名**与**签名证书 SHA-256 指纹**，
# 而这个脚本就是取出该指纹的唯一入口（与构建用的 keystore 完全一致）。
#
# 用法：
#   pwsh -NoProfile -File tools\print_signing_cert.ps1
#   pwsh -NoProfile -File tools\print_signing_cert.ps1 -PackageName com.echohymn.app
#
# 输出：包名 / 别名 / 证书主体（CN） / 有效期 / SHA-256 / SHA-1（均为大写十六进制）。
# 说明：keystore 路径与口令从 hymn_app/android/key.properties 读取（已 gitignore）；
#       口令只作为 keytool 参数传入，不会打印到控制台。
param(
    [string]$KeyProperties = '',
    [string]$PackageName = 'com.echohymn.app'
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($KeyProperties)) {
    $KeyProperties = Join-Path (Split-Path -Parent $PSScriptRoot) 'hymn_app\android\key.properties'
}

if (-not (Test-Path -LiteralPath $KeyProperties)) {
    Write-Error "找不到 key.properties：$KeyProperties（换机后请先恢复签名证书）"
    exit 1
}

$androidDir = Split-Path -Parent $KeyProperties
$props = @{}
foreach ($line in Get-Content -LiteralPath $KeyProperties) {
    if ($line -match '^\s*([^#=]+?)\s*=\s*(.*)$') { $props[$Matches[1]] = $Matches[2].Trim() }
}

$storeFile = $props['storeFile']
$storePass = $props['storePassword']
$alias = $props['keyAlias']
$keyPass = $props['keyPassword']
if (-not $storeFile -or -not $storePass -or -not $alias) {
    Write-Error 'key.properties 缺少 storeFile / storePassword / keyAlias'
    exit 1
}

$keystore = if ([System.IO.Path]::IsPathRooted($storeFile)) {
    $storeFile
} else {
    Join-Path $androidDir $storeFile
}
if (-not (Test-Path -LiteralPath $keystore)) {
    Write-Error "找不到 keystore：$keystore"
    exit 1
}

# keytool 定位：PATH → JAVA_HOME → 常见 JDK 目录（本机 Gradle Daemon 用 D:\Java\jdk-17…）
$keytool = $null
$cmd = Get-Command keytool -ErrorAction SilentlyContinue
if ($cmd) {
    $keytool = $cmd.Source
} elseif ($env:JAVA_HOME -and (Test-Path (Join-Path $env:JAVA_HOME 'bin\keytool.exe'))) {
    $keytool = Join-Path $env:JAVA_HOME 'bin\keytool.exe'
} else {
    $candidates = @()
    foreach ($root in @('D:\Java', 'C:\Program Files\Java', 'C:\Program Files\Android\Android Studio\jbr')) {
        if (Test-Path -LiteralPath $root) {
            $candidates += (Get-ChildItem -LiteralPath $root -Filter keytool.exe -Recurse -ErrorAction SilentlyContinue |
                    Select-Object -ExpandProperty FullName)
        }
    }
    if ($candidates.Count -gt 0) { $keytool = $candidates[0] }
}
if (-not $keytool) {
    Write-Error '找不到 keytool.exe（请安装 JDK，或把 %JAVA_HOME%\bin 加进 PATH）'
    exit 1
}

# keytool 的输出随系统语言变化（中文环境为「所有者 / 有效期」）→ 两种语言都解析
$out = & $keytool -list -v -keystore $keystore -alias $alias -storepass $storePass 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) {
    Write-Error "keytool 读取证书失败：`n$out"
    exit 1
}

function Get-Field([string]$pattern) {
    $m = [regex]::Match($out, $pattern)
    if ($m.Success) { return $m.Groups[1].Value.Trim() }
    return ''
}

$owner = Get-Field '(?:Owner|所有者)\s*:\s*(.+)'
# 「有效期」行格式随语言 / JDK 版本不同：
#   `Valid from: … until: …` / `有效期: … 至 …` / `生效时间: …, 失效时间: …`
# → 整行截取后去前缀，原样输出，不猜测日期格式。
$validLine = [regex]::Match($out, '(?m)^\s*(?:Valid from|有效期|生效时间)[^\r\n]*').Value
$valid = ($validLine -replace '^\s*(?:Valid from|有效期|生效时间)\s*:\s*', '').Trim()
$sha256 = Get-Field 'SHA256:\s*([0-9A-Fa-f:]+)'
$sha1 = Get-Field 'SHA1:\s*([0-9A-Fa-f:]+)'

# 去掉冒号、转大写：开发者验证控制台/文档统一用这种写法
function Normalize([string]$hex) {
    if (-not $hex) { return '' }
    return ($hex -replace ':', '').ToUpperInvariant()
}

'=== EchoHymn Android 签名证书 ==='
"包名            : $PackageName"
"keystore        : $keystore"
"别名(alias)     : $alias"
"证书主体        : $owner"
"有效期          : $valid"
"证书 SHA-256    : $(Normalize $sha256)"
"证书 SHA-1      : $(Normalize $sha1)"
''
'用途：在 Google「Android 开发者验证」登记时填「包名 + 签名证书 SHA-256」；'
'      系统据此判定侧载安装的应用是否为已验证开发者发布（APK 内容本身无法自证）。'
