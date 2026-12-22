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

. (Join-Path $PSScriptRoot "lib\SamsungGalaxyDebloat.Common.ps1")

Write-Host "--- Samsung Galaxy Debloat Tool ---" -ForegroundColor Cyan

# 1. Load config and optional Canta preset
try {
    $Resolved = Resolve-DebloatConfig -ConfigPath $ConfigPath
} catch {
    Write-Error $_
    exit 1
}

$Config = $Resolved.Config
$PresetFullPath = $Resolved.PresetFullPath

Write-Host "Loading configuration: $($Resolved.ConfigPath)"
Write-Host "Target Device: $($Config.DeviceName)" -ForegroundColor Green

$Packages = @()
if ($PresetFullPath) {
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

# 2. Check ADB connectivity
try {
    $HasDevice = Test-AdbConnection -DryRun:$DryRun
} catch {
    Write-Error $_
    exit 1
}

# 3. Canta preset mode (default when PresetPath exists and -DirectAdb is not set)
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

    Send-CantaPreset -PresetFullPath $PresetFullPath -DryRun:$DryRun
} else {
    # 4. Direct ADB package processing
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

# 5. Process Settings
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
