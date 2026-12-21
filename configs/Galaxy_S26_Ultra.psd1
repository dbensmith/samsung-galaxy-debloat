@{
    # Samsung Galaxy S26 Ultra (2026) Debloat Config
    # Format: .psd1 (PowerShell Data File)
    # Native support for comments and hashtables.

    DeviceName = 'Samsung Galaxy S26 Ultra'

    # Packages to Disable or Uninstall
    # Action: 'Disable' or 'Uninstall'
    Packages = @(
        # Meta (Facebook/Instagram)
        @{
            Name = 'com.facebook.katana'
            Action = 'Uninstall'
            Justification = 'Facebook App is not used and invasive.'
        }
        @{
            Name = 'com.facebook.system'
            Action = 'Uninstall'
            Justification = 'Meta background services.'
        }
        @{
            Name = 'com.facebook.appmanager'
            Action = 'Uninstall'
            Justification = 'Meta background services.'
        }
        @{
            Name = 'com.facebook.services'
            Action = 'Uninstall'
            Justification = 'Meta background services.'
        }

        # Microsoft Suite (2026 Edition)
        @{
            Name = 'com.microsoft.skydrive'
            Action = 'Uninstall'
            Justification = 'OneDrive is replaced by local storage or other cloud services.'
        }
        @{
            Name = 'com.microsoft.office.outlook'
            Action = 'Uninstall'
            Justification = 'Outlook is not the preferred email client.'
        }
        @{
            Name = 'com.microsoft.copilot'
            Action = 'Uninstall'
            Justification = 'Microsoft 365 Copilot is not used.'
        }

        # Samsung Redundancies
        @{
            Name = 'com.samsung.android.bixby.agent'
            Action = 'Disable'
            Justification = 'Bixby Voice is not used.'
        }
        # Excluded: com.samsung.android.visionintelligence is listed under Do Not Touch
        # (On-Device AI) in docs/galaxy-s26-ultra.md.
        # @{
        #     Name = 'com.samsung.android.visionintelligence'
        #     Action = 'Disable'
        #     Justification = 'Bixby Vision is not used.'
        # }
        @{
            Name = 'com.samsung.android.aremoji'
            Action = 'Uninstall'
            Justification = 'AR Emoji is considered bloat.'
        }
        @{
            Name = 'com.samsung.android.app.spage'
            Action = 'Disable'
            Justification = 'Samsung Free / Samsung Daily.'
        }

        # Google Redundancies
        @{
            Name = 'com.google.android.apps.tachyon'
            Action = 'Uninstall'
            Justification = 'Google Meet is not used.'
        }
        @{
            Name = 'com.google.android.videos'
            Action = 'Uninstall'
            Justification = 'Google TV is not used.'
        }
    )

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
