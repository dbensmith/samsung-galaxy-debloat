# Samsung Galaxy Watch Ultra Debloat Guide

This guide defines the debloat package list and animation settings for the Samsung Galaxy Watch Ultra.

> [!NOTE]
> The package list below is unverified against a live Wear OS build. Review each package before applying.

## Apply via Wireless ADB

1. Enable **Developer options** and **Wireless debugging** on the watch.
2. Pair and connect over ADB from your PC:

```bash
adb pair <watch-ip>:<pair-port>
adb connect <watch-ip>:<connect-port>
adb devices -l
```

3. Run the package commands below using the watch `<serial>`.

```bash
# Disable Bixby packages for user 0
adb -s <serial> shell pm disable-user --user 0 com.samsung.android.bixby.agent
adb -s <serial> shell pm disable-user --user 0 com.samsung.android.bixby.wakeup

# Uninstall unused packages for user 0
adb -s <serial> shell pm uninstall --user 0 com.samsung.sree
adb -s <serial> shell pm uninstall --user 0 com.samsung.android.watch.watchface.animal
adb -s <serial> shell pm uninstall --user 0 com.samsung.android.watch.watchface.cutecharacter
adb -s <serial> shell pm uninstall --user 0 com.samsung.android.video.player
```

To revert a change:

```bash
# Re-enable a disabled package
adb -s <serial> shell pm enable <package>

# Restore a previously uninstalled package
adb -s <serial> shell cmd package install-existing <package>
```

### PowerShell Runner

Alternatively, run [`Invoke-SamsungGalaxyDebloat.ps1`](../Invoke-SamsungGalaxyDebloat.ps1) with [`configs/Samsung_Galaxy_Watch_Ultra.psd1`](../configs/Samsung_Galaxy_Watch_Ultra.psd1):

```powershell
.\Invoke-SamsungGalaxyDebloat.ps1 `
  -ConfigPath .\configs\Samsung_Galaxy_Watch_Ultra.psd1 `
  -DryRun
```

## Included Packages

| Package | Category | Original Action | Reason |
| :--- | :--- | :--- | :--- |
| `com.samsung.android.bixby.agent` | Bixby | Disable | Bixby Voice Assistant consumes battery. |
| `com.samsung.android.bixby.wakeup` | Bixby | Disable | Bixby wake-up detection. |
| `com.samsung.sree` | Global Goals | Uninstall | Samsung Global Goals (ads and donations). |
| `com.samsung.android.watch.watchface.animal` | Watch Faces | Uninstall | Animated animal watch faces are unused. |
| `com.samsung.android.watch.watchface.cutecharacter` | Watch Faces | Uninstall | Cute character watch faces are unused. |
| `com.samsung.android.video.player` | Utilities | Uninstall | Video player is not used on a watch. |

## System Settings

Apply animation scaling via ADB if supported by the current Wear OS build:

```bash
adb -s <serial> shell <<'EOF'
settings put global window_animation_scale 0.5
settings put global transition_animation_scale 0.5
settings put global animator_duration_scale 0.5
EOF
```

| Setting | Key / Value | Reason |
| :--- | :--- | :--- |
| Window animation scale | `global/window_animation_scale=0.5` | Faster window transitions. |
| Transition animation scale | `global/transition_animation_scale=0.5` | Faster screen transitions. |
| Animator duration scale | `global/animator_duration_scale=0.5` | Faster UI animations. |
