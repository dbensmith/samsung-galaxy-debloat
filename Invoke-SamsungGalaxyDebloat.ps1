<#
.SYNOPSIS
    Applies a Samsung Galaxy debloat preset or .psd1 config via Canta or ADB.

.DESCRIPTION
    Connects to a Samsung Galaxy device (Phone, Tablet, or Watch) via ADB and applies
    a debloat configuration.

    - When a .psd1 config specifies PresetPath (S26 Ultra, Tab S11), the package list
      is loaded from that Canta JSON preset as the single source of truth. By default,
      this script verifies that Shizuku (moe.shizuku.privileged.api) and Canta
      (io.github.samolego.canta) are installed and that Shizuku is running, failing
      with instructions to run Initialize-SamsungGalaxyDebloat.ps1 if anything is
      missing. Once verified, it stages the preset on-device, copies it to the
      clipboard, and launches Canta.
    - When -DirectAdb is specified (or when the config has no PresetPath, such as
      Watch Ultra), packages are applied directly via ADB without requiring Shizuku
      or Canta.

.PARAMETER ConfigPath
    Path to the .psd1 configuration file for the device.

.PARAMETER DirectAdb
    Applies packages from a Canta JSON preset directly over ADB instead of staging
    the preset for Canta. Does not require Shizuku or Canta.

.PARAMETER PackageAction
    Action to use for packages loaded from a Canta JSON preset in -DirectAdb mode.
    Defaults to 'Disable' because Android 17 blocks pm uninstall --user 0 on system apps.

.PARAMETER DryRun
    Prints the actions and commands that would run without modifying the host or device.

.PARAMETER VerboseOutput
    Includes per-package justification lines when available.

.EXAMPLE
    .\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Galaxy_S26_Ultra.psd1 -DryRun

.EXAMPLE
    .\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1 -DirectAdb -DryRun
#>

Param(
    [Parameter(Mandatory = $true, HelpMessage = "Path to the .psd1 configuration file.")]
    [string]$ConfigPath,

    [switch]$DirectAdb,

    [ValidateSet("Disable", "Uninstall")]
    [string]$PackageAction = "Disable",

    [switch]$DryRun,

    [switch]$VerboseOutput
)

$ShizukuPackage = "moe.shizuku.privileged.api"
$CantaPackage   = "io.github.samolego.canta"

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

# 1. Validate Config File
if (-not (Test-Path $ConfigPath)) {
    Write-Error "Config file not found at: $ConfigPath"
    exit 1
}

$ResolvedConfigPath = (Resolve-Path $ConfigPath).Path
$ConfigDir = Split-Path $ResolvedConfigPath -Parent

Write-Host "--- Samsung Galaxy Debloat Tool ---" -ForegroundColor Cyan
Write-Host "Loading configuration: $ResolvedConfigPath"

try {
    $Config = Import-PowerShellDataFile -Path $ResolvedConfigPath
} catch {
    Write-Error "Failed to parse .psd1 config: $_"
    exit 1
}

Write-Host "Target Device: $($Config.DeviceName)" -ForegroundColor Green

# 2. Resolve Packages (Canta JSON preset takes precedence as single source of truth)
$PresetFullPath = $null
$Packages = @()

if ($Config.PresetPath) {
    $CandidatePreset = Join-Path $ConfigDir $Config.PresetPath
    if (-not (Test-Path $CandidatePreset)) {
        Write-Error "Preset file not found at: $CandidatePreset"
        exit 1
    }
    $PresetFullPath = (Resolve-Path $CandidatePreset).Path
    Write-Host "Loading Canta preset: $PresetFullPath"

    try {
        $PresetData = Get-Content -Path $PresetFullPath -Raw | ConvertFrom-Json
    } catch {
        Write-Error "Failed to parse Canta JSON preset: $_"
        exit 1
    }

    foreach ($App in $PresetData.apps) {
        if ($App.packageName) {
            $Packages += @{
                Name          = $App.packageName
                Action        = $PackageAction
                Justification = "From Canta preset '$($PresetData.name)'"
            }
        }
    }
} elseif ($Config.Packages) {
    $Packages = $Config.Packages
}

Write-Host "Packages loaded: $($Packages.Count)"

# 3. Check for ADB
$HasAdb = [bool](Get-Command "adb" -ErrorAction SilentlyContinue)
$HasDevice = $false
if (-not $HasAdb) {
    if ($DryRun) {
        Write-Warning "ADB command not found in PATH. Continuing in -DryRun mode."
    } else {
        Write-Error "ADB command not found. Please install Android Debug Bridge and add it to your PATH."
        exit 1
    }
} else {
    $Devices = @(adb devices | Select-String -Pattern "\tdevice$")
    if ($Devices.Count -eq 0) {
        if ($DryRun) {
            Write-Warning "No devices connected via ADB. Continuing in -DryRun mode."
        } else {
            Write-Error "No devices connected via ADB. Connect your device and enable USB/Wireless Debugging."
            exit 1
        }
    } else {
        $HasDevice = $true
        Write-Host "Connected Devices Found: $($Devices.Count)"
    }
}

# 4. Canta Preset Mode (default when PresetPath exists and -DirectAdb is not set)
if ($PresetFullPath -and -not $DirectAdb) {
    Write-Host "`n--- Checking Shizuku & Canta Prerequisites ---" -ForegroundColor Yellow
    if ($DryRun) {
        Write-Host "   [DRY RUN] Verify installed: $ShizukuPackage" -ForegroundColor DarkGray
        Write-Host "   [DRY RUN] Verify installed: $CantaPackage" -ForegroundColor DarkGray
        Write-Host "   [DRY RUN] Verify running: shizuku_server" -ForegroundColor DarkGray
    } elseif ($HasDevice) {
        $Missing = @()
        if (-not (Test-AndroidPackageInstalled -PackageName $ShizukuPackage)) {
            $Missing += "Shizuku ($ShizukuPackage) is not installed."
        }
        if (-not (Test-AndroidPackageInstalled -PackageName $CantaPackage)) {
            $Missing += "Canta ($CantaPackage) is not installed."
        }
        if (-not (Test-ShizukuRunning)) {
            $Missing += "Shizuku server (shizuku_server) is not running."
        }

        if ($Missing.Count -gt 0) {
            foreach ($Issue in $Missing) {
                Write-Host "   MISSING: $Issue" -ForegroundColor Red
            }
            Write-Error "Device is missing required Shizuku/Canta prerequisites. Run: .\Initialize-SamsungGalaxyDebloat.ps1 -ConfigPath `"$ConfigPath`""
            exit 1
        }

        Write-Host "Shizuku and Canta are installed, and Shizuku is running." -ForegroundColor Green
    }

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
} else {
    # 5. Direct ADB Package Processing
    Write-Host "`n--- Processing Packages (Direct ADB) ---" -ForegroundColor Yellow
    foreach ($Pkg in $Packages) {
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
        if ($VerboseOutput -and $Pkg.Justification) {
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
}

# 6. Process Settings
if ($Config.Settings) {
    Write-Host "`n--- Processing Settings ---" -ForegroundColor Yellow

    if ($Config.Settings.AnimationScaling) {
        $Scales = $Config.Settings.AnimationScaling
        $ScaleKeys = @{
            "window_animation_scale"     = $Scales.Window
            "transition_animation_scale" = $Scales.Transition
            "animator_duration_scale"    = $Scales.Animator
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
