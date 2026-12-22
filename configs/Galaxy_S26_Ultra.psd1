@{
    # Samsung Galaxy S26 Ultra (2026) Debloat Config
    # Format: .psd1 (PowerShell Data File)
    # Package list is sourced from the canonical Canta JSON preset below.

    DeviceName = 'Samsung Galaxy S26 Ultra'
    PresetPath = '..\presets\Galaxy_S26_Ultra.json'

    # System Settings
    Settings = @{
        # Animation Scaling (0.5 is usually preferred for faster feel)
        AnimationScaling = @{
            Window = 0.5
            Transition = 0.5
            Animator = 0.5
        }

        # ADB Functions
        AdbFunctions = @{
            WirelessAdb = $true
            UsbDebugging = $true
        }
    }
}
