# Samsung Galaxy S26 Ultra Debloat Guide

This guide defines the debloat procedure and package list for the Samsung Galaxy S26 Ultra on Android 17 / One UI 9.0.

## Apply

### Option 1: Canta + Shizuku (On-Device)

1. Start Shizuku.
2. Copy the JSON block from [`presets/Galaxy_S26_Ultra.json`](../presets/Galaxy_S26_Ultra.json) (or the [Canta Preset](#canta-preset) section below).
3. Open **Canta**.
4. Select **Presets** > **`+`** > **Import** > **Import from Clipboard**.
5. Review the matched packages and apply.

Android 17 blocks `adb shell pm uninstall --user 0` on system apps (`Failure [only root can delete system app for a particular user]`). Prior Android 16 uninstalls persist across OS updates. Canta calls `IPackageManager.deletePackageAsUser()` over Binder through Shizuku. Use Canta for user-0 uninstalls, or use `pm disable-user --user 0` over ADB or `rish`.

### Option 2: ADB or `rish`

1. Run `adb devices -l` to get `<serial>`, or set `ANDROID_SERIAL`.
2. Run the required command below. Inside `rish`, omit `adb -s <serial> shell`.

```bash
# Disable a system package for user 0 (works on Android 17)
adb -s <serial> shell pm disable-user --user 0 <package>

# Re-enable a disabled package
adb -s <serial> shell pm enable <package>

# Restore a previously uninstalled package
adb -s <serial> shell cmd package install-existing <package>
```

### Option 3: PowerShell Runner

[`configs/Galaxy_S26_Ultra.psd1`](../configs/Galaxy_S26_Ultra.psd1) points directly to [`presets/Galaxy_S26_Ultra.json`](../presets/Galaxy_S26_Ultra.json) via `PresetPath`, so there is only one package list to maintain.

```powershell
# 1. Bootstrap thedjchi/Shizuku + Canta and start Shizuku
.\Initialize-SamsungGalaxyDebloat.ps1 `
  -ConfigPath .\configs\Galaxy_S26_Ultra.psd1 `
  -DryRun

# 2. Verify Shizuku/Canta prerequisites, stage preset, and open Canta
.\Invoke-SamsungGalaxyDebloat.ps1 `
  -ConfigPath .\configs\Galaxy_S26_Ultra.psd1 `
  -DryRun

# Or apply the preset directly via ADB without Shizuku/Canta (defaults to Disable for Android 17)
.\Invoke-SamsungGalaxyDebloat.ps1 `
  -ConfigPath .\configs\Galaxy_S26_Ultra.psd1 `
  -DirectAdb `
  -DryRun
```

## Canta Preset

Canta accepts `packageName` only (no comments and no per-app mode). This JSON matches [`presets/Galaxy_S26_Ultra.json`](../presets/Galaxy_S26_Ultra.json).

```json
{
  "name": "S26U",
  "description": "Samsung Galaxy S26 Ultra safe debloat preset (updated 2026-12-01)",
  "createdDate": 1777501693236,
  "version": "1.0",
  "apps": [
    { "packageName": "com.google.android.adservices.api" },
    { "packageName": "com.google.android.apps.aiwallpapers" },
    { "packageName": "com.samsung.android.mapsagent" },
    { "packageName": "com.samsung.android.authfw" },
    { "packageName": "com.samsung.android.samsungpassautofill" },
    { "packageName": "com.samsung.android.privateaccesstokens" },
    { "packageName": "com.samsung.android.aremojieditor" },
    { "packageName": "com.sec.android.mimage.avatarstickers" },
    { "packageName": "com.samsung.android.bixby.agent" },
    { "packageName": "com.sec.android.app.chromecustomizations" },
    { "packageName": "com.google.android.ondevicepersonalization.services" },
    { "packageName": "com.android.providers.partnerbookmarks" },
    { "packageName": "android.autoinstalls.config.samsung" },
    { "packageName": "com.samsung.android.app.sketchbook" },
    { "packageName": "com.samsung.android.app.camera.sticker.facearavatar.preload" },
    { "packageName": "com.samsung.android.aremoji" },
    { "packageName": "com.samsung.accessory.budsunitemgr" },
    { "packageName": "com.android.hotwordenrollment.xgoogle" },
    { "packageName": "com.samsung.android.knox.analytics.uploader" },
    { "packageName": "com.google.android.feedback" },
    { "packageName": "com.facebook.system" },
    { "packageName": "com.facebook.services" },
    { "packageName": "com.facebook.appmanager" },
    { "packageName": "com.amazon.appmanager" },
    { "packageName": "com.android.hotwordenrollment.okgoogle" },
    { "packageName": "com.samsung.petservice" },
    { "packageName": "com.samsung.android.app.omcagent" },
    { "packageName": "com.samsung.safetyinformation" },
    { "packageName": "com.sec.android.app.sbrowser" },
    { "packageName": "com.samsung.android.samsungpass" },
    { "packageName": "com.sec.android.app.setupwizardlegalprovider" },
    { "packageName": "com.samsung.android.bixby.wakeup" },
    { "packageName": "com.sec.android.diagmonagent" }
  ]
}
```

## Included Packages

| Package | Category | Reason |
| :--- | :--- | :--- |
| `com.sec.android.diagmonagent` | Telemetry | Uploads Samsung cloud analytics and crash data; does not affect Knox or local ADB/AOSP diagnostics. |
| `com.samsung.android.knox.analytics.uploader` | Telemetry | Uploads Knox analytics; safe to remove without breaking Knox or Work Profiles. |
| `com.google.android.adservices.api` | Telemetry | Runs Google Privacy Sandbox ad API. |
| `com.google.android.ondevicepersonalization.services` | Telemetry | Runs Google ad personalization service. |
| `com.google.android.feedback` | Telemetry | Runs Google feedback UI. |
| `com.facebook.appmanager` | Meta stub | Runs OEM updater; monitor Meta apps for regressions. |
| `com.facebook.services` | Meta stub | Runs background Meta stub; push notifications use Google Play Services. |
| `com.facebook.system` | Meta stub | Runs background Meta stub. |
| `com.amazon.appmanager` | OEM stub | Runs preinstalled Amazon stub; Play Store handles app updates. |
| `android.autoinstalls.config.samsung` | OEM stub | Installs promotional carrier and OEM apps. |
| `com.samsung.android.app.omcagent` | OEM stub | Pushes carrier and OEM apps after updates. |
| `com.samsung.android.bixby.agent` | Voice | Runs Bixby Voice; Call Assist and transcription use `intellivoiceservice`, not `bixby.agent`. |
| `com.samsung.android.bixby.wakeup` | Voice | Runs Bixby hotword listener. |
| `com.android.hotwordenrollment.okgoogle` | Voice | Runs "Hey Google" hotword model. |
| `com.android.hotwordenrollment.xgoogle` | Voice | Runs secondary Google hotword model. |
| `com.samsung.android.samsungpass` | Passwords | Optional; remove when replaced by a third-party password manager. |
| `com.samsung.android.samsungpassautofill` | Passwords | Optional; remove when replaced by a third-party password manager. |
| `com.samsung.android.authfw` | Passwords | Supports Samsung Pass authentication. |
| `com.samsung.android.privateaccesstokens` | Passwords | Supports Samsung Pass tokens. |
| `com.sec.android.app.sbrowser` | Browser | Optional; remove when replaced by a third-party browser. |
| `com.sec.android.app.chromecustomizations` | Browser | Applies carrier and OEM Chrome overrides. |
| `com.android.providers.partnerbookmarks` | Browser | Stores preloaded partner bookmarks. |
| `com.samsung.android.aremoji` | AR Emoji | Unused. |
| `com.samsung.android.aremojieditor` | AR Emoji | Unused. |
| `com.sec.android.mimage.avatarstickers` | AR Emoji | Unused. |
| `com.samsung.android.app.camera.sticker.facearavatar.preload` | AR Emoji | Unused. |
| `com.samsung.accessory.budsunitemgr` | Unused | Manages Galaxy Buds; skip if you use Galaxy Buds. |
| `com.samsung.android.app.sketchbook` | Unused | Unused drawing app. |
| `com.samsung.android.mapsagent` | Unused | Unused Samsung maps stub. |
| `com.samsung.petservice` | Unused | Unused pet tracking stub. |
| `com.samsung.safetyinformation` | Unused | Displays static regulatory text. |
| `com.sec.android.app.setupwizardlegalprovider` | Unused | Displays static setup legal text. |
| `com.google.android.apps.aiwallpapers` | Unused | Generates AI wallpapers. |

## Do Not Touch

| Group | Packages / Prefixes | Reason |
| :--- | :--- | :--- |
| Knox & Work Profile | `com.samsung.android.knox.*` (except `analytics.uploader`), `com.sec.enterprise.knox.*`, `com.samsung.android.dsms`, `com.android.managedprovisioning` | Provisions Work Profiles and Knox containers. |
| Project Mainline | `com.google.mainline.telemetry` | Signed Play System Update OS module; unsafe to remove. |
| Call Assist & Transcription | `com.samsung.android.callassistant`, `com.sec.android.app.voicenote`, `com.samsung.android.app.interpreter`, `com.samsung.android.intellivoiceservice`, `com.samsung.android.bixby.ondevice.*`, `com.samsung.android.nmt.apps.t2t.languagepack.*`, `com.samsung.android.offline.languagemodel`, `com.samsung.android.scs`, `com.samsung.SMT*` | Runs on-device call translation, transcription, summaries, and TTS. |
| On-Device AI | `com.samsung.android.visionintelligence`, `com.samsung.android.smartsuggestions`, `com.samsung.android.rubin.app`, `com.google.android.as`, `com.google.android.as.oss`, `com.google.android.aicore`, `com.samsung.android.visual.cloudcore` | Runs contextual suggestions and system AI services. |
| Continuity / MCF | `com.samsung.android.mcfds`, `com.samsung.android.mcfserver` | Runs Quick Share, Galaxy Watch continuity, and Samsung Pay. |
| SmartTags & Find | `com.samsung.android.app.find`, `com.samsung.android.oneconnect`, `com.samsung.android.beaconmanager`, `com.samsung.android.fmm`, `com.samsung.android.uwb.resources`, `com.android.uwb.resources` | Runs BLE/UWB SmartTag tracking and lost-phone location. |
| Galaxy Watch & Smart Switch | `com.samsung.android.app.watchmanagerstub`, `com.samsung.wearable.watch7plugin`, `com.sec.android.easyMover`, `com.sec.android.easyMover.Agent` | Manages Galaxy Watch pairing and backups. |
| Kids Mode | `com.sec.android.app.kidshome`, `com.samsung.android.kidsinstaller`, `com.samsung.android.app.parentalcare` | Runs Kids Mode and parental controls. |
| Windows & M365 | `com.samsung.android.mdx`, `com.samsung.android.mdx.kit`, `com.microsoft.appmanager`, `com.microsoft.office.officehubrow` | Runs Link to Windows and Microsoft 365 hub. |
| Gaming & Camera | `com.samsung.android.game.*`, `com.sec.android.app.camera`, `com.samsung.android.camera*`, `com.samsung.android.vtcamerasettings`, `com.samsung.android.app.cameraassistant` | Runs game tools and camera services. |
| VPN & Networking | `com.knox.vpn.proxyhandler`, `com.android.vpndialogs` (plus installed VPN apps) | Runs VPN tunnels and VPN dialogs. |
| Optional (kept) | `com.samsung.android.app.tips` | Not resident in RAM; negligible impact. |
