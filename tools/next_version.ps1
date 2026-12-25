<#
.SYNOPSIS
    版本号 / tag 的「0~10 逐级进位」计算与校验（规则见 .clinerules「版本号与 tag 规则」）。

.DESCRIPTION
    2026-12-25 用户定稿的规则：
      - tag 格式 `v<A>.<B>.<C>`（三位非负整数）；**第 2 位 B、第 3 位 C 只能在 0~10 之间**（10 为上限）
      - 递增（逐级进位）：C+1；C 已 =10 → C=0 且 B+1；B 已 =10 → B=0 且 A+1
        （例：2.0.9 → 2.0.10 → 2.1.0 → … → 2.10.10 → 3.0.0）
      - `hymn_app/pubspec.yaml` 的 `version: <A>.<B>.<C>+<build>` 必须与 tag 同号；`+build` 每次发版 +1
      - 配对 tag：`v<A>.<B>.<C>` 与 `android-v<A>.<B>.<C>-phone`（指向同一 commit）
      - 历史 tag（如 v1.9.11 / v2.0.10 等既有）**不改写**，规则只对后续版本生效

.PARAMETER Pubspec
    指定 pubspec 路径（缺省 hymn_app\pubspec.yaml；自测用临时文件）。

.PARAMETER Check
    只校验当前 pubspec 的版本号是否符合规则（不合规 exit 1）。

.PARAMETER Apply
    把 pubspec 的 version 改成「下一个版本」（build +1），并同步 lib/generated/app_version.dart。

.PARAMETER Version
    离线试算：给定当前版本（如 2.0.10）打印其后继版本（不读写任何文件）。

.PARAMETER SelfTest
    内置用例自测（进位 / 边界 / 非法值 / 写回），全过 exit 0。

.EXAMPLE
    pwsh -NoProfile -File tools\next_version.ps1
    pwsh -NoProfile -File tools\next_version.ps1 -Check
    pwsh -NoProfile -File tools\next_version.ps1 -Apply
    pwsh -NoProfile -File tools\next_version.ps1 -SelfTest
#>
param(
    [string]$Pubspec = '',
    [string]$Version = '',
    [switch]$Check,
    [switch]$Apply,
    [switch]$SelfTest
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$DefaultPubspec = Join-Path $Root 'hymn_app\pubspec.yaml'
if (-not $Pubspec) { $Pubspec = $DefaultPubspec }

# 规则常量：第 2 位 B / 第 3 位 C 的取值上限（含 10）
$MaxMinor = 10
$MaxPatch = 10

# ---- 纯函数：合规判定 / 逐级进位 / 解析 ----

function Test-Parts {
    param([int]$A, [int]$B, [int]$C)
    if ($A -lt 1) { return $false }                       # 第 1 位从 1 起
    if ($B -lt 0 -or $B -gt $MaxMinor) { return $false }  # 第 2 位 0~10
    if ($C -lt 0 -or $C -gt $MaxPatch) { return $false }  # 第 3 位 0~10
    return $true
}

function Get-NextParts {
    param([int]$A, [int]$B, [int]$C)
    $na = $A; $nb = $B; $nc = $C + 1
    if ($nc -gt $MaxPatch) {
        $nc = 0
        $nb = $B + 1
        if ($nb -gt $MaxMinor) {
            $nb = 0
            $na = $A + 1
        }
    }
    return @{ A = $na; B = $nb; C = $nc }
}

function Parse-VersionText {
    param([string]$Text)
    if ($Text -match '^\s*(\d+)\.(\d+)\.(\d+)\s*$') {
        return @{ A = [int]$Matches[1]; B = [int]$Matches[2]; C = [int]$Matches[3] }
    }
    return $null
}

function Read-PubspecVersion {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { throw "找不到 pubspec：$Path" }
    $hit = Get-Content -LiteralPath $Path -Encoding UTF8 |
        Select-String -Pattern '^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$' | Select-Object -First 1
    if (-not $hit) { throw "pubspec 里没有合法的 'version: A.B.C+Build' 行：$Path" }
    return @{
        A     = [int]$hit.Matches[0].Groups[1].Value
        B     = [int]$hit.Matches[0].Groups[2].Value
        C     = [int]$hit.Matches[0].Groups[3].Value
        Build = [int]$hit.Matches[0].Groups[4].Value
    }
}

# ---- 自测（内置用例）----

if ($SelfTest) {
    $script:fail = 0
    function Assert-Next {
        param([string]$From, [string]$Expect)
        $p = Parse-VersionText $From
        if ($null -eq $p) {
            Write-Host "FAIL  解析失败: $From" -ForegroundColor Red; $script:fail++; return
        }
        $n = Get-NextParts $p.A $p.B $p.C
        $got = "$($n.A).$($n.B).$($n.C)"
        if ($got -eq $Expect) {
            Write-Host "OK    $From -> $got" -ForegroundColor Green
        } else {
            Write-Host "FAIL  $From -> $got（期望 $Expect）" -ForegroundColor Red; $script:fail++
        }
    }
    function Assert-Valid {
        param([string]$Ver, [bool]$Expect)
        $p = Parse-VersionText $Ver
        $got = ($null -ne $p) -and (Test-Parts $p.A $p.B $p.C)
        if ($got -eq $Expect) {
            Write-Host "OK    合规判定 $Ver = $got（期望 $Expect）" -ForegroundColor Green
        } else {
            Write-Host "FAIL  合规判定 $Ver = $got（期望 $Expect）" -ForegroundColor Red; $script:fail++
        }
    }

    Write-Host '---- 1) 递增（逐级进位）----'
    Assert-Next '2.0.9' '2.0.10'
    Assert-Next '2.0.10' '2.1.0'      # 第 3 位已到 10 → 进位到第 2 位
    Assert-Next '2.1.0' '2.1.1'
    Assert-Next '2.9.10' '2.10.0'
    Assert-Next '2.10.10' '3.0.0'     # 第 2、3 位都到 10 → 进位到第 1 位
    Assert-Next '2.10.0' '2.10.1'
    Assert-Next '1.9.10' '1.10.0'

    Write-Host '---- 2) 合规判定（第 2/3 位 0~10）----'
    Assert-Valid '2.0.10' $true
    Assert-Valid '2.10.10' $true
    Assert-Valid '1.0.0' $true
    Assert-Valid '2.0.11' $false      # 第 3 位超限
    Assert-Valid '2.11.0' $false      # 第 2 位超限
    Assert-Valid '0.0.0' $false       # 第 1 位从 1 起
    Assert-Valid '2.0' $false         # 不是三段
    Assert-Valid 'v2.0.10' $false     # 带 v 前缀（tag 才带 v，pubspec 不带）

    Write-Host '---- 3) -Apply 写回（临时 pubspec）----'
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('echohymn_pubspec_' + [guid]::NewGuid().ToString('N') + '.yaml')
    try {
        [System.IO.File]::WriteAllText($tmp, "name: echo_hymn`r`nversion: 2.0.10+35`r`n", (New-Object System.Text.UTF8Encoding($false)))
        $null = & pwsh -NoProfile -File $PSCommandPath -Pubspec $tmp -Apply 2>&1
        if ((Get-Content -LiteralPath $tmp -Raw) -match 'version: 2\.1\.0\+36') {
            Write-Host 'OK    -Apply: 2.0.10+35 -> 2.1.0+36' -ForegroundColor Green
        } else {
            Write-Host 'FAIL  -Apply 未写成 2.1.0+36' -ForegroundColor Red; $script:fail++
        }
    } finally {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }

    Write-Host ('==== SelfTest: ' + $(if ($script:fail -eq 0) { 'PASS' } else { "FAIL ($($script:fail))" }) + ' ====')
    exit $(if ($script:fail -eq 0) { 0 } else { 1 })
}

# ---- 离线试算：-Version x.y.z ----

if ($Version) {
    $p = Parse-VersionText $Version
    if ($null -eq $p -or -not (Test-Parts $p.A $p.B $p.C)) {
        Write-Host "版本号不合规：$Version（第 2、3 位必须 0~10，第 1 位 >=1）" -ForegroundColor Red
        exit 1
    }
    $n = Get-NextParts $p.A $p.B $p.C
    $next = "$($n.A).$($n.B).$($n.C)"
    Write-Host "当前 $Version → 下一个 $next（tag v$next / android-v$next-phone）"
    exit 0
}

# ---- 读 pubspec 当前版本 ----

$cur = Read-PubspecVersion $Pubspec
$curText = "$($cur.A).$($cur.B).$($cur.C)"
$valid = Test-Parts $cur.A $cur.B $cur.C

if ($Check) {
    if (-not $valid) {
        Write-Host "不合规：pubspec version = $curText（第 2、3 位必须 0~10，第 1 位 >=1）" -ForegroundColor Red
        exit 1
    }
    Write-Host "OK：pubspec version = $curText+$($cur.Build) 符合 0~10 规则" -ForegroundColor Green
    exit 0
}

if (-not $valid) {
    Write-Host "当前 pubspec 版本 $curText 不合规（第 2、3 位必须 0~10）——规则只对后续生效，请先按规则修正" -ForegroundColor Red
    exit 1
}

$n = Get-NextParts $cur.A $cur.B $cur.C
$next = "$($n.A).$($n.B).$($n.C)"
$nextBuild = $cur.Build + 1

if ($Apply) {
    $raw = Get-Content -LiteralPath $Pubspec -Raw -Encoding UTF8
    # 用正向预查 (?=\r?$) 匹配行尾（兼容 CRLF / LF，且不吞掉 \r，保持原文件行尾风格）
    $newRaw = [regex]::Replace($raw, '(?m)^version:\s*\d+\.\d+\.\d+\+\d+[ \t]*(?=\r?$)', "version: $next+$nextBuild")
    if ($newRaw -eq $raw) { throw "pubspec 未发生变化（未找到 'version: A.B.C+Build' 行）：$Pubspec" }
    [System.IO.File]::WriteAllText($Pubspec, $newRaw, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "已写入 pubspec：$curText+$($cur.Build) -> $next+$nextBuild" -ForegroundColor Green
    if ((Resolve-Path -LiteralPath $Pubspec).Path -eq (Resolve-Path -LiteralPath $DefaultPubspec).Path) {
        & pwsh -NoProfile -File (Join-Path $Root 'tools\gen_app_version.ps1')
    }
    exit 0
}

Write-Host "当前：$curText+$($cur.Build)"
Write-Host "下一个：$next+$nextBuild"
Write-Host "  tag：v$next  /  android-v$next-phone"
Write-Host "  （写入 pubspec：pwsh -NoProfile -File tools\next_version.ps1 -Apply）"
