# ==============================================================================
# DUEBITS - Publish Phone (Android APK) Update Script
# ==============================================================================

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Publishing Phone (Android APK) OTA Update" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$PhoneDir = Join-Path $PSScriptRoot "..\duebits_phone"
$ApkSrc = "$PhoneDir\build\app\outputs\flutter-apk\app-release.apk"
$ServerBinDir = Join-Path $PSScriptRoot "bin"
$ApkDst = "$ServerBinDir\duebits_phone.apk"
$VerJson = "$ServerBinDir\app_version.json"
$VerTxt = "$ServerBinDir\version.txt"

# 1. Read version from pubspec.yaml
$pubspecPath = "$PhoneDir\pubspec.yaml"
$pubspecContent = Get-Content -Path $pubspecPath -Raw
$versionMatch = [regex]::Match($pubspecContent, 'version:\s*([0-9\.]+)\+?([0-9]*)')

if ($versionMatch.Success) {
    $version = $versionMatch.Groups[1].Value
    $build = if ($versionMatch.Groups[2].Value) { [int]$versionMatch.Groups[2].Value } else { 1 }
} else {
    $version = "1.1.25"
    $build = 44
}

Write-Host "  Detected Phone Version: v$version (Build $build)" -ForegroundColor Green

# 2. Check if APK exists or build it
if (-not (Test-Path $ApkSrc)) {
    Write-Host "  APK build not found. Building release APK now..." -ForegroundColor Yellow
    Push-Location $PhoneDir
    try {
        flutter build apk --release --target-platform android-arm64
    } finally {
        Pop-Location
    }
}

if (-not (Test-Path $ApkSrc)) {
    Write-Host "ERROR: APK build failed or app-release.apk not found." -ForegroundColor Red
    exit 1
}

# 3. Copy APK to server folder
Copy-Item -Path $ApkSrc -Destination $ApkDst -Force
$apkSize = (Get-Item $ApkDst).Length
$apkSizeMb = [math]::Round($apkSize / 1MB, 2)
Write-Host "  APK copied to server bin ($apkSizeMb MB)" -ForegroundColor Green

# 4. Write metadata files
$changelog = "• Over-The-Air Update System support`n• Seamless background downloading & install`n• Performance optimizations and bug fixes"

$meta = @{
    version = $version
    build = $build
    changelog = $changelog
    size_bytes = $apkSize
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
Write-Host "  SUCCESS: Phone APK OTA update published!" -ForegroundColor Green
Write-Host "  Version: v$version (Build $build)" -ForegroundColor Green
Write-Host "  Phone app will detect update automatically." -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
