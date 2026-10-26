param(
    [string]$LiveDistDir = ""
)

Write-Host "========================================================" -ForegroundColor Cyan
Write-Host "   PulseOps Flutter - Self-Contained Build Synchronizer   " -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan

$flutterRoot = $PSScriptRoot
if (-not $flutterRoot) {
    $flutterRoot = "D:\pulseops-flutter"
}

$distDir = Join-Path $flutterRoot "dist"
New-Item -ItemType Directory -Path $distDir -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $distDir "app") -Force | Out-Null
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# ---- Read the single source of version truth: pubspec.yaml ----
$pubspecPath = Join-Path $flutterRoot "pubspec.yaml"
$appVersion = "2.0.0"
$buildNumber = "2"
if (Test-Path $pubspecPath) {
    $match = Select-String -Path $pubspecPath -Pattern '^version:\s*([^\+]+)\+?(\d*)'
    if ($match -and $match.Matches) {
        $appVersion = $match.Matches[0].Groups[1].Value.Trim()
        if ($match.Matches[0].Groups[2].Value) {
            $buildNumber = $match.Matches[0].Groups[2].Value.Trim()
        }
    }
}

# ---- 1. Android APK ----
$apkSource = Join-Path $flutterRoot "build\app\outputs\flutter-apk\app-release.apk"
if (Test-Path $apkSource) {
    Write-Host "[1/4] Updating Android APK (PulseOps.apk)..."
    Copy-Item $apkSource (Join-Path $flutterRoot "PulseOps.apk") -Force
    Copy-Item $apkSource (Join-Path $distDir "PulseOps.apk") -Force
    $apkSize = (Get-Item $apkSource).Length / 1MB
    Write-Host "  -> Deployed APK ($([math]::Round($apkSize, 2)) MB)" -ForegroundColor Green
} else {
    Write-Host "[WARN] APK source not found at $apkSource" -ForegroundColor Yellow
}

# ---- 2. Windows portable ZIP + single-file installer ----
$exeSource = Join-Path $flutterRoot "build\windows\x64\runner\Release\PulseOps.exe"
if (Test-Path $exeSource) {
    Write-Host "[2/4] Packaging Windows installer and portable ZIP..."
    $packageScript = Join-Path $flutterRoot "package_windows.ps1"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $packageScript `
        -FlutterRoot $flutterRoot -OutputDir $distDir -TestInstaller
    if ($LASTEXITCODE -ne 0) {
        throw "Windows packaging failed."
    }

    Copy-Item (Join-Path $distDir "PulseOps.exe") (Join-Path $flutterRoot "PulseOps.exe") -Force
    Copy-Item (Join-Path $distDir "PulseOps-Windows.zip") (Join-Path $flutterRoot "PulseOps-Windows.zip") -Force
    Write-Host "  -> Deployed Windows installer and portable ZIP" -ForegroundColor Green
} else {
    Write-Host "[WARN] Windows EXE source not found at $exeSource" -ForegroundColor Yellow
}

# ---- 3. Flutter Web App ----
$webSource = Join-Path $flutterRoot "build\web"
if (Test-Path (Join-Path $webSource "index.html")) {
    Write-Host "[3/4] Updating Flutter Web App (/app/)..."
    $webTarget = Join-Path $distDir "app"
    if (Test-Path $webTarget) {
        Get-ChildItem -Path $webTarget -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }
    Copy-Item (Join-Path $webSource "*") $webTarget -Recurse -Force

    # Flutter serves main.dart.js with a one-week immutable cache header.
    # Add a build-number query so a published update is never shadowed by an
    # older cached bundle. The bootstrap and index must be busted together.
    $indexPath = Join-Path $webTarget "index.html"
    if (Test-Path $indexPath) {
        $indexHtml = [System.IO.File]::ReadAllText($indexPath)
        # The backend mounts the SPA at /app/, so relative asset URLs must
        # resolve under /app/ rather than the server root.
        $indexHtml = $indexHtml.Replace('<base href="/">', '<base href="/app/">')
        $indexHtml = $indexHtml.Replace(
            'src="flutter_bootstrap.js"',
            "src=`"flutter_bootstrap.js?v=$buildNumber`""
        )
        [System.IO.File]::WriteAllText($indexPath, $indexHtml, $utf8NoBom)
    }
    $bootstrapPath = Join-Path $webTarget "flutter_bootstrap.js"
    if (Test-Path $bootstrapPath) {
        $bootstrap = [System.IO.File]::ReadAllText($bootstrapPath)
        $bootstrap = $bootstrap.Replace(
            '"mainJsPath":"main.dart.js"',
            "`"mainJsPath`":`"main.dart.js?v=$buildNumber`""
        )
        # Newer Flutter toolchains emit `mainJsPath??"main.dart.js"` instead of
        # the older literal JSON pair. Cache-bust that form too so a published
        # build can never be shadowed by the one-week immutable main.dart.js.
        $bootstrap = $bootstrap.Replace(
            'mainJsPath??"main.dart.js"',
            "mainJsPath??`"main.dart.js?v=$buildNumber`""
        )
        [System.IO.File]::WriteAllText($bootstrapPath, $bootstrap, $utf8NoBom)
    }

    Write-Host "  -> Deployed Flutter Web App to /app/ (cache-busted build $buildNumber)" -ForegroundColor Green
} else {
    Write-Host "[WARN] Flutter Web source not found at $webSource" -ForegroundColor Yellow
}

# ---- 4. Version manifest for the app + backend /api/v1/version ----
Write-Host "[4/4] Writing version manifest..."
$versionInfo = @{
    app_name = "PulseOps"
    package_name = "pulseops_flutter"
    version = $appVersion
    # package_info_plus reads this as a String on Web. Keeping it numeric
    # throws a type error and silently leaves the update card on its fallback
    # version (2.1.0 / build 3), so always emit a string here.
    build_number = [string]$buildNumber
    release_name = "PulseOps $appVersion - Navy Identity, Paymob Egypt Demo, 50% Staff Discount & Dual Consultations"
    release_date = (Get-Date).ToString("yyyy-MM-dd")
    downloads = @{
        apk = "/PulseOps.apk"
        exe = "/PulseOps.exe"
        windows_zip = "/PulseOps-Windows.zip"
        web = "/app/"
    }
    platforms = @{
        web = @{ url = "/app/"; updatable = $true }
        android = @{ url = "/PulseOps.apk"; updatable = $true; file_name = "PulseOps.apk" }
        windows = @{ url = "/PulseOps.exe"; updatable = $true; file_name = "PulseOps.exe"; portable_zip = "/PulseOps-Windows.zip" }
    }
    updatable = $true
} | ConvertTo-Json -Depth 6

[System.IO.File]::WriteAllText((Join-Path $distDir "version.json"), $versionInfo, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $distDir "app\version.json"), $versionInfo, $utf8NoBom)
$assetsDir = Join-Path $flutterRoot "assets"
if (Test-Path $assetsDir) {
    [System.IO.File]::WriteAllText((Join-Path $assetsDir "version.json"), $versionInfo, $utf8NoBom)
}

# ---- 5. Publish to the live backend directory ----
if ($LiveDistDir -and (Test-Path $LiveDistDir)) {
    Write-Host "[5/5] Publishing releases to live dist: $LiveDistDir"
    foreach ($name in @("PulseOps.apk", "PulseOps.exe", "PulseOps-Windows.zip", "version.json")) {
        $source = Join-Path $distDir $name
        if (Test-Path $source) {
            Copy-Item $source (Join-Path $LiveDistDir $name) -Force
        }
    }
    $liveApp = Join-Path $LiveDistDir "app"
    New-Item -ItemType Directory -Path $liveApp -Force | Out-Null
    if (Test-Path (Join-Path $distDir "app\index.html")) {
        Get-ChildItem -Path $liveApp -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        Copy-Item (Join-Path $distDir "app\*") $liveApp -Recurse -Force
    }
    [System.IO.File]::WriteAllText((Join-Path $liveApp "version.json"), $versionInfo, $utf8NoBom)
    Write-Host "  -> Live web, APK and Windows downloads updated" -ForegroundColor Green
} else {
    Write-Host "[WARN] Live dist not found at $LiveDistDir; staged files remain in $distDir" -ForegroundColor Yellow
}

Write-Host "========================================================" -ForegroundColor Cyan
Write-Host " All releases are up to date: Windows installer + ZIP, Web, APK" -ForegroundColor Green
Write-Host " Version: $appVersion (Build $buildNumber)" -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan

