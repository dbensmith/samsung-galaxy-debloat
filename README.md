# Samsung Galaxy Debloat

Debloat presets, PowerShell runner, and device guides for Samsung Galaxy devices:

- [Galaxy S26 Ultra](docs/galaxy-s26-ultra.md) — Canta JSON preset (single source of truth), package rationale, and Do Not Touch exclusions for Android 17 / One UI 9.0
- [Galaxy Tab S11](docs/galaxy-tab-s11.md) — Canta JSON preset, package list, animation settings, and Find My Mobile exclusion
- [Galaxy Watch Ultra](docs/galaxy-watch-ultra.md) — Wireless ADB commands, package list, and animation settings

## Apply Changes

### Option 1: Bootstrap Shizuku + Canta (Recommended on Android 17)

Android 17 blocks `adb shell pm uninstall --user 0` on system apps (`Failure [only root can delete system app for a particular user]`). Canta uses Shizuku to run user-0 uninstalls through `IPackageManager.deletePackageAsUser()`.

1. Bootstrap the device with [`Initialize-SamsungGalaxyDebloat.ps1`](Initialize-SamsungGalaxyDebloat.ps1) (installs the latest [`thedjchi/Shizuku`](https://github.com/thedjchi/Shizuku) and [`samolego/Canta`](https://github.com/samolego/Canta) if missing, verifies Canta's SHA-256 checksum when `SHA256SUMS.txt` is published, and starts Shizuku).
2. Run [`Invoke-SamsungGalaxyDebloat.ps1`](Invoke-SamsungGalaxyDebloat.ps1). For configs with `PresetPath`, it verifies Shizuku and Canta are installed and Shizuku is running (failing with instructions to run `Initialize-SamsungGalaxyDebloat.ps1` if not), stages the preset JSON on `/sdcard/Download/` and the clipboard, and launches Canta.

```powershell
# 1. Bootstrap Shizuku + Canta on the device (skip reinstall if already present; pass -Force to reinstall)
.\Initialize-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Galaxy_S26_Ultra.psd1 -DryRun
.\Initialize-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Galaxy_S26_Ultra.psd1

# 2. Verify prerequisites, stage preset, and open Canta
.\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Galaxy_S26_Ultra.psd1
```

Canta does not expose a CLI or intent API to import or apply presets headlessly. After Canta opens, select **Presets** > **`+`** > **Import** > **Import from Clipboard**, review the matched packages, and apply.

Available presets:

- [`presets/Galaxy_S26_Ultra.json`](presets/Galaxy_S26_Ultra.json)
- [`presets/Samsung_Galaxy_Tab_S11.json`](presets/Samsung_Galaxy_Tab_S11.json)

### Option 2: Direct ADB or `rish`

1. Run `adb devices -l` to get `<serial>`, or set `ANDROID_SERIAL`.
2. Run the required command below. Inside `rish`, omit `adb -s <serial> shell`.

```bash
# Disable a system package for user 0 (works on Android 17)
adb -s <serial> shell pm disable-user --user 0 <package>

# Uninstall a package for user 0 (older Android versions; blocked for system apps on Android 17)
adb -s <serial> shell pm uninstall --user 0 <package>
```

### Option 3: PowerShell Runner (`-DirectAdb` Mode)

Run [`Invoke-SamsungGalaxyDebloat.ps1`](Invoke-SamsungGalaxyDebloat.ps1) with `-DirectAdb` to apply packages directly via ADB without requiring Shizuku or Canta. Always run `-DryRun` first.

For S26 Ultra and Tab S11, the `.psd1` configs load their package list directly from `presets/*.json` via `PresetPath` (single source of truth) and default to `-PackageAction Disable` for Android 17 compatibility. For Watch Ultra (Wear OS), packages remain in `configs/Samsung_Galaxy_Watch_Ultra.psd1` and direct ADB mode is used automatically.

Prerequisites:

- **ADB** in your `PATH`
- **Developer Options** with USB Debugging or Wireless Debugging enabled
- **PowerShell 5.1+** (uses `Import-PowerShellDataFile`)

```powershell
# Dry run (no Shizuku/Canta required)
.\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1 -DirectAdb -DryRun

# Apply (defaults to Disable for Canta presets; pass -PackageAction Uninstall on older Android)
.\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1 -DirectAdb
```

## Reverting Changes

```bash
# Re-enable a disabled package
adb -s <serial> shell pm enable <package>

# Restore a previously uninstalled package
adb -s <serial> shell cmd package install-existing <package>
```

## Repository Structure

```text
lib/       Shared PowerShell helper functions and constants
presets/   Canta JSON presets (single source of truth for S26 Ultra and Tab S11)
configs/   PowerShell .psd1 configs (reference PresetPath for S26U/Tab S11; Watch Ultra package list)
docs/      Device guides, package rationale, and Do Not Touch lists
```

## Contributing

Add device guides to `docs/`, Canta presets to `presets/`, and `.psd1` configs to `configs/`. Do not include personal information, carrier identifiers, device serial numbers, or IP addresses.
