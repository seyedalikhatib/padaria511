param(
    [string]$ApkPath = ""
)

$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $projectRoot

try {
    # 1. Locate adb.exe automatically (PATH or standard Android SDK folders)
    $adbCmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($adbCmd) {
        $adb = $adbCmd.Source
    } else {
        $adb = @(
            "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
            "$env:ANDROID_HOME\platform-tools\adb.exe",
            "$env:ANDROID_SDK_ROOT\platform-tools\adb.exe"
        ) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
    }

    if (-not $adb) {
        throw "adb.exe not found. Make sure Android SDK Platform-Tools is installed in Android Studio."
    }

    # 2. Resolve APK path automatically from pubspec.yaml version if not passed
    if ([string]::IsNullOrWhiteSpace($ApkPath)) {
        $pubspecPath = Join-Path -Path $projectRoot -ChildPath "pubspec.yaml"
        $versionLine = Select-String -Path $pubspecPath -Pattern "^version:\s*([0-9]+\.[0-9]+\.[0-9]+)"
        if (-not $versionLine) {
            throw "Could not read version from pubspec.yaml."
        }
        $ver = $versionLine.Matches[0].Groups[1].Value
        $verDir = Join-Path -Path $projectRoot -ChildPath (Join-Path -Path "releases" -ChildPath "v$ver")

        $arm64Apk = Join-Path -Path $verDir -ChildPath "Padaria511_v${ver}_arm64.apk"
        $stdApk = Join-Path -Path $verDir -ChildPath "Padaria511_v${ver}.apk"

        if (Test-Path $arm64Apk) {
            $ApkPath = $arm64Apk
        } elseif (Test-Path $stdApk) {
            $ApkPath = $stdApk
        } else {
            throw "APK not found in $verDir. Run scripts\build_release.ps1 first."
        }
    }

    if (-not (Test-Path $ApkPath)) {
        throw "APK file not found: $ApkPath"
    }

    # 3. Verify connected and authorized Android phone
    Write-Host "Checking connected Android devices..." -ForegroundColor Cyan
    $deviceLines = & $adb devices | Select-Object -Skip 1 | Where-Object { $_.Trim() -ne "" }
    $readyDevice = $deviceLines | Where-Object { $_ -match "\s+device$" } | Select-Object -First 1
    $unauthDevice = $deviceLines | Where-Object { $_ -match "\s+unauthorized$" } | Select-Object -First 1

    if ($unauthDevice) {
        throw "Phone detected but unauthorized. Unlock your phone and tap 'Allow' on the USB debugging popup, then retry."
    }
    if (-not $readyDevice) {
        throw "No Android device detected over USB. Connect your phone and enable Settings - Developer options - USB debugging."
    }

    # 4. Check device CPU ABI compatibility
    $abi = (& $adb shell getprop ro.product.cpu.abi).Trim()
    Write-Host "Connected device ABI: $abi" -ForegroundColor DarkCyan
    if ($ApkPath -match "_arm64\.apk$" -and $abi -ne "arm64-v8a") {
        throw "This APK is built for arm64-v8a, but the connected phone uses '$abi'."
    }

    # 5. Read applicationId from build.gradle.kts and force-stop app cleanly (preserves all local SQLite data)
    $gradlePath = Join-Path -Path $projectRoot -ChildPath "android\app\build.gradle.kts"
    $appId = "com.padaria511.padaria_511"
    if (Test-Path $gradlePath) {
        $idMatch = Select-String -Path $gradlePath -Pattern 'applicationId\s*=\s*"([^"]+)"'
        if ($idMatch) {
            $appId = $idMatch.Matches[0].Groups[1].Value
        }
    }

    Write-Host "Stopping running instance of $appId (keeping all data)..." -ForegroundColor Yellow
    & $adb shell am force-stop $appId | Out-Null

    # 6. Streamed in-place update (-r preserves database and settings)
    $sizeMb = [math]::Round((Get-Item $ApkPath).Length / 1MB, 2)
    Write-Host "Installing $(Split-Path -Leaf $ApkPath) ($sizeMb MB) in-place..." -ForegroundColor Yellow
    $global:LASTEXITCODE = 0
    & $adb install -r $ApkPath
    if ($LASTEXITCODE -ne 0) {
        throw "adb install failed with exit code $LASTEXITCODE. Review the exact Android error code above."
    }

    # 7. Launch Padaria 511 immediately on the phone
    Write-Host "Launching Padaria 511 on phone..." -ForegroundColor Green
    & $adb shell monkey -p $appId -c android.intent.category.LAUNCHER 1 | Out-Null
    Write-Host "Update complete! Check your phone screen." -ForegroundColor Green
}
finally {
    Pop-Location
}