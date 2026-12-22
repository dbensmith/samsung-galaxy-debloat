<#
.SYNOPSIS
    Automates the debloating of Samsung Galaxy devices using Canta JSON presets or .psd1 configs.

.DESCRIPTION
    Connects to a Samsung Galaxy device (Phone, Tablet, or Watch) via ADB and either:
    - Installs thedjchi/Shizuku and samolego/Canta, starts Shizuku, stages the Canta JSON
      preset on-device and on the clipboard, and launches Canta (-SetupCanta).
    - Applies the package list directly via ADB (default mode).

    When a .psd1 config specifies PresetPath, packages are loaded from that Canta JSON
    file as the single source of truth. Canta does not expose a CLI or intent API to
    import or apply presets headlessly, so the final import and apply step in -SetupCanta
    mode is completed in the Canta UI.

.PARAMETER ConfigPath
    Path to the .psd1 configuration file for the device.

.PARAMETER SetupCanta
    Downloads and installs the latest thedjchi/Shizuku and samolego/Canta APKs,
    starts Shizuku via ADB, pushes the device preset JSON to /sdcard/Download/,
    copies the preset JSON to the clipboard, and launches Canta.

.PARAMETER PackageAction
    Action to use for packages loaded from a Canta JSON preset in direct ADB mode.
    Defaults to 'Disable' because Android 17 blocks pm uninstall --user 0 on system apps.

.PARAMETER DryRun
    Prints the actions and commands that would run without modifying the host or device.

.PARAMETER VerboseOutput
    Includes per-package justification lines when available.

.EXAMPLE
    .\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Galaxy_S26_Ultra.psd1 -SetupCanta -DryRun

.EXAMPLE
    .\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1 -DryRun
#>

Param(
    [Parameter(Mandatory = $true, HelpMessage = "Path to the .psd1 configuration file.")]
    [string]$ConfigPath,

    [switch]$SetupCanta,

    [ValidateSet("Disable", "Uninstall")]
    [string]$PackageAction = "Disable",

    [switch]$DryRun,

    [switch]$VerboseOutput
)

function Get-LatestGitHubRelease {
    param(
        [Parameter(Mandatory = $true)][string]$Repository
    )

    $Uri = "https://api.github.com/repos/$Repository/releases/latest"
    $Headers = @{
        "Accept"     = "application/vnd.github+json"
        "User-Agent" = "samsung-galaxy-debloat"
    }
    return Invoke-RestMethod -Uri $Uri -Headers $Headers
}

function Invoke-ShizukuCantaSetup {
    param(
        [string]$PresetFullPath,
        [switch]$DryRun
    )

    if (-not $PresetFullPath) {
        Write-Error "This configuration does not specify a PresetPath for Canta."
        return $false
    }

    Write-Host "`n--- Shizuku + Canta Setup ---" -ForegroundColor Yellow

    $Repos = @(
        @{ Label = "Shizuku (thedjchi)"; Repo = "thedjchi/Shizuku"; VerifySums = $false },
        @{ Label = "Canta (samolego)";   Repo = "samolego/Canta";   VerifySums = $true  }
    )

    $DownloadDir = Join-Path ([System.IO.Path]::GetTempPath()) "samsung-galaxy-debloat"
    $ResolvedApks = @()

    foreach ($Entry in $Repos) {
        Write-Host "Resolving latest release for $($Entry.Label) ($($Entry.Repo))..."
        try {
            $Release = Get-LatestGitHubRelease -Repository $Entry.Repo
        } catch {
            Write-Error "Failed to query latest release for $($Entry.Repo): $_"
            return $false
        }

        $ApkAsset = $Release.assets | Where-Object { $_.name -like "*.apk" } | Select-Object -First 1
        if (-not $ApkAsset) {
            Write-Error "No APK asset found in latest release ($($Release.tag_name)) of $($Entry.Repo)."
            return $false
        }

        $SumsAsset = $null
        if ($Entry.VerifySums) {
            $SumsAsset = $Release.assets | Where-Object { $_.name -eq "SHA256SUMS.txt" } | Select-Object -First 1
        }

        $ApkPath = Join-Path $DownloadDir "$($Release.tag_name)-$($ApkAsset.name)"
        Write-Host "   Release: $($Release.tag_name) -> $($ApkAsset.name)" -ForegroundColor Gray

        if ($DryRun) {
            Write-Host "   [DRY RUN] Download $($ApkAsset.browser_download_url) -> $ApkPath" -ForegroundColor DarkGray
            if ($SumsAsset) {
                Write-Host "   [DRY RUN] Verify SHA256 using $($SumsAsset.browser_download_url)" -ForegroundColor DarkGray
            }
            Write-Host "   [DRY RUN] adb install -r `"$ApkPath`"" -ForegroundColor DarkGray
            continue
        }

        if (-not (Test-Path $DownloadDir)) {
            New-Item -ItemType Directory -Path $DownloadDir -Force | Out-Null
        }

        try {
            Invoke-WebRequest -Uri $ApkAsset.browser_download_url -OutFile $ApkPath
        } catch {
            Write-Error "Failed to download $($ApkAsset.browser_download_url): $_"
            return $false
        }

        if ($SumsAsset) {
            $SumsPath = Join-Path $DownloadDir "$($Release.tag_name)-SHA256SUMS.txt"
            try {
                Invoke-WebRequest -Uri $SumsAsset.browser_download_url -OutFile $SumsPath
                $ExpectedLine = Get-Content $SumsPath | Where-Object { $_ -match "\s$([regex]::Escape($ApkAsset.name))$" } | Select-Object -First 1
                if ($ExpectedLine) {
                    $ExpectedHash = ($ExpectedLine -split "\s+")[0].ToUpperInvariant()
                    $ActualHash = (Get-FileHash -Path $ApkPath -Algorithm SHA256).Hash.ToUpperInvariant()
                    if ($ActualHash -ne $ExpectedHash) {
                        Write-Error "SHA256 mismatch for $($ApkAsset.name). Expected $ExpectedHash, got $ActualHash."
                        return $false
                    }
                    Write-Host "   SHA256 verified." -ForegroundColor Green
                } else {
                    Write-Warning "   No checksum entry found for $($ApkAsset.name) in SHA256SUMS.txt."
                }
            } catch {
                Write-Warning "   Could not verify SHA256 checksum: $_"
            }
        }

        $ResolvedApks += $ApkPath
    }

    if (-not $DryRun) {
        foreach ($ApkPath in $ResolvedApks) {
            Write-Host "Installing $(Split-Path $ApkPath -Leaf)..."
            $InstallOut = adb install -r $ApkPath 2>&1
            if ($LASTEXITCODE -ne 0 -or ($InstallOut -notmatch "Success")) {
                Write-Warning "   RESULT: $InstallOut"
            } else {
                Write-Host "   SUCCESS" -ForegroundColor Green
            }
        }
    }

    $ShizukuStartCmd = "sh /storage/emulated/0/Android/data/moe.shizuku.privileged.api/start.sh"
    Write-Host "Starting Shizuku..."
    if ($DryRun) {
        Write-Host "   [DRY RUN] adb shell $ShizukuStartCmd" -ForegroundColor DarkGray
    } else {
        $StartOut = adb shell $ShizukuStartCmd 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "   Could not start Shizuku automatically: $StartOut"
            Write-Warning "   Open Shizuku once (or start it via Wireless Debugging) and retry."
        } else {
            Write-Host "   Shizuku start command completed." -ForegroundColor Green
        }
    }

    $PresetFileName = Split-Path $PresetFullPath -Leaf
    $RemotePresetPath = "/sdcard/Download/$PresetFileName"
    Write-Host "Staging preset: $PresetFileName"
    if ($DryRun) {
        Write-Host "   [DRY RUN] adb push `"$PresetFullPath`" `"$RemotePresetPath`"" -ForegroundColor DarkGray
        Write-Host "   [DRY RUN] Copy preset JSON to clipboard" -ForegroundColor DarkGray
        Write-Host "   [DRY RUN] adb shell monkey -p io.github.samolego.canta -c android.intent.category.LAUNCHER 1" -ForegroundColor DarkGray
    } else {
        $PushOut = adb push $PresetFullPath $RemotePresetPath 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "   adb push failed: $PushOut"
        } else {
            Write-Host "   Pushed to $RemotePresetPath" -ForegroundColor Green
        }

        if (Get-Command "Set-Clipboard" -ErrorAction SilentlyContinue) {
            Get-Content -Path $PresetFullPath -Raw | Set-Clipboard
            Write-Host "   Preset JSON copied to clipboard." -ForegroundColor Green
        }

        adb shell monkey -p io.github.samolego.canta -c android.intent.category.LAUNCHER 1 | Out-Null
    }

    Write-Host "`nCanta does not expose a CLI or intent API to apply presets headlessly." -ForegroundColor Cyan
    Write-Host "In Canta, select: Presets > + > Import > Import from Clipboard, review packages, and apply." -ForegroundColor Cyan
    return $true
}

# 1. Validate Config File
if (-not (Test-Path $ConfigPath)) {
    Write-Error "Config file not found at: $ConfigPath"
    return
}

$ResolvedConfigPath = (Resolve-Path $ConfigPath).Path
$ConfigDir = Split-Path $ResolvedConfigPath -Parent

Write-Host "--- Samsung Galaxy Debloat Tool ---" -ForegroundColor Cyan
Write-Host "Loading configuration: $ResolvedConfigPath"

try {
    $Config = Import-PowerShellDataFile -Path $ResolvedConfigPath
} catch {
    Write-Error "Failed to parse .psd1 config: $_"
    return
}

Write-Host "Target Device: $($Config.DeviceName)" -ForegroundColor Green

# 2. Resolve Packages (Canta JSON preset takes precedence as single source of truth)
$PresetFullPath = $null
$Packages = @()

if ($Config.PresetPath) {
    $CandidatePreset = Join-Path $ConfigDir $Config.PresetPath
    if (-not (Test-Path $CandidatePreset)) {
        Write-Error "Preset file not found at: $CandidatePreset"
        return
    }
    $PresetFullPath = (Resolve-Path $CandidatePreset).Path
    Write-Host "Loading Canta preset: $PresetFullPath"

    try {
        $PresetData = Get-Content -Path $PresetFullPath -Raw | ConvertFrom-Json
    } catch {
        Write-Error "Failed to parse Canta JSON preset: $_"
        return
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
if (-not $HasAdb) {
    if ($DryRun) {
        Write-Warning "ADB command not found in PATH. Continuing in -DryRun mode."
    } else {
        Write-Error "ADB command not found. Please install Android Debug Bridge and add it to your PATH."
        return
    }
} else {
    $Devices = @(adb devices | Select-String -Pattern "\tdevice$")
    if ($Devices.Count -eq 0) {
        if ($DryRun) {
            Write-Warning "No devices connected via ADB. Continuing in -DryRun mode."
        } else {
            Write-Warning "No devices connected via ADB. Please connect your device and enable USB/Wireless Debugging."
            return
        }
    } else {
        Write-Host "Connected Devices Found: $($Devices.Count)"
    }
}

# 4. Run Shizuku + Canta setup mode or direct ADB package processing
if ($SetupCanta) {
    $Ok = Invoke-ShizukuCantaSetup -PresetFullPath $PresetFullPath -DryRun:$DryRun
    if (-not $Ok) {
        return
    }
} else {
    Write-Host "`n--- Processing Packages ---" -ForegroundColor Yellow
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
