<#
.SYNOPSIS
    Automates the debloating of Samsung Galaxy devices using .psd1 configuration files.

.DESCRIPTION
    This script connects to a Samsung Galaxy device (Phone, Watch, or Tablet) via ADB
    and applies a debloat configuration. It can uninstall or disable packages
    and configure system settings like animation scaling.

.PARAMETER ConfigPath
    The path to the .psd1 configuration file for the device.

.PARAMETER DryRun
    If set, the script will only output the commands that would be executed
    without actually running them.

.EXAMPLE
    .\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1 -DryRun
#>

Param(
    [Parameter(Mandatory = $true, HelpMessage = "Path to the .psd1 configuration file.")]
    [string]$ConfigPath,

    [switch]$DryRun,

    [switch]$VerboseOutput
)

# 1. Validate Config File
if (-not (Test-Path $ConfigPath)) {
    Write-Error "Config file not found at: $ConfigPath"
    return
}

Write-Host "--- Samsung Galaxy Debloat Tool ---" -ForegroundColor Cyan
Write-Host "Loading configuration: $ConfigPath"

try {
    # Use Import-PowerShellDataFile for safety and native PSD1 parsing
    $Config = Import-PowerShellDataFile -Path $ConfigPath
} catch {
    Write-Error "Failed to parse .psd1 config: $_"
    return
}

Write-Host "Target Device: $($Config.DeviceName)" -ForegroundColor Green

# 2. Check for ADB
if (-not (Get-Command "adb" -ErrorAction SilentlyContinue)) {
    Write-Error "ADB command not found. Please install Android Debug Bridge and add it to your PATH."
    return
}

# Check for connected devices
$Devices = adb devices | Select-String -Pattern "\tdevice$"
if ($Devices.Count -eq 0) {
    Write-Warning "No devices connected via ADB. Please connect your device and enable USB/Wireless Debugging."
    return
}
Write-Host "Connected Devices Found: $($Devices.Count)"

# 3. Process Packages
Write-Host "`n--- Processing Packages ---" -ForegroundColor Yellow
foreach ($Pkg in $Config.Packages) {
    $ActionStr = ""
    $AdbArgs = @()

    if ($Pkg.Action -eq "Uninstall") {
        $ActionStr = "Uninstalling"
        $AdbArgs = @("shell", "pm", "uninstall", "--user", "0", $Pkg.Name)
    } elseif ($Pkg.Action -eq "Disable") {
        $ActionStr = "Disabling"
        $AdbArgs = @("shell", "pm", "disable-user", "--user", "0", $Pkg.Name)
    } else {
        Write-Warning "Unknown action '$($Pkg.Action)' for package $($Pkg.Name). Skipping."
        continue
    }

    Write-Host "${ActionStr}: $($Pkg.Name)"
    if ($VerboseOutput -or $true) {
        Write-Host "   Justification: $($Pkg.Justification)" -ForegroundColor Gray
    }

    if ($DryRun) {
        Write-Host "   [DRY RUN] adb $($AdbArgs -join ' ')" -ForegroundColor DarkGray
    } else {
        try {
            $Result = adb @AdbArgs 2>&1
            if ($Result -match "Success") {
                Write-Host "   SUCCESS" -ForegroundColor Green
            } else {
                Write-Warning "   RESULT: $Result"
            }
        } catch {
            Write-Error "   ERROR executing ADB: $_"
        }
    }
}

# 4. Process Settings
if ($Config.Settings) {
    Write-Host "`n--- Processing Settings ---" -ForegroundColor Yellow

    # Animation Scaling
    if ($Config.Settings.AnimationScaling) {
        $Scales = $Config.Settings.AnimationScaling
        $ScaleKeys = @{
            "window_animation_scale" = $Scales.Window
            "transition_animation_scale" = $Scales.Transition
            "animator_duration_scale" = $Scales.Animator
        }

        foreach ($Key in $ScaleKeys.Keys) {
            $Val = $ScaleKeys[$Key]
            if ($null -ne $Val) {
                Write-Host "Setting $Key to $Val"
                if ($DryRun) {
                    Write-Host "   [DRY RUN] adb shell settings put global $Key $Val" -ForegroundColor DarkGray
                } else {
                    adb shell settings put global $Key $Val
                }
            }
        }
    }

    # ADB Functions
    if ($Config.Settings.AdbFunctions) {
        $AdbFuncs = $Config.Settings.AdbFunctions
        if ($null -ne $AdbFuncs.UsbDebugging) {
            $Val = if ($AdbFuncs.UsbDebugging) { "1" } else { "0" }
            Write-Host "Setting adb_enabled to $Val"
            if ($DryRun) {
                Write-Host "   [DRY RUN] adb shell settings put global adb_enabled $Val" -ForegroundColor DarkGray
            } else {
                adb shell settings put global adb_enabled $Val
            }
        }
    }
}

Write-Host "`n--- Execution Finished ---" -ForegroundColor Cyan
if ($DryRun) {
    Write-Host "Dry run completed. No changes were applied." -ForegroundColor Magenta
}
