# ==============================================================================
# DUEBITS - Publish Desktop (Windows) Update Script
# ==============================================================================

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Publishing Desktop (Windows) OTA Update" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$DesktopDir = Join-Path $PSScriptRoot "..\duebits"
$ReleaseDir = "$DesktopDir\build\windows\x64\runner\Release"
$ServerBinDir = Join-Path $PSScriptRoot "bin"
$ZipDst = "$ServerBinDir\duebits_windows.zip"
$VerJson = "$ServerBinDir\desktop_version.json"
$VerTxt = "$ServerBinDir\desktop_version.txt"

# 1. Read version from pubspec.yaml
$pubspecPath = "$DesktopDir\pubspec.yaml"
$pubspecContent = Get-Content -Path $pubspecPath -Raw
$versionMatch = [regex]::Match($pubspecContent, 'version:\s*([0-9\.]+)\+?([0-9]*)')

if ($versionMatch.Success) {
    $version = $versionMatch.Groups[1].Value
    $build = if ($versionMatch.Groups[2].Value) { [int]$versionMatch.Groups[2].Value } else { 1 }
} else {
    $version = "1.0.4"
    $build = 5
}

Write-Host "  Detected Desktop Version: v$version (Build $build)" -ForegroundColor Green

# 2. Check if release directory exists
if (-not (Test-Path "$ReleaseDir\duebits.exe")) {
    Write-Host "  Release binaries not found. Please build using: flutter build windows --release" -ForegroundColor Yellow
    exit 1
}

# 3. Zip release folder
Write-Host "  Packaging release binaries into $ZipDst..." -ForegroundColor Gray
if (Test-Path $ZipDst) {
    Remove-Item $ZipDst -Force
}

Compress-Archive -Path "$ReleaseDir\*" -DestinationPath $ZipDst -Force
$zipSize = (Get-Item $ZipDst).Length
$zipSizeMb = [math]::Round($zipSize / 1MB, 2)
Write-Host "  Zip package created: $zipSizeMb MB" -ForegroundColor Green

# 4. Write metadata files
$changelog = "• Over-The-Air Update System support`n• Performance optimizations and UI enhancements"

$meta = @{
    version = $version
    build = $build
    changelog = $changelog
    size_bytes = $zipSize
    released_at = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
}

$jsonContent = $meta | ConvertTo-Json -Depth 4
Set-Content -Path $VerJson -Value $jsonContent -Encoding utf8
Write-Host "  Saved $VerJson" -ForegroundColor Gray

$txtContent = "$version+$build`n$changelog"
Set-Content -Path $VerTxt -Value $txtContent -Encoding utf8
Write-Host "  Saved $VerTxt" -ForegroundColor Gray

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  SUCCESS: Desktop OTA update published!" -ForegroundColor Green
Write-Host "  Version: v$version (Build $build)" -ForegroundColor Green
Write-Host "  Clients will detect update automatically." -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
