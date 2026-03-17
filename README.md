# Samsung Galaxy Debloat Tool (2026 Edition)

A PowerShell-based tool to debloat Samsung Galaxy devices (S26 Ultra, Galaxy Watch Ultra, Tab S11) using native PowerShell data files (.psd1) for configuration.

## Features
- **Native PowerShell Configs**: Uses .psd1 files that support inline and block comments for documenting justifications for removal.
- **Multi-Device Support**: Pre-configured for Galaxy S26 Ultra, Watch Ultra, and Tab S11.
- **ADB Integration**: Uses ADB (Android Debug Bridge) to uninstall/disable system packages and configure global settings.
- **Dry Run Support**: Safety first. Test your configurations before applying them.

## Prerequisites
1.  **ADB Installed**: Ensure `adb` is in your PATH.
2.  **Developer Options**: Enable "USB Debugging" (or "Wireless Debugging") on your Samsung device.
3.  **PowerShell 5.1+**: Uses `Import-PowerShellDataFile` for secure parsing.

## Usage

### 1. View Available Configs
Browse the `configs/` directory to see the available device profiles.

### 2. Run a Dry Run
Always run a dry run first to see what packages will be removed and what settings will be changed.
```powershell
.\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Galaxy_S26_Ultra.psd1 -DryRun
```

### 3. Apply Changes
Once verified, run without the `-DryRun` switch.
```powershell
.\Invoke-SamsungGalaxyDebloat.ps1 -ConfigPath .\configs\Galaxy_S26_Ultra.psd1
```

## Configuration Format
Configurations are written as PowerShell hashtables in `.psd1` files. This allows you to include comments to explain *why* a package is being removed.

Example:
```powershell
@{
    DeviceName = 'Galaxy S26 Ultra'
    Packages = @(
        @{
            Name = 'com.facebook.system'
            Action = 'Uninstall'
            # Justification: Privacy and battery concerns
            Justification = 'Privacy and battery concerns'
        }
    )
}
```

## Reverting Changes
If you accidentally remove a package, you can reinstall it using ADB:
```powershell
adb shell pm install-existing <package_name>
```

## Contributing
New device configurations are welcome! Please add them to the `configs/` directory as `.psd1` files.
