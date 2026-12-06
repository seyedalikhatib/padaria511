$ErrorActionPreference = "Stop"

# Read version (e.g. 1.0.0) from pubspec.yaml
$versionLine = Select-String -Path "pubspec.yaml" -Pattern "^version:\s*([0-9]+\.[0-9]+\.[0-9]+)"
if (-not $versionLine) {
    throw "Could not find version in pubspec.yaml"
}
$ver = $versionLine.Matches[0].Groups[1].Value
$outDir = Join-Path "releases" "v$ver"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

Write-Host "=== Building Padaria 511 v$ver ===" -ForegroundColor Cyan

flutter pub get
flutter analyze

Write-Host "`n[1/3] Building Windows release..." -ForegroundColor Yellow
flutter build windows --release

Write-Host "`n[2/3] Building Android APK release..." -ForegroundColor Yellow
flutter build apk --release

Write-Host "`n[3/3] Compiling Windows Installer (Inno Setup)..." -ForegroundColor Yellow
$iscc = @(
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
    "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
    "C:\Program Files\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $iscc) {
    throw "Inno Setup (ISCC.exe) not found."
}

& $iscc "/DMyAppVersion=$ver" "installer\padaria_511.iss"

# Collect both versioned install files in one folder
Copy-Item "installer\output\Padaria511_Setup_v$ver.exe" (Join-Path $outDir "Padaria511_Setup_v$ver.exe") -Force
Copy-Item "build\app\outputs\flutter-apk\app-release.apk" (Join-Path $outDir "Padaria511_v$ver.apk") -Force

Write-Host "`n=== Release v$ver ready in $outDir ===" -ForegroundColor Green
Get-ChildItem $outDir | Format-Table Name, @{Label="Size (MB)";Expression={[math]::Round($_.Length/1MB, 2)}}
explorer $outDir