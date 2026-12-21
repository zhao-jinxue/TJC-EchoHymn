# Windows 自带 OCR（Windows.Media.Ocr）批量识别目录内 PNG → TSV（page<TAB>text）
# 仅支持 Windows PowerShell 5.1（WinRT 投影在 pwsh 7 不可用）
# 用法: powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\_win_ocr.ps1 -Dir D:\x\hdr -Out D:\x\ocr.tsv
param(
    [Parameter(Mandatory = $true)][string]$Dir,
    [Parameter(Mandatory = $true)][string]$Out,
    [string]$Lang = 'zh-Hans-CN'
)

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Ocr.OcrEngine, Windows.Media.Ocr, ContentType = WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics.Imaging, ContentType = WindowsRuntime]
$null = [Windows.Globalization.Language, Windows.Globalization, ContentType = WindowsRuntime]

$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
        $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
    })[0]
function Await($op, $typeName) {
    $t = $asTask.MakeGenericMethod($typeName).Invoke($null, @($op))
    $t.Wait(-1) | Out-Null
    return $t.Result
}

$language = New-Object Windows.Globalization.Language $Lang
$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage($language)
if (-not $engine) { Write-Error "OCR engine unavailable for $Lang"; exit 2 }

$lines = New-Object System.Collections.Generic.List[string]
$files = Get-ChildItem -LiteralPath $Dir -Filter *.png | Sort-Object Name
$n = 0
foreach ($f in $files) {
    $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($f.FullName)) ([Windows.Storage.StorageFile])
    $stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
    $decoder = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
    $bitmap = Await ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
    $res = Await ($engine.RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])
    $text = ($res.Text -replace "`r|`n", ' ').Trim()
    $lines.Add($f.BaseName + "`t" + $text)
    $stream.Dispose()
    $n++
    if ($n % 50 -eq 0) { Write-Host "ocr $n / $($files.Count)" }
}
[System.IO.File]::WriteAllLines($Out, $lines, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "OCR done: $n → $Out"
