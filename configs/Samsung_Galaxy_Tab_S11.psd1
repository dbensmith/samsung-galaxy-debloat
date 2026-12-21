@{
    # Samsung Galaxy Tab S11 (2026) Debloat Config
    # Format: .psd1 (PowerShell Data File)
    # Native support for comments and hashtables.

    DeviceName = 'Samsung Galaxy Tab S11'

    # Packages to Disable or Uninstall
    # Focus: Productivity optimization and removing "Galaxy Picks" partner bloat.
    Packages = @(
        # New 2026 Partner Bloatware (Galaxy Picks)
        @{
            Name = 'com.celsys.clipstudiopaint.googleplay'
            Action = 'Uninstall'
            Justification = 'Clip Studio Paint is not used.'
        }
        @{
            Name = 'com.goodnotes.android'
            Action = 'Uninstall'
            Justification = 'Goodnotes is not used.'
        }
        @{
            Name = 'com.luma_touch.lumafusion'
            Action = 'Uninstall'
            Justification = 'LumaFusion is not used.'
        }
        @{
            Name = 'notion.id'
            Action = 'Uninstall'
            Justification = 'Notion is not used.'
        }

        # Samsung Free / Social
        # Excluded: com.samsung.android.fmm is Find My Mobile (lost-device tracking),
        # not Samsung Free / TV Plus integration. See docs/galaxy-tab-s11.md.
        # @{
        #     Name = 'com.samsung.android.fmm'
        #     Action = 'Disable'
        #     Justification = 'Samsung Free / TV Plus integration.'
        # }
        @{
            Name = 'com.facebook.services'
            Action = 'Uninstall'
            Justification = 'Facebook services are privacy concerns.'
        }
        @{
            Name = 'com.facebook.system'
            Action = 'Uninstall'
            Justification = 'Facebook system app installer.'
        }

        # AR Features
        @{
            Name = 'com.samsung.android.arzone'
            Action = 'Uninstall'
            Justification = 'AR Zone is considered bloat on a tablet.'
        }
        @{
            Name = 'com.samsung.android.aremoji'
            Action = 'Uninstall'
            Justification = 'AR Emoji is not used.'
        }
    )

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
