param(
    [string]$FlutterRoot = "D:\pulseops-flutter",
    [string]$OutputDir = "",
    [switch]$TestInstaller
)

$ErrorActionPreference = "Stop"

if (-not $OutputDir) {
    $OutputDir = Join-Path $FlutterRoot "dist"
}

$releaseDir = Join-Path $FlutterRoot "build\windows\x64\runner\Release"
$appExe = Join-Path $releaseDir "PulseOps.exe"
if (-not (Test-Path $appExe)) {
    throw "Windows release not found at $appExe. Run 'flutter build windows --release' first."
}

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

# Close previous instances so the files can be replaced.
Get-Process -Name "PulseOps" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

$zipPath = Join-Path $OutputDir "PulseOps-Windows.zip"
if (Test-Path $zipPath) {
    Remove-Item $zipPath -Force
}
Write-Host "[package] Creating portable ZIP..."
Compress-Archive -Path (Join-Path $releaseDir "*") -DestinationPath $zipPath -CompressionLevel Optimal

$installerPath = Join-Path $OutputDir "PulseOps.exe"
if (Test-Path $installerPath) {
    Remove-Item $installerPath -Force
}

$csc = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $csc)) {
    $csc = "C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe"
}
if (-not (Test-Path $csc)) {
    throw "The .NET Framework C# compiler (csc.exe) was not found."
}

$sourceTemplate = Join-Path $FlutterRoot "installer\PulseOpsInstaller.cs"

# Keep the installer metadata in lockstep with pubspec.yaml.
$appVersion = "1.0.0"
$buildNumber = "0"
$pubspecPath = Join-Path $FlutterRoot "pubspec.yaml"
if (Test-Path $pubspecPath) {
    $match = Select-String -Path $pubspecPath -Pattern '^version:\s*([^\+]+)\+?(\d*)'
    if ($match -and $match.Matches) {
        $appVersion = $match.Matches[0].Groups[1].Value.Trim()
        if ($match.Matches[0].Groups[2].Value) {
            $buildNumber = $match.Matches[0].Groups[2].Value.Trim()
        }
    }
}
$assemblyVersion = "$appVersion.$buildNumber"
$informationalVersion = "$appVersion+$buildNumber"
$template = Get-Content -Path $sourceTemplate -Raw
$source = Join-Path $env:TEMP ("PulseOpsInstaller-" + [guid]::NewGuid().ToString("N") + ".cs")
$compiledSource = $template.Replace("__ASSEMBLY_VERSION__", $assemblyVersion).Replace("__INFORMATIONAL_VERSION__", $informationalVersion)
[System.IO.File]::WriteAllText($source, $compiledSource, (New-Object System.Text.UTF8Encoding($false)))

$icon = Join-Path $FlutterRoot "windows\runner\resources\app_icon.ico"
$cscArgs = @(
    "/nologo",
    "/target:winexe",
    "/platform:anycpu",
    "/optimize+",
    "/r:System.dll",
    "/r:System.Core.dll",
    "/r:System.IO.Compression.dll",
    "/r:System.IO.Compression.FileSystem.dll",
    "/r:System.Windows.Forms.dll",
    "/r:System.Drawing.dll",
    "/resource:$zipPath,PulseOps.Windows.zip",
    "/out:$installerPath",
    $source
)
if (Test-Path $icon) {
    $cscArgs = @("/win32icon:$icon") + $cscArgs
}

Write-Host "[package] Building single-file installer..."
& $csc $cscArgs
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $installerPath)) {
    Remove-Item $source -Force -ErrorAction SilentlyContinue
    throw "Installer compilation failed."
}
Remove-Item $source -Force -ErrorAction SilentlyContinue

$zipMb = [math]::Round((Get-Item $zipPath).Length / 1MB, 2)
$exeMb = [math]::Round((Get-Item $installerPath).Length / 1MB, 2)
Write-Host "  -> Portable ZIP: $zipPath ($zipMb MB)" -ForegroundColor Green
Write-Host "  -> Installer:    $installerPath ($exeMb MB) - v$informationalVersion" -ForegroundColor Green

if ($TestInstaller) {
    $testDir = Join-Path $env:TEMP ("pulseops-installer-test-" + [guid]::NewGuid().ToString("N"))
    try {
        Write-Host "[package] Testing installer extraction..."
        $proc = Start-Process -FilePath $installerPath -ArgumentList @("--extract-only", $testDir) -PassThru -Wait
        if ($proc.ExitCode -ne 0) {
            throw "Installer extraction returned exit code $($proc.ExitCode)."
        }
        $required = @(
            (Join-Path $testDir "PulseOps.exe"),
            (Join-Path $testDir "flutter_windows.dll"),
            (Join-Path $testDir "data\app.so")
        )
        foreach ($file in $required) {
            if (-not (Test-Path $file)) {
                throw "Installer test failed: missing $file"
            }
        }
        Write-Host "  -> Installer extraction verified" -ForegroundColor Green
    } finally {
        if (Test-Path $testDir) {
            Remove-Item $testDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
