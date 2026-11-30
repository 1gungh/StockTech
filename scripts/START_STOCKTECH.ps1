<#
.SYNOPSIS
    StockTech Local Development Launcher (Windows + FastAPI + PostgreSQL + Android/Flutter)
.DESCRIPTION
    Checks Python, Flutter, Android SDK/ADB, PostgreSQL, backend/.env, and port 8000,
    starts FastAPI, waits for /api/v1/health, configures ADB reverse for USB Android devices,
    and launches Flutter. Fails loudly if any required dependency is missing.
#>

[CmdletBinding()]
param(
    [int]$Port = 8000,
    [string]$DeviceId = "",
    [switch]$SkipFlutter
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$BackendDir = Join-Path $RepoRoot "backend"
$VenvPython = Join-Path $BackendDir ".venv\Scripts\python.exe"
$EnvFile = Join-Path $BackendDir ".env"

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "  [WARN] $msg" -ForegroundColor Yellow }
function Write-Fail($msg) { Write-Host "  [FAIL] $msg" -ForegroundColor Red; exit 1 }

Write-Step "1. Checking Python & Backend Virtual Environment"
if (Test-Path $VenvPython) {
    $pyVer = & $VenvPython --version 2>&1
    Write-Ok "Backend venv Python: $pyVer"
} elseif (Get-Command python -ErrorAction SilentlyContinue) {
    $VenvPython = (Get-Command python).Source
    Write-Warn "backend\.venv not found; falling back to system Python: $VenvPython"
} else {
    Write-Fail "Python not found. Install Python 3.12+ and create backend\.venv."
}

Write-Step "2. Checking Flutter SDK"
$FlutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
if (-not $FlutterCmd -and (Test-Path "$env:USERPROFILE\flutter\bin\flutter.bat")) {
    $FlutterExe = "$env:USERPROFILE\flutter\bin\flutter.bat"
} elseif ($FlutterCmd) {
    $FlutterExe = $FlutterCmd.Source
} else {
    Write-Fail "Flutter SDK not found in PATH or $env:USERPROFILE\flutter\bin."
}
Write-Ok "Flutter: $FlutterExe"

Write-Step "3. Checking Android SDK & ADB"
$AdbCmd = Get-Command adb -ErrorAction SilentlyContinue
if (-not $AdbCmd -and $env:ANDROID_HOME -and (Test-Path "$env:ANDROID_HOME\platform-tools\adb.exe")) {
    $AdbExe = "$env:ANDROID_HOME\platform-tools\adb.exe"
} elseif (-not $AdbCmd -and (Test-Path "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe")) {
    $AdbExe = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
} elseif ($AdbCmd) {
    $AdbExe = $AdbCmd.Source
} else {
    Write-Warn "ADB not found. USB Android reverse port-forwarding will be skipped."
    $AdbExe = $null
}
if ($AdbExe) { Write-Ok "ADB: $AdbExe" }

Write-Step "4. Checking backend/.env & Required Environment Variables"
if (-not (Test-Path $EnvFile)) {
    Write-Fail "backend\.env is missing! Copy backend\.env.example to backend\.env and configure DATABASE_URL & JWT_SECRET_KEY."
}
$envLines = Get-Content $EnvFile | Where-Object { $_ -and -not $_.TrimStart().StartsWith("#") }
$envMap = @{}
foreach ($line in $envLines) {
    $parts = $line -split "=", 2
    if ($parts.Length -eq 2) { $envMap[$parts[0].Trim()] = $parts[1].Trim() }
}
foreach ($req in @("DATABASE_URL", "JWT_SECRET_KEY")) {
    if (-not $envMap.ContainsKey($req) -or [string]::IsNullOrWhiteSpace($envMap[$req])) {
        Write-Fail "Required variable '$req' is missing or empty in backend\.env."
    }
}
Write-Ok "Required backend/.env variables present."
if (-not $envMap.ContainsKey("GROQ_API_KEY") -or [string]::IsNullOrWhiteSpace($envMap["GROQ_API_KEY"])) {
    Write-Warn "GROQ_API_KEY is empty in backend\.env — AI narrative explanations will use fallback messages."
}

Write-Step "5. Checking PostgreSQL Connectivity (localhost:5432)"
$pgOpen = Test-NetConnection -ComputerName "127.0.0.1" -Port 5432 -InformationLevel Quiet -WarningAction SilentlyContinue
if (-not $pgOpen) {
    Write-Fail "PostgreSQL is not reachable on 127.0.0.1:5432. Start PostgreSQL or run 'docker compose up -d' in backend/."
}
Write-Ok "PostgreSQL reachable on 127.0.0.1:5432"

Write-Step "6. Checking Port $Port Availability & Starting FastAPI"
$portInUse = Test-NetConnection -ComputerName "127.0.0.1" -Port $Port -InformationLevel Quiet -WarningAction SilentlyContinue
$BackendProcess = $null
if ($portInUse) {
    Write-Warn "Port $Port is already listening — checking if StockTech API is already healthy..."
} else {
    $BackendProcess = Start-Process -FilePath $VenvPython `
        -ArgumentList "-m", "uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "$Port" `
        -WorkingDirectory $BackendDir `
        -PassThru
    Write-Ok "Started FastAPI (PID $($BackendProcess.Id)) on port $Port"
}

Write-Step "7. Waiting for Backend Health Endpoint (/api/v1/health)"
$healthUrl = "http://127.0.0.1:$Port/api/v1/health"
$healthy = $false
for ($i = 0; $i -lt 30; $i++) {
    try {
        $resp = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 2
        if ($resp) { $healthy = $true; break }
    } catch {
        Start-Sleep -Seconds 1
    }
}
if (-not $healthy) {
    if ($BackendProcess) { Stop-Process -Id $BackendProcess.Id -Force -ErrorAction SilentlyContinue }
    Write-Fail "Backend did not become healthy at $healthUrl within 30 seconds."
}
Write-Ok "Backend healthy at $healthUrl"

if ($AdbExe) {
    Write-Step "8. Checking Attached Android Devices & Configuring ADB Reverse"
    $adbOut = & $AdbExe devices | Select-String "\tdevice$"
    if ($adbOut) {
        $targetDev = if ($DeviceId) { $DeviceId } else { ($adbOut[0].ToString() -split "\t")[0].Trim() }
        & $AdbExe -s $targetDev reverse "tcp:$Port" "tcp:$Port"
        Write-Ok "ADB reverse configured for $targetDev (tcp:$Port -> tcp:$Port)"
        if (-not $DeviceId) { $DeviceId = $targetDev }
    } else {
        Write-Warn "No physical/emulated Android device attached via ADB."
    }
}

if ($SkipFlutter) {
    Write-Ok "SkipFlutter set — backend is running. Press Ctrl+C to stop."
    exit 0
}

Write-Step "9. Launching Flutter Application"
Push-Location $RepoRoot
try {
    $flutterArgs = @("run")
    if ($DeviceId) {
        $flutterArgs += @("-d", $DeviceId)
        # For USB ADB reverse, physical Android reaches localhost via 127.0.0.1
        if ($DeviceId -notlike "emulator-*") {
            $flutterArgs += "--dart-define=API_BASE_URL=http://127.0.0.1:$Port/api/v1"
        }
    }
    if ($envMap.ContainsKey("GOOGLE_WEB_CLIENT_ID") -and -not [string]::IsNullOrWhiteSpace($envMap["GOOGLE_WEB_CLIENT_ID"])) {
        $flutterArgs += "--dart-define=GOOGLE_WEB_CLIENT_ID=$($envMap['GOOGLE_WEB_CLIENT_ID'])"
    }
    & $FlutterExe @flutterArgs
} finally {
    Pop-Location
}
