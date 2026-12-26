# aodkeepon

An LSPosed/Xposed module with display/doze compatibility fixes for a HyperOS 4 (Android 17) port on a POCO F5 (marble) that runs an Android 15 vendor/display stack and a 5.10 kernel.

Status: experimental/test module. It is not part of the base ROM and it does not modify framework or service bytecode on disk; all changes are applied at runtime by LSPosed.

| Item | Value |
| --- | --- |
| Package | `com.magicporter.aodkeepon` |
| Xposed entry point (`assets/xposed_init`) | `com.magicporter.aodkeepon.AodKeepOnHook` |
| APK | `dist/aodkeepon.apk` |
| KernelSU module | `dist/aodkeepon.zip` |
| Version | `1.0` (`versionCode 1`) |
| SDK range | minSdk 26, targetSdk 35 |
| Log tag | `AODKeepOnTest` |
| LSPosed scopes | `system` (process `android`, i.e. system_server) and `com.android.systemui` |
| Signing key | `tools/aodlinkage.jks`, alias `test`, store/key password `android`, certificate `CN=AODLinkageTest`, SHA-256 `d3b5e9cb56c34871e8d681c7e27ccf7c8ca5ca81078cc8c6e4c8110513751955` |

## 1. What this module is for and what it fixes

### 1.1 Background

The target device is a POCO F5 (marble) running a HyperOS 4 (Android 17) port. The port combines the Android 15 base vendor/display stack and kernel 5.10 with the Android 17 donor system, system_ext and product partitions, including the newer SurfaceFlinger and SystemUI. Classic AOD (the non-full-screen AOD mode) is used with `MiuiDozeService` and the MIUIAOD plugin.

This combination has several mismatches between the Android 17 doze/display components and the Android 15 display/kernel stack. They are not present on a matching stock Android 15 device. The module compensates for them at runtime.

### 1.2 AOD is physically visible only in `DOZE_SUSPEND`

On the port, the panel does not show classic AOD in the normal `DOZE` (LP1) state. It only displays AOD after the doze state machine reaches `DOZE_SUSPEND` (LP2), when frames stop and the panel holds its last frame.

Root cause observed on the port: the Android 17 SurfaceFlinger does not deliver the AOD layer state to the older kernel/SDM display path. In the kernel, `mi_sde_connector_update_layer_state` always receives `flags=0x10` (so `is_exit=1`), `notifyKernelLayerHasAod` fails with `ioctl fail`, and the AIDL service `vendor.xiaomi.hardware.display.mihwcextension` is missing. In `DOZE` the kernel consequently treats every commit as "AOD layer is gone", repeatedly sends `dsi_panel_set_nolp`, and later does not keep the panel in the expected AOD state.

The module makes the Android 17 doze path enter `DOZE_SUSPEND` quickly and keeps AOD lifecycle callbacks compatible: it converts MIUIAOD draw wake locks to partial wake locks, suppresses the extra draw-wake lock request, and briefly holds a partial wake lock when `DOZE_SUSPEND` is requested so that the display power state can settle before the panel is suspended.

### 1.3 Approximately 0.1 s black gap when waking from classic AOD

Root cause: on wake from `DOZE_SUSPEND`, the kernel calls `dsi_panel_set_nolp` too early, before the normal brightness ramp is applied. In the `unknown_flag` branch it uses `last_bl_level=0` (left over from screen-off), patches the NOLP command (`0x51`) with `bl=0x0`, and the panel exits low-power mode with zero brightness until the normal brightness ramp starts. The result is a short black gap and temporarily missing clock.

Fix: immediately before `LocalDisplayAdapter` enters `DISPLAY_STATE_ON` from `DOZE_SUSPEND`, the module writes `64` to `/sys/class/backlight/panel0-backlight/brightness`. This updates the kernel's last backlight level to 64 (the LBM/brightness-ramp starting level), so the early NOLP command is sent with `bl=0x40` instead of `0x0`. The panel stays visible and the wake animation is continuous. The sysfs node is owned by `system:system` (mode 0644, `vendor_sysfs_graphics`), so system_server can write it without root.

### 1.4 Brightness flash on the lock screen and HBM call ordering (purple tint)

On Android 15 stock, the display HAL call order when entering AOD in HBM is:

`COLOR_TEMP_STATE` → `INCREASED_CONTRAST_STATE` → `LUT` → `setColorMode mode:2 ppMode:256` → `setDozeBrightness 967, value: 1` → `DOZE_BRIGHTNESS_STATE modeId=1`.

On the Android 17 port two things go wrong:

- `LocalDisplayAdapter` applies doze brightness about 100 ms later than `HandleDisplayState Doze` (on Android 15 it was about 2 ms), which can cause a visible brightness flash on the lock screen.
- If HBM (`DOZE_BRIGHTNESS_STATE modeId=1`) is applied before the color-temp/contrast/LUT/color-mode calls, those later calls overwrite HBM. AOD then becomes dim and has a slight purple tint on the clock and date. The LBM (5 nit) AOD is pure white; the problem is specific to HBM ordering.

Fix: for LBM, the module pre-applies brightness 64 when entering `DOZE`. For HBM, early positive `setDozeBrightness` calls are suppressed until `DOZE_SUSPEND`; 120 ms after `setDisplayState(DOZE_SUSPEND)` the module lets calls through and applies the HBM brightness itself, after the color calls have finished. This reproduces the Android 15 A15 call order and gives a pure white AOD in HBM.

The deciding factor is whether `DOZE_BRIGHTNESS_STATE modeId=1` is applied before or after the color-temp/contrast/LUT/color-mode calls. The following hypotheses were checked and do not explain the tint:

- AOD color transform (`GlobalColorUtils.transformAodColor`): forcing its output to pure white does not change the tint; the actual clock/date colors come from the clock palette (`aodPrimary`, `aodSecondary`, `primaryColor`), not from that transform.
- Clock text colors (`TimeView`/`ClassicTextAreaView`): forcing text colors to `#FFFFFFFF` does not remove the tint.
- `libdither.so`: the original and the Doze-patched versions produce the same HBM tint.
- SurfaceFlinger color-management/wide-color/HDR properties and Android 17 PWM properties: changing them does not affect the tint.
- `oled_wp`/`wp_info`: zeroing it at runtime and restarting the display feature HAL does not change the tint (and it is restored after reboot).
- Brightness value itself: keeping the clamp result at maximum (constant HBM) does not remove the tint; LBM AOD is always pure white, and only HBM shows the tint.

### 1.5 Automatic AOD brightness selection (LBM 5 nit / HBM 60 nit) by ambient light

Stock Android 15 behavior: in darkness AOD uses LBM (5 nit, `setDozeBrightness brightness: 64, value: 2`, `DOZE_BRIGHTNESS_STATE modeId=2`), and in bright light (for example, a flashlight pointed at the light sensor) it uses HBM (60 nit, `brightness: 967, value: 1`, `modeId=1`). The Android 17 MIUIAOD plugin already contains this logic:

- `MiuiDozeScreenBrightnessController` listens to the Xiaomi sensor `xiaomi.sensor.aod` (type `33171029`).
- Sensor value `4` → `DozeService.setDozeScreenBrightness(16383)` → `DreamServiceUtils` converts it to float `1.0` (`highBrightnessFloat`).
- Sensor value `3` or `5` → `DozeService.setDozeScreenBrightness(1)` → float `8.54597E-4` (`lowBrightnessFloat`).
- `DozeBrightnessStrategyImpl.clampDozeBrightness(float)` compares the incoming float with `mScreenBrightnessRangeMinimum`: above it returns `mMaxDozeBrightnessFloat` (`0.058980778`, about 60 nit, int `967`), at or below it returns `mMinDozeBrightnessFloat` (`0.0038611235`, about 5 nit, int `64`).

Two port-specific details affect this path:

- Android 17 donor `MiuiDozeBrightnessTimeoutAdapter` debounces low→high brightness changes by 5000 ms (and high→low by 10000 ms), whereas Android 15 stock uses 2000 ms low→high and 10000 ms high→low. With the 10 s temporary AOD timeout, HBM would take too long to appear when a light source is detected.
- The plugin's selection still has to pass through the HBM call ordering described in section 1.4; otherwise the color-temp/contrast/LUT/color-mode calls overwrite HBM and AOD becomes dim/purple.

The module does not force a brightness mode. It observes the plugin's choice in `clampDozeBrightness`, stores the selected mode and the min/max integer values, and applies that choice using the ordering logic from section 1.4. It also caps only the 5000 ms low→high debounce to 2000 ms, keeping the 10000 ms high→low debounce unchanged. Result: in darkness AOD is LBM, under a flashlight it switches to HBM in about 2 seconds, removing the light returns to LBM, and the behavior matches Android 15 stock.

Diagnostic note: with `persist.aod.no_force=1` the brightness hooks are bypassed, but the native plugin still selects the expected mode (high float for sensor value 4, low float for 3/5). In that state HBM ordering is not protected, so the dim/purple result can appear; brightness selection and call ordering are independent concerns.

### 1.6 Clock slide-down and MIUIAOD container sync

On Android 15 stock, the `classic_plus` AOD clock template slides down by `mAodTransY=40` dp when locking. The Android 17 `all_in_one` template does not include that slide-down. The module adds `+40 dp * density` (88 px at density 2.2) to the `TRANSLATION_Y` property of the `all_in_one_aod` clock state and synchronizes the MIUIAOD `DozeHost.mContainer` translation, so the plugin clock, battery percentage and notification icons move down together with the SystemUI clock and remain in that position in AOD.

### 1.7 Hold, timeout and fade behavior

The stock 6-second screen-on hold and the 10-second AOD timeout are controlled by the MIUIAOD doze state machine and `MiuiDozeService`. The module leaves `AODSettings.needKeepScreenOnAtFirst` untouched, so the 6-second hold works as on stock. Fade-in/fade-out and wake behavior are handled by the hooks described below.

### 1.8 Companion setup required outside this module

The module is not a complete AOD fix on its own. The tested port configuration also relies on these ROM/KSU changes, which are outside this repository:

- A `MiuiDozeService` doze component in the device/framework overlays: `config_dozeComponent=com.android.systemui/com.android.keyguard.doze.MiuiDozeService` and `config_dozeSupportsAodWallpaper=true` (patched into `DevicesAndroidOverlay.apk` and `FrameworksResCommon_Sys.apk`).
- A `libdither.so` Doze fix (the patched `libdither.so` or an equivalent bind-mount) so that the display feature HAL stops its histogram thread in Doze and does not schedule frames while AOD is active.
- The two Android 17 brightness feature flags `support_special_localized_aod_brightness` and `is_aod_normal_brightness` must not be enabled in `device_features` for this A15 base, otherwise the AOD brightness path goes through the normal-brightness route and LBM/HBM via `DOZE_BRIGHTNESS_STATE` is not used. The KernelSU module handles this automatically: its `post-fs-data.sh` finds every `device_features/*.xml` containing these flags and bind-mounts a copy with both flags set to `false`.
- Classic AOD settings: `full_screen_aod_on=0`, `aod_show_style=0` (10 s temporary style), `aod_style_state=1`, `linkage_state=1` (these are user/AOD settings, not modified automatically).
- No Android system properties need to be changed for AOD: SurfaceFlinger color-management/wide-color/HDR properties, PWM properties, `persist.sys.vk.com.miui.aod` and `oled_wp` are not required and are not touched by the KernelSU module or the hooks (they do not affect the tint/brightness behavior described above).
- A device with KernelSU (or another root solution), Zygisk Next, LSPosed and the module enabled for scopes `system` and `com.android.systemui`.

## 2. Module structure

```text
aodkeepon/
├─ AndroidManifest.xml           # Xposed manifest: package, label, xposedmodule/xposeddescription/xposedminversion
├─ apktool.yml                   # apktool 3.0.3 project metadata (apkFileName, min/target SDK)
├─ LICENSE                       # GNU General Public License v3.0
├─ assets/xposed_init            # Xposed entry point (com.magicporter.aodkeepon.AodKeepOnHook)
├─ build.sh                      # builds, aligns and signs the APK and packages the KernelSU module zip
├─ dist/aodkeepon.apk            # signed prebuilt LSPosed APK built from this source tree
├─ dist/aodkeepon.zip            # ready-to-install KernelSU module zip (bundles files/aodkeepon.apk)
├─ ksu-module/                   # KernelSU module template packaged by build.sh
│  ├─ module.prop                # KernelSU module metadata
│  ├─ customize.sh               # KernelSU install script: permissions and CAPS post-install reminder
│  ├─ post-fs-data.sh            # early boot: patches the A17 AOD brightness feature flags in device_features
│  ├─ service.sh                 # boot service: waits for boot and installs/updates the bundled APK
│  └─ uninstall.sh               # KernelSU removal script: uninstalls the APK and removes its data dir
├─ smali/com/magicporter/aodkeepon/
│  ├─ AodKeepOnHook.smali        # entry point, hook registration, helpers, diagnostic property
│  ├─ AodKeepOnHook$1.smali      # MiuiDozeService.onDreamingStarted -> installHost
│  ├─ AodKeepOnHook$3.smali      # DozeHost.requestDrawWakelock -> no-op
│  ├─ AodKeepOnHook$4.smali      # WakeLock.createDrawInner -> createPartialInner
│  ├─ AodKeepOnHook$5.smali      # DozeScreenState.applyScreenState(4) -> short partial wake lock
│  ├─ AodKeepOnHook$6.smali      # system_server: setDisplayState: wake sysfs fix, LBM pre-apply, deferred HBM
│  ├─ AodKeepOnHook$7.smali      # AllInOneClockAnimation.updateClockStyle -> sync container translation
│  ├─ AodKeepOnHook$8.smali      # AllInOneClockAnimation.fontAnimState -> +40 dp for all_in_one_aod
│  ├─ AodKeepOnHook$9.smali      # DozeHost.updateClockTranslation -> capture host instance
│  ├─ AodKeepOnHook$11.smali     # system_server: setDozeBrightness -> suppress only early HBM
│  ├─ AodKeepOnHook$13.smali     # system_server: clampDozeBrightness -> detect wantHbm/min/max ints
│  └─ AodKeepOnHook$15.smali     # SystemUI/plugin: AlarmTimeout.schedule -> cap 5000 ms debounce to 2000 ms
└─ tools/
   ├─ aodlinkage.jks             # test signing keystore (alias test, pass android)
   ├─ dbtool_keepon.dex          # compiled DbTool dex used to register the module in LSPosed DB
   ├─ update_keepon.sh           # device-side install/update helper (installs APK, updates LSPosed DB)
   └─ dbtool_keepon_src/com/magicporter/aodkeepon/DbTool.smali  # DbTool source used for dbtool_keepon.dex
```

Hook classes are named `AodKeepOnHook$N`, where `N` is a hook identifier. `AodKeepOnHook.smali` contains the shared fields and helper methods.

## 3. Build and installation

### 3.1 Requirements

- Linux build host with `bash`, `mktemp`, `python3`, `zipalign` and `apksigner` (Android build-tools), and a Java runtime for `apksigner`.
- `apktool` 3.0.3 (version used by `apktool.yml`). It can be supplied with the `APKTOOL` environment variable or placed on `PATH`.
- A target Android device with KernelSU, Zygisk Next and LSPosed installed.

### 3.2 Build

From the module directory:

```sh
APKTOOL=/path/to/apktool ./build.sh
```

If `apktool` 3.0.3 is already on `PATH`, `./build.sh` is enough. `build.sh` does the following:

- `rm -rf build` to remove stale apktool output;
- `apktool b . -o <tmp>/aodkeepon_unsigned.apk -f`;
- `zipalign -f 4` into `aodkeepon_aligned.apk`;
- `apksigner sign --ks tools/aodlinkage.jks --ks-pass pass:android --ks-key-alias test --out dist/aodkeepon.apk`;
- removes the `.idsig` sidecar and the temporary `build/` directory;
- prints the APK path and the signing certificate fingerprint (`apksigner verify --print-certs`);
- stages the `ksu-module/` template in a temporary directory, copies the signed APK to `files/aodkeepon.apk`, and writes `dist/aodkeepon.zip` with correct zip permissions (directories `0755`, `*.sh` `0755`, `module.prop` and APK `0644`; entries at the archive root: `module.prop`, `customize.sh`, `post-fs-data.sh`, `service.sh`, `uninstall.sh`, `files/`, `files/aodkeepon.apk`).

Overridable variables: `APKTOOL`, `KEYSTORE`, `KEY_ALIAS`, `KEY_PASS`. The included `tools/aodlinkage.jks` is a test keystore only (alias `test`, store/key password `android`); it is intentional for a test module and must not be treated as a secret/production key.

### 3.3 Install and update on the device (KernelSU module)

The recommended path is the ready-to-install KernelSU module `aodkeepon.zip` from the GitHub Releases page (or the prebuilt `dist/aodkeepon.zip` in this repository); no ADB or shell commands are needed:

- Download `aodkeepon.zip` from the latest GitHub release and open the KernelSU manager, go to Modules, install the zip, and confirm installation.
- The module's install script (`customize.sh`) sets file permissions and prints an all-caps reminder to enable the module in LSPosed and reboot again after the first reboot.
- Reboot the device. Early in boot (`post-fs-data`), the KernelSU module scans the standard `device_features` directories (`/product`, `/system_ext`, `/system`, `/vendor`, `/odm`, `/my_product`, `/cust`) for XML files containing `support_special_localized_aod_brightness` or `is_aod_normal_brightness` set to `true`, writes a patched copy with both flags set to `false` under `/data/adb/aodkeepon/features/`, and bind-mounts it over the original XML before the framework reads it (log: `/data/adb/aodkeepon/features.log`). This works with any device/ROM naming of the XML files instead of relying on hard-coded `marble.xml`/`marblein.xml`. Then `service.sh` waits for Android to finish booting, compares the sha256 of the bundled `files/aodkeepon.apk` with the installed package `com.magicporter.aodkeepon`, and installs or updates it with `pm install -r` (log: `/data/adb/aodkeepon/install.log`). The service does not modify the LSPosed database.
- Open the LSPosed manager, enable the `aodkeepon` module, and select scopes `system` and `com.android.systemui` (`System Framework` and `System UI`). Enabling the module is intentionally left to the user.
- Reboot again. Hooks are applied during that boot.

To update the module later, install a newer `aodkeepon.zip` release in the KernelSU manager and reboot: `service.sh` detects the changed APK hash and reinstalls the package automatically; then reboot again after enabling/updating in LSPosed if needed.

For development/debugging, the APK can also be installed and the LSPosed database configured directly from ADB with the included helper:

```sh
adb push dist/aodkeepon.apk /data/local/tmp/aodkeepon_new.apk
adb push tools/dbtool_keepon.dex /data/local/tmp/dbtool_keepon.dex
adb push tools/update_keepon.sh /data/local/tmp/update_keepon.sh
adb shell 'su -c "sh /data/local/tmp/update_keepon.sh"'
adb reboot
```

`tools/update_keepon.sh` runs as root on the device:

- fixes permissions and SELinux label of the pushed APK (`chmod 644`, `chcon u:object_r:shell_data_file:s0`) and installs it with `pm install -r`;
- stops the LSPosed daemon (`lspctl stop` when `/data/adb/modules/zygisk_lsposed/lspctl` exists, then kills `lspd` processes);
- runs `DbTool` through `app_process -Djava.class.path=/data/local/tmp/dbtool_keepon.dex ... /data/adb/lspd/config/modules_config.db <installed-apk-path>` to write the module row, enable it, and add scopes `com.android.systemui` and `system` for user 0;
- reports `DBRC`.

A reboot is mandatory after installing or updating. A live `lspd` restart without rebooting breaks hook loading in system_server (`System server: connected` failure); the module must be loaded during normal LSPosed startup.

### 3.4 Verification

For the KernelSU installation path, check that the AOD brightness feature flags were patched and the bundled APK was installed automatically:

```sh
adb shell 'su -c "cat /data/adb/aodkeepon/features.log"'
adb shell 'su -c "grep -H \"support_special_localized_aod_brightness\\|is_aod_normal_brightness\" /product/etc/device_features/*.xml"'
adb shell 'su -c "cat /data/adb/aodkeepon/install.log"'
```

`features.log` lists the patched XML files (for example `patched /product/etc/device_features/marble.xml`); the `grep` output should show both flags as `false` (or absent). The install log should contain `installed <apk-path> sha=<sha256>` (or `up to date` on later boots) and the `ACTION REQUIRED` reminder if it was just installed.

Check that the LSPosed module loaded:

```sh
adb shell 'su -c "logcat -d | grep AODKeepOnTest"'
```

Expected log lines:

- after boot/SystemUI start: `host and lifecycle hooks installed`;
- in darkness (`xiaomi.sensor.aod` value 3/5): `auto clamp 8.54597E-4 wantHbm=false min=64 max=967` → `pre-applied doze brightness 64` → `setDozeBrightness, brightness: 64, value: 2` / `DOZE_BRIGHTNESS_STATE modeId=2` → `lbm cycle, doze brightness allowed after doze_suspend`;
- under bright light/flashlight (`xiaomi.sensor.aod` value 4): `capped brightness debounce to 2000ms` → after about 2 s `auto clamp 1.0 wantHbm=true min=64 max=967` → `DreamServiceUtils: brightness set to float: 1.0 (from int: 16383)` → `setDozeBrightness, brightness: 967, value: 1` / `DOZE_BRIGHTNESS_STATE modeId=1`; on a fresh AOD entry in HBM: `suppressed early hbm setDozeBrightness 967` → `deferred hbm 967 after doze_suspend` after the color calls;
- on wake from `DOZE_SUSPEND`: `prewrite brightness 64 ok`.

Optional kprobe verification of the wake fix: `dsi_panel_set_nolp`/`mi_dsi_update_51_mipi_cmd` should report `type=0x13 bl=0x40` (the kernel's last backlight level is 64), not `bl=0x0`.

### 3.5 Diagnostic property `persist.aod.no_force`

`persist.aod.no_force=1` disables this module's brightness intervention: `$11`, `$13` and the deferred/pre-apply parts of `$6` return early, leaving the native MIUIAOD/display framework path untouched. This is useful for comparing behavior with and without the brightness hooks. Note that with this property set, HBM ordering is not corrected, so the HBM purple tint/dim issue can reappear; LBM is unaffected.

```sh
adb shell 'su -c "setprop persist.aod.no_force 1"'   # diagnostic mode (native brightness path)
adb shell 'su -c "setprop persist.aod.no_force 0"'   # normal mode (auto brightness + ordering fix)
```

### 3.6 Uninstall

- Remove the KernelSU module in the KernelSU manager. Its `uninstall.sh` uninstalls `com.magicporter.aodkeepon` and removes `/data/adb/aodkeepon` (including the install log).
- Disable or remove the module in the LSPosed manager; if installed manually via ADB, uninstall the package (`pm uninstall com.magicporter.aodkeepon`) and optionally delete its rows from the LSPosed database.
- Reboot afterwards.

## 4. Smali files in detail

The hooks are split into classes `AodKeepOnHook$N`, where `N` is a hook identifier. Each class extends `de.robv.android.xposed.XC_MethodHook` and overrides `beforeHookedMethod` and/or `afterHookedMethod`. Most hooks wrap their work in `try { ... } catch (Throwable)` so that a failure never crashes `system_server` or SystemUI; most log to logcat tag `AODKeepOnTest`.

### 4.1 `AodKeepOnHook.smali` — entry point and hook installation

Static fields:

- `hostObj` — captured MIUIAOD `com.miui.aod.DozeHost` instance (set by `$9`).
- `hostInstalled` — prevents installing the plugin hooks more than once.
- `animObj` — captured `AllInOneClockAnimation` instance (set by `$7`).
- `allowHbm` — false at the start of each display-state cycle (`$6` before hook); set true 120 ms after `DOZE_SUSPEND` (`$6` after hook). While false and `wantHbm` is true, `$11` suppresses positive `setDozeBrightness` calls.
- `wantHbm` — current mode selected by the plugin (`true` = high float/HBM, `false` = low float/LBM), calculated in `$13`.
- `minDozeInt` / `maxDozeInt` — integer brightness values for the LBM/HBM clamp limits (`64`/`967`), calculated in `$13`.

`handleLoadPackage(XC_LoadPackage.LoadPackageParam)`:

- For package `android` (system_server): registers three hooks using the process class loader:
  - `$6` on `com.android.server.display.LocalDisplayAdapter$LocalDisplayDevice$2.setDisplayState(int)`;
  - `$11` on `com.android.server.display.DisplayFeatureManagerService.setDozeBrightness(long, int)`;
  - `$13` on `com.android.server.display.brightness.strategy.DozeBrightnessStrategyImpl.clampDozeBrightness(float)`.
- For package `com.android.systemui`: calls `installClock(classLoader)` and registers `$1` on `com.android.keyguard.doze.MiuiDozeService.onDreamingStarted`.

`installHost(Object)` (called lazily from `$1` with the `MiuiDozeService` instance):

- Returns immediately if `hostInstalled` is already true.
- Reads field `mDozePlugin` from `MiuiDozeService`, gets the class loader of the MIUIAOD plugin object, and loads plugin classes from that loader (MIUIAOD classes are not in SystemUI's own class path).
- Registers plugin hooks:
  - `$3` on `com.miui.aod.DozeHost.requestDrawWakelock(long, String)`;
  - `$4` on `com.miui.aod.util.wakelock.WakeLock.createDrawInner(Context, String)`;
  - `$5` on `com.miui.aod.doze.DozeScreenState.applyScreenState(int)`;
  - `$9` on `com.miui.aod.DozeHost.updateClockTranslation(Bundle)`;
  - `$15` on `com.miui.aod.util.AlarmTimeout.schedule(long, int)`.
- Sets `hostInstalled=true` and logs `host and lifecycle hooks installed`.
- Any `Throwable` during installation is logged with tag `AODKeepOnTest`; the module stays partially installed rather than crashing SystemUI.

`installClock(ClassLoader)`:

- Registers `$7` on `com.android.keyguard.clock.animation.allinone.AllInOneClockAnimation.updateClockStyle(float, int, int, int, float)`.
- Loads `com.android.keyguard.clock.animation.allinone.ClockStyleParams` and registers `$8` on `AllInOneClockAnimation.fontAnimState(String, ClockStyleParams)`.
- Catches `Throwable` silently; if the SystemUI clock classes differ in another build, the rest of the module keeps working.

`applyAodOffset(float)`:

- Reads `hostObj`, gets its `mContainer` field, casts it to `View` and sets `translationY` to the given float. Used by `$7` to keep the MIUIAOD container in sync with the SystemUI clock. Silently catches errors.

`isForceDisabled()`:

- Returns true when system property `persist.aod.no_force` is `"1"`. Used by `$6`, `$11` and `$13`; see section 3.5.

Design notes and hypothesis checks:

- The module does not hook `AODSettings.needKeepScreenOnAtFirst`; the native 6-second hold remains enabled. Hypothesis check: disabling that flag is not required for this port's AOD and would only remove the stock hold.
- The module does not alter AOD layer flags (`DisplayStateShaderController.setLayerWithAOD`) or animation/ramp rates. Hypothesis check: neither the AOD layer flag nor animation/ramp boosts are what prevent AOD from displaying in `DOZE` or cause the wake gap; the port's classic AOD physically works in `DOZE_SUSPEND`, and the `$3`/`$4`/`$5` hooks are the lifecycle part of that path.
- The plugin hooks are installed on the first `MiuiDozeService.onDreamingStarted` because MIUIAOD is loaded dynamically by SystemUI; hooking plugin classes from the system_server/SystemUI boot class loader would fail with `ClassNotFound`.

### 4.2 `AodKeepOnHook$1.smali` — `MiuiDozeService.onDreamingStarted`

- Hook: `beforeHookedMethod` on `com.android.keyguard.doze.MiuiDozeService.onDreamingStarted`.
- Behavior: reads `thisObject` (the `MiuiDozeService` instance) and calls `AodKeepOnHook.installHost(thisObject)`.
- Purpose: one-time lazy installation of the MIUIAOD plugin hooks (`$3`, `$4`, `$5`, `$9`, `$15`) using the plugin's class loader.
- Notes: no own log line; success is reported by `installHost` (`host and lifecycle hooks installed`). Calling it on every doze start is cheap because `hostInstalled` guards the work.

### 4.3 `AodKeepOnHook$3.smali` — `DozeHost.requestDrawWakelock` no-op

- Hook: `beforeHookedMethod` on `com.miui.aod.DozeHost.requestDrawWakelock(long, String)`.
- Behavior: calls `param.setResult(null)` to make the method a no-op (it returns `void`).
- Purpose: removes the MIUIAOD internal draw wake lock associated with `AODView`, which otherwise keeps the display in `DOZE` and consumes the fade-in from the launcher. With this no-op, the doze state machine proceeds to `DOZE_SUSPEND`, where the panel actually shows AOD on this port.
- Scope/lifecycle note: this hook (together with `$4` and `$5`) is required because the port's panel does not display AOD in `DOZE`. Hypothesis check: keeping the stock lifecycle path unchanged does not work on this port — without the draw-wakelock conversion/no-op and the short `DOZE_SUSPEND` tail wakelock, fade-in from the launcher disappears and the lock-screen clock flickers/disappears before the state machine reaches `DOZE_SUSPEND`. These hooks compensate for the port's forced `DOZE_SUSPEND` chain and are not needed on a matching Android 17 device.

### 4.4 `AodKeepOnHook$4.smali` — `WakeLock.createDrawInner` to partial wake lock

- Hook: `beforeHookedMethod` on `com.miui.aod.util.wakelock.WakeLock.createDrawInner(Context, String)`.
- Behavior: gets the declaring class from `param.method.getDeclaringClass()` and invokes its static method `createPartialInner(Context, String)` with the same two arguments (`XposedHelpers.callStaticMethod`), then sets that result via `param.setResult(result)`.
- Purpose: converts MIUIAOD draw wake locks from full/draw wake locks to partial wake locks so they do not keep the screen awake or interfere with doze/fade transitions.
- Error handling: catches `Throwable` silently (no log). If reflection fails, MIUIAOD falls back to its original behavior.

### 4.5 `AodKeepOnHook$5.smali` — short draw wake lock on `DOZE_SUSPEND`

- Hook: `beforeHookedMethod` on `com.miui.aod.doze.DozeScreenState.applyScreenState(int)`.
- Behavior: if `args[0] == 4` (`DOZE_SUSPEND`), reads `mContext` from `thisObject`, obtains `PowerManager`, creates a partial wake lock (`PowerManager.PARTIAL_WAKE_LOCK = 0x80`) named `aod:portShortDraw`, and acquires it for 350 ms (`0x15e`). Logs `AODKeepOnTest: short draw wakelock acquired`.
- Purpose: gives `LocalDisplayAdapter`/`DisplayPowerController` time to apply `Doze(1)` before `DozeSuspend(3)`. Without this short hold, the lock-screen path can end up with a black AOD when the display state jumps to suspend before the panel is configured.
- Error handling: catches `Throwable` silently.
- Timing: 350 ms is the empirically selected hold duration, enough for the transition while still allowing quick suspend; do not raise it without checking suspend/power behavior. This is intentionally only a short tail wakelock; the long-lived draw wake lock is handled by `$3`/`$4`.

### 4.6 `AodKeepOnHook$6.smali` — `LocalDisplayAdapter` display state: wake fix and brightness ordering

Target: `com.android.server.display.LocalDisplayAdapter$LocalDisplayDevice$2.setDisplayState(int)`. This is a private method on an anonymous inner `Runnable` instance. `args[0]` is the display state (`2=ON`, `3=DOZE`, `4=DOZE_SUSPEND`).

Relevant fields of the hooked object: `val$oldState` (int, previous display state), `val$physicalDisplayId` (primitive long; `XposedHelpers.getObjectField` returns it as boxed `Long`), `this$1` → `LocalDisplayDevice`, `this$1.this$0` → `LocalDisplayAdapter`. `mAodBrightness` and `mDisplayFeatureManagerServiceImpl` live on `LocalDisplayAdapter` (not on the inner object).

`beforeHookedMethod`:

- Resets `AodKeepOnHook.allowHbm = false` for the new display-state transition.
- If `state == 2 (ON)` and `val$oldState == 4 (DOZE_SUSPEND)`: opens `/sys/class/backlight/panel0-backlight/brightness` for writing, writes the ASCII string `"64"`, closes the file and logs `AODKeepOnTest: prewrite brightness 64 ok`. This is the wake-gap fix from section 1.3: it sets the kernel's last backlight level before `setDisplayState(ON)`, so the early NOLP command uses `bl=0x40`. No write is done for other transitions.
- If `state == 3 (DOZE)`: reads the physical display id, the `LocalDisplayAdapter` object and `mDisplayFeatureManagerServiceImpl`; returns if the manager is null.
  - With `persist.aod.no_force != 1`: if `wantHbm` is true, skips pre-apply (HBM must be deferred until after the color calls; see `afterHookedMethod`). If `wantHbm` is false, uses `minDozeInt` (64) when positive, otherwise falls back to `mAodBrightness` converted with `BrightnessSynchronizer.brightnessFloatToInt`; calls `updateDozeBrightness(physicalDisplayId, target)` and logs `pre-applied doze brightness <target>`. Pre-applying LBM at `DOZE` avoids the brightness flash on the lock screen.
  - With `persist.aod.no_force == 1`: legacy diagnostic behavior; uses `mAodBrightness` if positive (same conversion and log).
- Any `Throwable` is logged as an error and does not crash system_server.

`afterHookedMethod`:

- Returns if `persist.aod.no_force == 1` or `state != 4 (DOZE_SUSPEND)`.
- Sleeps 120 ms (`Thread.sleep(120)`), then re-reads display id/manager; sets `allowHbm = true`.
- If `wantHbm` is true: uses `maxDozeInt` (967) when positive, otherwise literal `0x3c7` (967); calls `updateDozeBrightness(physicalDisplayId, target)` and logs `deferred hbm <target> after doze_suspend`. This is after `COLOR_TEMP_STATE`, `INCREASED_CONTRAST_STATE`, `LUT` and `setColorMode`, reproducing the Android 15 order and preventing the dim/purple HBM result. Once `allowHbm` is true, later LBM↔HBM transitions during the same AOD session (for example sensor 4 → 5) pass through `$11` without suppression.
- If `wantHbm` is false: logs `lbm cycle, doze brightness allowed after doze_suspend`; no extra brightness call is needed because LBM was already applied natively/pre-applied and `allowHbm=true` lets later transitions pass.

Implementation notes and hypothesis checks:

- The wake gap is in the SurfaceFlinger/SDM/kernel display power transition (`setDisplayPowerMode(ON)` and the early NOLP command with DBV=0), not in SystemUI. Hypothesis check: preparing the wake frame in SystemUI (`KeyguardPanelViewController.wakeObserver.onStartedWakingUp` → `prepareWakeFrame`) does not remove the gap, and neither does inserting an intermediate `DOZE` state before `ON`.
- `mAodBrightness` can be `0` on first boot before any AOD cycle. The legacy path guards `mAodBrightness > 0` to avoid converting 0 into an invalid `int` (for example `int=1`).
- When editing smali, verify conditional branch polarity (`if-gtz`/`if-lez`/`if-eqz`/`if-nez`): inverted branches cause the pre-apply/deferred calls to be skipped even though `$13` still logs `auto clamp`. Seeing `auto clamp` without the following `pre-applied`/`deferred hbm` lines points to this class of bug.
- `$6` also relies on `BrightnessSynchronizer.brightnessFloatToInt(F)I` from `com.android.internal.display`; the framework method maps `mMinDozeBrightnessFloat`/`mMaxDozeBrightnessFloat` to 64/967 on this device. Even if the exact rounding changed, `DisplayFeatureManagerService.setDozeBrightness` only classifies the value against `mMinDozeBrightnessInt` (HBM if above, LBM if positive and at/below), so the important part is passing a value on the correct side of the threshold.

### 4.7 `AodKeepOnHook$7.smali` — clock animation style/translation sync

- Hook: `beforeHookedMethod` on `com.android.keyguard.clock.animation.allinone.AllInOneClockAnimation.updateClockStyle(float, int, int, int, float)` (registered in `installClock`).
- Behavior: reads `args[0]` as `float` (translationY), stores `thisObject` in `AodKeepOnHook.animObj`, and calls `AodKeepOnHook.applyAodOffset(translationY)`.
- Purpose: keeps the MIUIAOD `DozeHost.mContainer` (plugin clock, battery, notification icons) at the same vertical translation as the SystemUI clock during the lock/unlock morph and in AOD, so everything slides down together.
- Error handling: catches `Throwable` silently.

### 4.8 `AodKeepOnHook$8.smali` — +40 dp AOD clock slide-down

- Hook: `afterHookedMethod` on `com.android.keyguard.clock.animation.allinone.AllInOneClockAnimation.fontAnimState(String, ClockStyleParams)` (registered in `installClock`).
- Behavior: only for `args[0]` equal to `"all_in_one_aod"` and a non-null result:
  - reads `mAllContainer` from `thisObject`, gets its `Context` display metrics density, and computes `40.0f * density` (88 px at density 2.2);
  - loads `miuix.animation.property.ValueProperty` with the class loader of `thisObject.getClass()`, gets the static field `TRANSLATION_Y`;
  - calls `getFloat(TRANSLATION_Y)` on the result state object, adds the offset, and calls `add(TRANSLATION_Y, newValue, new long[0])`;
  - logs `AODKeepOnTest: added aod translation offset <offset>`.
- Purpose: Android 15 `classic_plus` had a 40 dp slide-down (`mAodTransY=40`); Android 17 `all_in_one` has none. This restores the stock-looking downward slide of the clock on locking while leaving the AOD position shifted down.
- Error handling: catches `Throwable` and logs `e`/`toString` under `AODKeepOnTest`.

### 4.9 `AodKeepOnHook$9.smali` — capture `DozeHost` instance

- Hook: `beforeHookedMethod` on `com.miui.aod.DozeHost.updateClockTranslation(Bundle)` (registered in `installHost`).
- Behavior: stores `thisObject` (the `DozeHost` instance) in `AodKeepOnHook.hostObj`.
- Purpose: provides the object needed by `applyAodOffset`/`$7` to access `mContainer`. No logging, no error-prone work.

### 4.10 `AodKeepOnHook$11.smali` — `DisplayFeatureManagerService.setDozeBrightness`

- Hook: `beforeHookedMethod` on `com.android.server.display.DisplayFeatureManagerService.setDozeBrightness(long, int)`.
- Behavior:
  - returns immediately if `persist.aod.no_force == 1`;
  - reads `args[1]` (`brightness` int); if `brightness <= 0`, does nothing (the reset call `setDozeBrightness(0)` on leaving doze passes normally);
  - if `brightness > 0 && wantHbm && !allowHbm`: calls `param.setResult(null)` to suppress the original call and logs `AODKeepOnTest: suppressed early hbm setDozeBrightness <brightness>`;
  - in all other cases (LBM, or `allowHbm == true`): lets the original call run with the framework-provided brightness value unchanged; the hook does not force a brightness value.
- Why: prevents HBM (`DOZE_BRIGHTNESS_STATE modeId=1`) from being applied before the Android 17 color-temp/contrast/LUT/color-mode calls, while still allowing LBM to work natively and allowing later transitions inside the same AOD session to apply directly (the display is already in `DOZE_SUSPEND`, so ordering is safe).
- Android 17 `DisplayFeatureManagerService.setDozeBrightness` behavior (with `SUPPORT_MULTIPLE_AOD_BRIGHTNESS=false`):
  - `brightness <= 0` → `DOZE_TO_NORMAL` (`value=0`, `DOZE_BRIGHTNESS_STATE modeId=0`);
  - `0 < brightness <= mMinDozeBrightnessInt` → `DOZE_BRIGHTNESS_LBM` (`value=2`, `modeId=2`, 5 nit);
  - `brightness > mMinDozeBrightnessInt` → `DOZE_BRIGHTNESS_HBM` (`value=1`, `modeId=1`, 60 nit).
  Typical logs: `setDozeBrightness, brightness: 64, value: 2` or `brightness: 967, value: 1`.
- Error handling: catches `Throwable`, logs error under `AODKeepOnTest`.
- Design notes: brightness selection is owned by the native MIUIAOD plugin and the framework clamp; `$11` only suppresses early HBM and passes the resulting value through, so the hook must not force `967` or otherwise override LBM/HBM. With `persist.aod.no_force=1`, the hook is bypassed entirely; the native path then selects the correct mode, but the HBM call ordering is not protected (see section 3.5).

### 4.11 `AodKeepOnHook$13.smali` — `DozeBrightnessStrategyImpl.clampDozeBrightness`

- Hook: `beforeHookedMethod` on `com.android.server.display.brightness.strategy.DozeBrightnessStrategyImpl.clampDozeBrightness(float)`.
- Behavior: returns immediately if `persist.aod.no_force == 1`; for a positive `args[0]` (float brightness requested by the doze path):
  - reads the fields `mMinDozeBrightnessFloat` (`0.0038611235`, ~5 nit), `mMaxDozeBrightnessFloat` (`0.058980778`, ~60 nit) and `mScreenBrightnessRangeMinimum` from `thisObject`;
  - converts min/max floats to integers with `BrightnessSynchronizer.brightnessFloatToInt` and writes them to `AodKeepOnHook.minDozeInt` (64) and `maxDozeInt` (967);
  - sets `wantHbm = (p1 > mScreenBrightnessRangeMinimum)` (true for the plugin high float `1.0`, false for the low float `8.54597E-4`);
  - logs `AODKeepOnTest: auto clamp <p1> wantHbm=<true/false> min=<min> max=<max>`;
  - does not set a result: the original framework method still clamps and returns min or max, so `DisplayPowerController`, `BrightnessEvent`, `mAodBrightness` and `LocalDisplayAdapter` naturally see the selected brightness.
- Why: the MIUIAOD plugin already picks low/high based on the `xiaomi.sensor.aod` sensor (see section 1.5). This hook only tells `$6` and `$11` which mode was chosen and which integer values correspond to LBM/HBM.
- Design notes:
  - The hook does not override the result of `clampDozeBrightness`; the native method still decides between `mMinDozeBrightnessFloat` and `mMaxDozeBrightnessFloat`. This keeps `DisplayPowerController`, `BrightnessEvent`, `mAodBrightness` and the display HAL consistent with the MIUIAOD selection.
  - The HBM tint is not a color-value problem: changing the AOD transform or clock text colors, `libdither.so`, SurfaceFlinger color-management flags, PWM props, or `oled_wp` does not remove it, and LBM is always pure white. Hypothesis check: forcing this clamp to return `mMaxDozeBrightnessFloat` (constant HBM 60 nit) does not remove the tint either; it is controlled by applying HBM after the color features, which is handled by `$6`/`$11` using the mode/limits recorded here.
- Error handling: catches `Throwable` and logs the error under `AODKeepOnTest`.

### 4.12 `AodKeepOnHook$15.smali` — brightness debounce cap

- Hook: `beforeHookedMethod` on `com.miui.aod.util.AlarmTimeout.schedule(long, int)` (registered in `installHost`, so it lives in the MIUIAOD plugin class loader in the SystemUI process).
- Behavior: reads the `mTag` field from `thisObject`; if it equals `"MiuiDozeBrightnessTimeoutAdapter"` and `args[0]` is a `long` equal to `5000` (`0x1388`), replaces `args[0]` with `Long.valueOf(2000)` (`0x7d0`) and logs `AODKeepOnTest: capped brightness debounce to 2000ms`. All other delays and all other `AlarmTimeout` instances are untouched.
- Why: Android 17 donor `MiuiDozeBrightnessTimeoutAdapter.setDozeScreenBrightness(int)` schedules `5000` ms when switching from non-high to high brightness and `10000` ms when switching from high to non-high. Android 15 stock used `2000` ms low→high and `10000` ms high→low. Capping only `5000 → 2000` gives the stock response time (HBM appears about 2 s after the sensor reports 4) while keeping the long high→low hysteresis. Other `AlarmTimeout` users (`DozeScreenState` 6000 ms, `BrightnessOffAlarmTimeout` 300000 ms, `OffAlarmTimeout` 10000 ms) are unaffected because their `mTag` differs.
- Side effects: `$15` is active regardless of `persist.aod.no_force`; it only shortens this one debounce.
- Error handling: catches `Throwable`, logs error under `AODKeepOnTest`.

### 4.13 `DbTool.smali` (`tools/dbtool_keepon_src/com/magicporter/aodkeepon/DbTool.smali`)

This is a small helper compiled into `tools/dbtool_keepon.dex`, run by `update_keepon.sh` via `app_process`. It opens the LSPosed database path given as `args[0]` (`SQLiteDatabase.openDatabase(path, null, 0)`) and executes SQL using the APK path from `args[1]`:

- `INSERT OR REPLACE INTO modules(module_pkg_name, apk_path) VALUES('com.magicporter.aodkeepon', '<apk-path>')`;
- `INSERT OR REPLACE INTO modules_state(module_pkg_name, user_id, enabled, scope_request_blocked) VALUES('com.magicporter.aodkeepon', 0, 1, 0)`;
- `INSERT OR IGNORE INTO scope(module_pkg_name, app_pkg_name, user_id) VALUES('com.magicporter.aodkeepon', 'com.android.systemui', 0)`;
- `INSERT OR IGNORE INTO scope(module_pkg_name, app_pkg_name, user_id) VALUES('com.magicporter.aodkeepon', 'system', 0)`.

Then it closes the database. This registers the module, marks it enabled, and adds both required LSPosed scopes (`system` and `com.android.systemui`) for user 0. It has no error handling and assumes the standard LSPosed database schema/path (`/data/adb/lspd/config/modules_config.db`).

## 5. Other repository files

- `AndroidManifest.xml`: Xposed module manifest (`com.magicporter.aodkeepon`, version 1.0), `minSdkVersion 26`, `targetSdkVersion 35`, `xposedmodule=true`, `xposeddescription`, `xposedminversion=93`, label `AOD KeepOn Test`.
- `apktool.yml`: apktool 3.0.3 metadata; APK file name `aodkeepon.apk`; framework id 1; SDK/version info.
- `assets/xposed_init`: single line `com.magicporter.aodkeepon.AodKeepOnHook`.
- `build.sh`: build/align/sign and packaging script described in section 3.2. It builds `dist/aodkeepon.apk`, then stages `ksu-module/` with the APK at `files/aodkeepon.apk` and writes `dist/aodkeepon.zip`. `APKTOOL` defaults to `apktool` on `PATH` and can be overridden with the environment variable; keystore/alias/password can also be overridden. It requires `python3` for zip packaging with explicit permissions.
- `ksu-module/module.prop`: KernelSU module metadata (`id=aodkeepon`, name `AOD KeepOn`, version `1.0`, `versionCode=1`, author, description).
- `ksu-module/customize.sh`: KernelSU install script executed when the zip is installed. It sets permissions (`post-fs-data.sh`/`service.sh`/`uninstall.sh` `0755`, bundled APK `0644`) and, on completion, prints an all-caps reminder: after reboot enable the `aodkeepon` module in LSPosed (scopes `system` and `com.android.systemui`) and reboot again to apply the hooks.
- `ksu-module/post-fs-data.sh`: early-boot script. It scans `/product/etc/device_features`, `/system_ext/etc/device_features`, `/system/etc/device_features`, `/vendor/etc/device_features`, `/odm/etc/device_features`, `/my_product/etc/device_features`, `/cust/etc/device_features` for `*.xml` files containing `support_special_localized_aod_brightness` or `is_aod_normal_brightness` set to `true`, rewrites those `<bool>` values to `false` into `/data/adb/aodkeepon/features/`, applies `0644`/`system_file` context, and bind-mounts the patched copies over the originals before the framework reads `device_features`. This removes the two Android 17 flags on any ROM/device without hard-coded XML names; actions are logged to `/data/adb/aodkeepon/features.log`.
- `ksu-module/service.sh`: KernelSU boot service. It waits for `sys.boot_completed=1` (up to 180 s, then 3 s extra), compares the sha256 of `files/aodkeepon.apk` with the installed `com.magicporter.aodkeepon` package, and installs/updates it with `pm install -r` (up to 5 attempts, `shell_data_file` SELinux label). It never modifies the LSPosed database; the module is enabled manually in LSPosed. Progress is logged to `/data/adb/aodkeepon/install.log`, including an `ACTION REQUIRED` reminder after a successful install.
- `ksu-module/uninstall.sh`: runs on KernelSU module removal; uninstalls `com.magicporter.aodkeepon` and removes `/data/adb/aodkeepon` (including installed APK copies, logs and patched feature XML staging files).
- `tools/aodlinkage.jks`: test signing keystore used by `build.sh`; alias `test`, store/key password `android`. It is a test-only key and is intentionally included for reproducible test builds.
- `tools/update_keepon.sh`: optional device-side install/update helper for development described in section 3.3. It expects the pushed files at `/data/local/tmp/aodkeepon_new.apk`, `/data/local/tmp/dbtool_keepon.dex` and itself at `/data/local/tmp/update_keepon.sh`; it stops LSPosed, updates the database through `DbTool`, and requires a reboot to load hooks.
- `tools/dbtool_keepon.dex`: precompiled dex of `DbTool.smali`.
- `dist/aodkeepon.apk`: prebuilt signed LSPosed APK from this source tree.
- `dist/aodkeepon.zip`: prebuilt ready-to-install KernelSU module zip with the same APK bundled under `files/aodkeepon.apk`.

## 6. Limitations and porting notes

- The module is a test/LSPosed-level workaround for a mismatched Android 17 system over an Android 15 display/kernel stack. It is not a replacement for properly porting the display/SF/kernel/AOD behavior.
- Proper ways to eliminate the module (for a clean port):
  - propagate the AOD layer flag/state correctly from Android 17 SurfaceFlinger to the older kernel/SDM (`mi_fod_sync_info`/`MI_LAYER_AOD` or the HWC/SDM path), or restore the `vendor.xiaomi.hardware.display.mihwcextension` AIDL service, and/or fix the kernel's false `is_exit=1`/early NOLP behavior when `unknown_flag` and `last_bl_level==0`;
  - remove the two Android 17 brightness feature flags from the A15 device_features so the `DisplayFeatureHal DOZE_BRIGHTNESS_STATE` path is used;
  - port the display call ordering and brightness debounce (2 s low→high) into the display/AOD framework path, and include the AOD dither stop in Doze;
  - keep the clock slide-down and container sync consistent with the chosen clock template;
  - after a clean fix, remove the test LSPosed module and the diagnostic KSU setup and validate launcher and lock-screen AOD paths, 6-second hold, 10-second timeout, wake by button/gesture, clock slide-down, brightness transitions, and absence of brightness flash.
- Known remaining issue on the tested port: occasional small stripe artifacts during the AOD fade-in/out clock animation. They are not related to brightness selection or the purple tint, and are left for separate investigation.
- Class and method names in the hooks are taken from the Android 17 HyperOS 4 donor components (`com.android.keyguard.doze.MiuiDozeService`, `com.miui.aod.*` plugin classes, `MiuiDozeBrightnessTimeoutAdapter` and its `AlarmTimeout` tag). A different donor build may rename or restructure these classes; `installHost`/`installClock` catch and log installation failures, but the affected hooks would then be inactive until the names are updated.

## License

This project is licensed under the GNU General Public License v3.0. See [`LICENSE`](LICENSE) for the full text.
