@{
    # Samsung Galaxy Tab S11 (2026) Debloat Config
    # Format: .psd1 (PowerShell Data File)
    # Package list is sourced from the canonical Canta JSON preset below.
    # Note: com.samsung.android.fmm (Find My Mobile) is intentionally excluded.

    DeviceName = 'Samsung Galaxy Tab S11'
    PresetPath = '..\presets\Samsung_Galaxy_Tab_S11.json'

    # System Settings
    Settings = @{
        # Animation Scaling
        AnimationScaling = @{
            Window = 0.5
            Transition = 0.5
            Animator = 0.5
        }

        # Productivity/Adb
        AdbFunctions = @{
            WirelessAdb = $true
            UsbDebugging = $true
        }
    }
}
