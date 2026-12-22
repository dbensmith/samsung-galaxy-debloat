<#
.SYNOPSIS
    Bootstraps a Samsung Galaxy device with Shizuku (thedjchi) and Canta.

.DESCRIPTION
    Connects to a Samsung Galaxy device via ADB and ensures thedjchi/Shizuku
    (moe.shizuku.privileged.api) and samolego/Canta (io.github.samolego.canta)
    are installed and that Shizuku is started. Optionally stages a Canta JSON
    preset when -ConfigPath or -PresetPath is supplied.

    Canta does not expose a CLI or intent API to import or apply presets
    headlessly, so the final preset import and apply step happens in the Canta UI.

.PARAMETER ConfigPath
    Optional path to a .psd1 config file containing PresetPath.

.PARAMETER PresetPath
    Optional direct path to a Canta JSON preset file to stage on the device.

.PARAMETER Force
    Re-downloads and reinstalls Shizuku and Canta even if already installed.

.PARAMETER DryRun
    Prints the actions and commands that would run without modifying the host or device.

.EXAMPLE
    .\Initialize-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Galaxy_S26_Ultra.psd1 -DryRun

.EXAMPLE
    .\Initialize-SamsungGalaxyDebloat.ps1
#>

Param(
    [string]$ConfigPath,

    [string]$PresetPath,

    [switch]$Force,

    [switch]$DryRun
)

. (Join-Path $PSScriptRoot "lib\SamsungGalaxyDebloat.Common.ps1")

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

Write-Host "--- Samsung Galaxy Debloat Bootstrap ---" -ForegroundColor Cyan

# 1. Resolve optional config/preset path
try {
    $Resolved = Resolve-DebloatConfig -ConfigPath $ConfigPath -PresetPath $PresetPath
} catch {
    Write-Error $_
    exit 1
}

# 2. Check ADB connectivity
try {
    $HasDevice = Test-AdbConnection -DryRun:$DryRun
} catch {
    Write-Error $_
    exit 1
}

# 3. Ensure Shizuku and Canta are installed
$Apps = @(
    @{ Label = "Shizuku (thedjchi)"; Repo = "thedjchi/Shizuku"; Package = $ShizukuPackage; VerifySums = $false },
    @{ Label = "Canta (samolego)";   Repo = "samolego/Canta";   Package = $CantaPackage;   VerifySums = $true  }
)

$DownloadDir = Join-Path ([System.IO.Path]::GetTempPath()) "samsung-galaxy-debloat"

Write-Host "`n--- Checking & Installing Apps ---" -ForegroundColor Yellow
foreach ($App in $Apps) {
    $Installed = $HasDevice -and (-not $Force) -and (Test-AndroidPackageInstalled -PackageName $App.Package)
    if ($Installed) {
        Write-Host "$($App.Label) ($($App.Package)): already installed." -ForegroundColor Green
        continue
    }

    Write-Host "Resolving latest release for $($App.Label) ($($App.Repo))..."
    try {
        $Release = Get-LatestGitHubRelease -Repository $App.Repo
    } catch {
        Write-Error "Failed to query latest release for $($App.Repo): $_"
        exit 1
    }

    $ApkAsset = $Release.assets | Where-Object { $_.name -like "*.apk" } | Select-Object -First 1
    if (-not $ApkAsset) {
        Write-Error "No APK asset found in latest release ($($Release.tag_name)) of $($App.Repo)."
        exit 1
    }

    $SumsAsset = if ($App.VerifySums) {
        $Release.assets | Where-Object { $_.name -eq "SHA256SUMS.txt" } | Select-Object -First 1
    } else {
        $null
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
        exit 1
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
                    exit 1
                }
                Write-Host "   SHA256 verified." -ForegroundColor Green
            } else {
                Write-Warning "   No checksum entry found for $($ApkAsset.name) in SHA256SUMS.txt."
            }
        } catch {
            Write-Warning "   Could not verify SHA256 checksum: $_"
        }
    }

    Write-Host "Installing $($ApkAsset.name)..."
    $InstallOut = adb install -r $ApkPath 2>&1
    if ($LASTEXITCODE -ne 0 -or ($InstallOut -notmatch "Success")) {
        Write-Error "Failed to install $($ApkAsset.name): $InstallOut"
        exit 1
    }
    Write-Host "   SUCCESS" -ForegroundColor Green
}

# 4. Ensure Shizuku is running
Write-Host "`n--- Starting Shizuku ---" -ForegroundColor Yellow
if ($DryRun) {
    Write-Host "   [DRY RUN] adb shell $ShizukuStart" -ForegroundColor DarkGray
} elseif (Test-ShizukuRunning) {
    Write-Host "Shizuku server is already running." -ForegroundColor Green
} else {
    $StartOut = adb shell $ShizukuStart 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Could not start Shizuku automatically: $StartOut"
        Write-Warning "Open Shizuku once (or start it via Wireless Debugging) and rerun this script."
    } else {
        Write-Host "Shizuku start command completed." -ForegroundColor Green
    }
}

# 5. Stage optional preset and launch Canta
if ($Resolved.PresetFullPath) {
    Send-CantaPreset -PresetFullPath $Resolved.PresetFullPath -DryRun:$DryRun
}

Write-Host "`n--- Bootstrap Finished ---" -ForegroundColor Cyan
if ($DryRun) {
    Write-Host "Dry run completed. No changes were applied." -ForegroundColor Magenta
}
