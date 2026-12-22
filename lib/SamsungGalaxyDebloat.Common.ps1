# Shared constants and helper functions for Samsung Galaxy debloat scripts.

$ShizukuPackage = "moe.shizuku.privileged.api"
$CantaPackage   = "io.github.samolego.canta"
$ShizukuStart   = "sh /storage/emulated/0/Android/data/$ShizukuPackage/start.sh"

function Test-AndroidPackageInstalled {
    param(
        [Parameter(Mandatory = $true)][string]$PackageName
    )

    $Out = adb shell pm path $PackageName 2>$null
    return ($LASTEXITCODE -eq 0 -and ($Out -match "^package:"))
}

function Test-ShizukuRunning {
    $Out = adb shell pidof shizuku_server 2>$null
    return ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace("$Out"))
}

function Test-AdbConnection {
    param(
        [switch]$DryRun
    )

    if (-not (Get-Command "adb" -ErrorAction SilentlyContinue)) {
        if ($DryRun) {
            Write-Warning "ADB command not found in PATH. Continuing in -DryRun mode."
            return $false
        }
        throw "ADB command not found. Please install Android Debug Bridge and add it to your PATH."
    }

    $Devices = @(adb devices | Select-String -Pattern "\tdevice$")
    if ($Devices.Count -eq 0) {
        if ($DryRun) {
            Write-Warning "No devices connected via ADB. Continuing in -DryRun mode."
            return $false
        }
        throw "No devices connected via ADB. Connect your device and enable USB/Wireless Debugging."
    }

    Write-Host "Connected Devices Found: $($Devices.Count)"
    return $true
}

function Resolve-DebloatConfig {
    param(
        [string]$ConfigPath,
        [string]$PresetPath
    )

    $ResolvedConfigPath = $null
    $Config = $null
    $PresetFullPath = $null

    if ($ConfigPath) {
        if (-not (Test-Path $ConfigPath)) {
            throw "Config file not found at: $ConfigPath"
        }
        $ResolvedConfigPath = (Resolve-Path $ConfigPath).Path
        try {
            $Config = Import-PowerShellDataFile -Path $ResolvedConfigPath
        } catch {
            throw "Failed to parse .psd1 config: $_"
        }
    }

    if ($PresetPath) {
        if (-not (Test-Path $PresetPath)) {
            throw "Preset file not found at: $PresetPath"
        }
        $PresetFullPath = (Resolve-Path $PresetPath).Path
    } elseif ($Config -and $Config.PresetPath) {
        $Candidate = Join-Path (Split-Path $ResolvedConfigPath -Parent) $Config.PresetPath
        if (-not (Test-Path $Candidate)) {
            throw "Preset file not found at: $Candidate"
        }
        $PresetFullPath = (Resolve-Path $Candidate).Path
    }

    return [pscustomobject]@{
        ConfigPath     = $ResolvedConfigPath
        Config         = $Config
        PresetFullPath = $PresetFullPath
    }
}

function Send-CantaPreset {
    param(
        [Parameter(Mandatory = $true)][string]$PresetFullPath,
        [switch]$DryRun
    )

    $PresetFileName = Split-Path $PresetFullPath -Leaf
    $RemotePresetPath = "/sdcard/Download/$PresetFileName"

    Write-Host "`n--- Staging Canta Preset ---" -ForegroundColor Yellow
    Write-Host "Preset: $PresetFullPath"

    if ($DryRun) {
        Write-Host "   [DRY RUN] adb push `"$PresetFullPath`" `"$RemotePresetPath`"" -ForegroundColor DarkGray
        Write-Host "   [DRY RUN] Copy preset JSON to clipboard" -ForegroundColor DarkGray
        Write-Host "   [DRY RUN] adb shell monkey -p $CantaPackage -c android.intent.category.LAUNCHER 1" -ForegroundColor DarkGray
    } else {
        $PushOut = adb push $PresetFullPath $RemotePresetPath 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "adb push failed: $PushOut"
        } else {
            Write-Host "   Pushed to $RemotePresetPath" -ForegroundColor Green
        }

        if (Get-Command "Set-Clipboard" -ErrorAction SilentlyContinue) {
            Get-Content -Path $PresetFullPath -Raw | Set-Clipboard
            Write-Host "   Preset JSON copied to clipboard." -ForegroundColor Green
        }

        adb shell monkey -p $CantaPackage -c android.intent.category.LAUNCHER 1 | Out-Null
    }

    Write-Host "`nCanta does not expose a CLI or intent API to apply presets headlessly." -ForegroundColor Cyan
    Write-Host "In Canta, select: Presets > + > Import > Import from Clipboard, review packages, and apply." -ForegroundColor Cyan
}
