param(
    [switch]$SkipWeb,
    [switch]$SkipAndroid,
    [switch]$SkipWindows,
    [switch]$SkipSync,
    [switch]$Trial,
    [string]$ApiBaseUrl = ""
)

$ErrorActionPreference = "Stop"
$flutterRoot = $PSScriptRoot
if (-not $flutterRoot) {
    $flutterRoot = "D:\pulseops-flutter"
}

Push-Location $flutterRoot
try {
    Write-Host "[1/4] Resolving Flutter dependencies..." -ForegroundColor Cyan
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed" }

    $webDefineArgs = @()
    $nativeDefineArgs = @()
    if ($Trial) {
        $webDefineArgs += "--dart-define=PULSEOPS_TRIAL=true"
        $nativeDefineArgs += "--dart-define=PULSEOPS_TRIAL=true"
        Write-Host "Trial access: enabled (Staging/Trial build)" -ForegroundColor Yellow
    }
    if ($ApiBaseUrl) {
        $nativeDefineArgs += "--dart-define=PULSEOPS_API_BASE_URL=$ApiBaseUrl"
        Write-Host "Native API base URL: $ApiBaseUrl" -ForegroundColor Yellow
    }

    if (-not $SkipWeb) {
        Write-Host "[2/4] Building Flutter Web..." -ForegroundColor Cyan
        flutter build web --release --base-href /app/ @webDefineArgs
        if ($LASTEXITCODE -ne 0) { throw "flutter build web failed" }
    }

    if (-not $SkipAndroid) {
        Write-Host "[3/4] Building Android APK..." -ForegroundColor Cyan
        flutter build apk --release @nativeDefineArgs
        if ($LASTEXITCODE -ne 0) { throw "flutter build apk failed" }
    }

    if (-not $SkipWindows) {
        Write-Host "[4/4] Building Windows desktop..." -ForegroundColor Cyan
        flutter build windows --release @nativeDefineArgs
        if ($LASTEXITCODE -ne 0) { throw "flutter build windows failed" }
    }

    if (-not $SkipSync) {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $flutterRoot "update_all_builds.ps1")
        if ($LASTEXITCODE -ne 0) { throw "build synchronizer failed" }
    }
} finally {
    Pop-Location
}
