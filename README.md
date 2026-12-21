# Samsung Galaxy Debloat

Debloat presets, PowerShell runner, and device guides for Samsung Galaxy devices:

- [Galaxy S26 Ultra](docs/galaxy-s26-ultra.md) — Canta JSON preset (single source of truth), package rationale, and Do Not Touch exclusions for Android 17 / One UI 9.0
- [Galaxy Tab S11](docs/galaxy-tab-s11.md) — Canta JSON preset, package list, animation settings, and Find My Mobile exclusion
- [Galaxy Watch Ultra](docs/galaxy-watch-ultra.md) — Wireless ADB commands, package list, and animation settings

## Apply Changes

### Option 1: Canta + Shizuku (Recommended on Android 17)

Android 17 blocks `adb shell pm uninstall --user 0` on system apps (`Failure [only root can delete system app for a particular user]`). Canta uses Shizuku to run user-0 uninstalls through `IPackageManager.deletePackageAsUser()`.

1. Start Shizuku on the device.
2. Copy the JSON file for your device from `presets/`.
3. Open **Canta**.
4. Select **Presets** > **`+`** > **Import** > **Import from Clipboard**.
5. Review matched packages and apply.

Available presets:

- [`presets/Galaxy_S26_Ultra.json`](presets/Galaxy_S26_Ultra.json)
- [`presets/Samsung_Galaxy_Tab_S11.json`](presets/Samsung_Galaxy_Tab_S11.json)

### Option 2: ADB or `rish`

1. Run `adb devices -l` to get `<serial>`, or set `ANDROID_SERIAL`.
2. Run the required command below. Inside `rish`, omit `adb -s <serial> shell`.

```bash
# Disable a system package for user 0 (works on Android 17)
adb -s <serial> shell pm disable-user --user 0 <package>

# Uninstall a package for user 0 (older Android versions; blocked for system apps on Android 17)
adb -s <serial> shell pm uninstall --user 0 <package>
```

### Option 3: PowerShell Runner (Legacy)

Run [`Invoke-SamsungGalaxyDebloat.ps1`](Invoke-SamsungGalaxyDebloat.ps1) with a `.psd1` file from `configs/`. Always run `-DryRun` first.

Prerequisites:

- **ADB** in your `PATH`
- **Developer Options** with USB Debugging or Wireless Debugging enabled
- **PowerShell 5.1+** (uses `Import-PowerShellDataFile`)

```powershell
# Dry run
.\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1 -DryRun

# Apply
.\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1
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
presets/   Canta JSON presets (canonical source for S26 Ultra)
configs/   PowerShell .psd1 configs (legacy runner; protected packages excluded)
docs/      Device guides, package rationale, and Do Not Touch lists
```

## Contributing

Add device guides to `docs/`, Canta presets to `presets/`, and `.psd1` configs to `configs/`. Do not include personal information, carrier identifiers, device serial numbers, or IP addresses.
