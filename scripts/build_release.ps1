param(
    [switch]$InstallAndroid
)

$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $projectRoot

try {
    function Invoke-Step {
        param(
            [string]$Label,
            [scriptblock]$Command
        )
        Write-Host "`n$Label" -ForegroundColor Yellow
        $global:LASTEXITCODE = 0
        & $Command
        if ($LASTEXITCODE -ne 0) {
            throw "FAILED ($Label) with exit code $LASTEXITCODE. Release aborted."
        }
    }

    # 1. Read single source of truth version from pubspec.yaml (e.g. 1.1.1)
    $pubspecPath = Join-Path -Path $projectRoot -ChildPath "pubspec.yaml"
    $versionLine = Select-String -Path $pubspecPath -Pattern "^version:\s*([0-9]+\.[0-9]+\.[0-9]+)"
    if (-not $versionLine) {
        throw "Could not find version in pubspec.yaml"
    }
    $ver = $versionLine.Matches[0].Groups[1].Value
    $outDir = Join-Path -Path $projectRoot -ChildPath (Join-Path -Path "releases" -ChildPath "v$ver")
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null

    Write-Host "=== Building Padaria 511 v$ver ===" -ForegroundColor Cyan

    # 2. Auto-sync version across app_theme.dart and installer/padaria_511.iss (UTF-8 without BOM)
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)

    $themePath = Join-Path -Path $projectRoot -ChildPath "lib\core\theme\app_theme.dart"
    if (Test-Path $themePath) {
        $themeText = [System.IO.File]::ReadAllText($themePath)
        $syncedTheme = $themeText -replace "appVersion\s*=\s*'[^']+'", "appVersion = 'v$ver'"
        if ($syncedTheme -ne $themeText) {
            [System.IO.File]::WriteAllText($themePath, $syncedTheme, $utf8NoBom)
            Write-Host "Synced app_theme.dart -> v$ver" -ForegroundColor DarkCyan
        }
    }

    $issPath = Join-Path -Path $projectRoot -ChildPath "installer\padaria_511.iss"
    if (-not (Test-Path $issPath)) {
        throw "Installer script not found: $issPath"
    }
    $issText = [System.IO.File]::ReadAllText($issPath)
    $syncedIss = $issText -replace '#define MyAppVersion "[^"]+"', "#define MyAppVersion `"$ver`""
    [System.IO.File]::WriteAllText($issPath, $syncedIss, $utf8NoBom)

    # 3. Verify dependencies & static analysis
    Invoke-Step "[1/5] Running flutter pub get..." {
        flutter pub get
    }

    Invoke-Step "[2/5] Running flutter analyze..." {
        flutter analyze
    }

    # 4. Build Windows release
    Invoke-Step "[3/5] Building Windows release..." {
        flutter build windows --release
    }

    # 5. Build lean Android arm64-v8a APK (cleans stale APKs first)
    $apkOutFolder = Join-Path -Path $projectRoot -ChildPath "build\app\outputs\flutter-apk"
    if (Test-Path $apkOutFolder) {
        Get-ChildItem -Path $apkOutFolder -Filter "*.apk" | Remove-Item -Force
    }

    Invoke-Step "[4/5] Building optimized Android APK (arm64-v8a)..." {
        flutter build apk --release --target-platform=android-arm64 --split-per-abi
    }

    # 6. Compile Inno Setup Windows installer
    $iscc = @(
        "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
        "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
        "C:\Program Files\Inno Setup 6\ISCC.exe"
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1

    if (-not $iscc) {
        throw "Inno Setup (ISCC.exe) not found."
    }

    Invoke-Step "[5/5] Compiling Windows Installer (Inno Setup)..." {
        & $iscc "/DMyAppVersion=$ver" $issPath
    }

    # 7. Collect versioned install files into releases\vX.Y.Z\
    $setupSrc = Join-Path -Path $projectRoot -ChildPath "installer\output\Padaria511_Setup_v${ver}.exe"
    $apkSrc = Join-Path -Path $apkOutFolder -ChildPath "app-arm64-v8a-release.apk"

    if (-not (Test-Path $setupSrc)) { throw "Expected installer not found: $setupSrc" }
    if (-not (Test-Path $apkSrc)) { throw "Expected arm64 APK not found: $apkSrc" }

    $setupDest = Join-Path -Path $outDir -ChildPath "Padaria511_Setup_v${ver}.exe"
    $apkDest = Join-Path -Path $outDir -ChildPath "Padaria511_v${ver}_arm64.apk"

    Copy-Item -Path $setupSrc -Destination $setupDest -Force
    Copy-Item -Path $apkSrc -Destination $apkDest -Force

    # Remove older fat APK name in this version folder if present to avoid confusion
    $legacyFatApk = Join-Path -Path $outDir -ChildPath "Padaria511_v${ver}.apk"
    if (Test-Path $legacyFatApk) {
        Remove-Item -Path $legacyFatApk -Force
    }

    Write-Host "`n=== Release v$ver ready in $outDir ===" -ForegroundColor Green
    Get-ChildItem -Path $outDir | Format-Table Name, @{Label="Size (MB)";Expression={[math]::Round($_.Length/1MB, 2)}}

    if ($InstallAndroid) {
        $installScript = Join-Path -Path $PSScriptRoot -ChildPath "install_android.ps1"
        & $installScript -ApkPath $apkDest
    }

    explorer $outDir
}
finally {
    Pop-Location
}