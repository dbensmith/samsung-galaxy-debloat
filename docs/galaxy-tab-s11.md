# Samsung Galaxy Tab S11 Debloat Guide

This guide defines the debloat package list and animation settings for the Samsung Galaxy Tab S11.

> [!NOTE]
> The package list below is unverified against a live Tab S11 build. Review matched packages before applying.

## Apply

### Option 1: Canta + Shizuku (On-Device)

1. Start Shizuku.
2. Copy the JSON block from [`presets/Samsung_Galaxy_Tab_S11.json`](../presets/Samsung_Galaxy_Tab_S11.json) (or the [Canta Preset](#canta-preset) section below).
3. Open **Canta**.
4. Select **Presets** > **`+`** > **Import** > **Import from Clipboard**.
5. Review the matched packages and apply.

### Option 2: ADB or `rish`

1. Run `adb devices -l` to get `<serial>`, or set `ANDROID_SERIAL`.
2. Run the required commands below. Inside `rish`, omit `adb -s <serial> shell`.

```bash
# Disable a system package for user 0 (works on Android 17)
adb -s <serial> shell pm disable-user --user 0 <package>

# Uninstall a package for user 0 (older Android versions; blocked for system apps on Android 17)
adb -s <serial> shell pm uninstall --user 0 <package>

# Re-enable a disabled package
adb -s <serial> shell pm enable <package>

# Restore a previously uninstalled package
adb -s <serial> shell cmd package install-existing <package>
```

### Option 3: PowerShell Runner

[`configs/Samsung_Galaxy_Tab_S11.psd1`](../configs/Samsung_Galaxy_Tab_S11.psd1) points directly to [`presets/Samsung_Galaxy_Tab_S11.json`](../presets/Samsung_Galaxy_Tab_S11.json) via `PresetPath` (`com.samsung.android.fmm` is excluded).

```powershell
# 1. Bootstrap thedjchi/Shizuku + Canta and start Shizuku
.\Initialize-SamsungGalaxyDebloat.ps1 `
  -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1 `
  -DryRun

# 2. Verify Shizuku/Canta prerequisites, stage preset, and open Canta
.\Invoke-SamsungGalaxyDebloat.ps1 `
  -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1 `
  -DryRun

# Or apply the preset directly via ADB without Shizuku/Canta (defaults to Disable for Android 17)
.\Invoke-SamsungGalaxyDebloat.ps1 `
  -ConfigPath .\configs\Samsung_Galaxy_Tab_S11.psd1 `
  -DirectAdb `
  -DryRun
```

## Canta Preset

Canta accepts `packageName` only (no comments and no per-app mode). `com.samsung.android.fmm` is excluded; see [Do Not Touch](#do-not-touch). This JSON matches [`presets/Samsung_Galaxy_Tab_S11.json`](../presets/Samsung_Galaxy_Tab_S11.json).

```json
{
  "name": "TabS11",
  "description": "Samsung Galaxy Tab S11 debloat preset",
  "version": "1.0",
  "apps": [
    { "packageName": "com.celsys.clipstudiopaint.googleplay" },
    { "packageName": "com.goodnotes.android" },
    { "packageName": "com.luma_touch.lumafusion" },
    { "packageName": "notion.id" },
    { "packageName": "com.facebook.services" },
    { "packageName": "com.facebook.system" },
    { "packageName": "com.samsung.android.arzone" },
    { "packageName": "com.samsung.android.aremoji" }
  ]
}
```

## Included Packages

| Package | Category | Original Action | Reason |
| :--- | :--- | :--- | :--- |
| `com.celsys.clipstudiopaint.googleplay` | Galaxy Picks | Uninstall | Clip Studio Paint is not used. |
| `com.goodnotes.android` | Galaxy Picks | Uninstall | Goodnotes is not used. |
| `com.luma_touch.lumafusion` | Galaxy Picks | Uninstall | LumaFusion is not used. |
| `notion.id` | Galaxy Picks | Uninstall | Notion is not used. |
| `com.facebook.services` | Meta stub | Uninstall | Facebook services are privacy concerns. |
| `com.facebook.system` | Meta stub | Uninstall | Facebook system app installer. |
| `com.samsung.android.arzone` | AR Features | Uninstall | AR Zone is bloat on a tablet. |
| `com.samsung.android.aremoji` | AR Features | Uninstall | AR Emoji is not used. |

## Do Not Touch

| Package | Reason |
| :--- | :--- |
| `com.samsung.android.fmm` | Runs Find My Mobile (lost-device tracking). Do not disable. |

> [!WARNING]
> An earlier version of `configs/Samsung_Galaxy_Tab_S11.psd1` marked `com.samsung.android.fmm` as `Disable` with the justification *"Samsung Free / TV Plus integration."* That justification is incorrect. `com.samsung.android.fmm` is Find My Mobile and is protected.

## System Settings

Apply animation scaling via ADB or `rish` for a faster UI feel:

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
