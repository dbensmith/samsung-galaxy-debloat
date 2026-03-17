@{
    # Samsung Galaxy Watch Ultra (2026) Debloat Config
    # Format: .psd1 (PowerShell Data File)
    # Native support for comments and hashtables.

    DeviceName = 'Samsung Galaxy Watch Ultra'

    # Packages to Disable or Uninstall
    # Focus: Battery savings and removing unused apps from the watch.
    Packages = @(
        # Bixby
        @{
            Name = 'com.samsung.android.bixby.agent'
            Action = 'Disable'
            Justification = 'Bixby Voice Assistant consumes battery.'
        }
        @{
            Name = 'com.samsung.android.bixby.wakeup'
            Action = 'Disable'
            Justification = 'Bixby wake-up detection.'
        }

        # Global Goals
        @{
            Name = 'com.samsung.sree'
            Action = 'Uninstall'
            Justification = 'Samsung Global Goals (Ads/Donations).'
        }

        # Unused Watch Faces
        @{
            Name = 'com.samsung.android.watch.watchface.animal'
            Action = 'Uninstall'
            Justification = 'Animated animal watch faces are unused.'
        }
        @{
            Name = 'com.samsung.android.watch.watchface.cutecharacter'
            Action = 'Uninstall'
            Justification = 'Cute character watch faces.'
        }

        # System Utilities (Rarely used on watch)
        @{
            Name = 'com.samsung.android.video.player'
            Action = 'Uninstall'
            Justification = 'Video player is not used on a watch.'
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

        # Watch-specific settings (if applicable via settings global)
        # Note: WearOS might have different keys for some settings.
    }
}
