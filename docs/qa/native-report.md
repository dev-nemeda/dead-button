Android native QA is blocked before app launch by unstable software emulation in this host. Both official API 36 x86_64 images were tried. No app launch, app screenshot, lifecycle, audio/haptics, or hardware-performance acceptance passed.

Installed through official Android CLI, preserving TLS and default SDK integrity checks:

- Android Emulator 37.2.13.0, build 16740729.
- Android CLI 1.1.16717390; existing command-line tools package 23.
- ADB 1.0.41 / platform-tools 37.0.1-15733141.
- API 36 default x86_64 system image revision 2, extension 17.
- API 36 AOSP ATD x86_64 system image revision 1, extension 17.

The host has no /dev/kvm. `emulator -accel-check` reports “KVM requires a CPU that supports vmx or svm”. Both attempts used `-accel off -gpu swiftshader -no-window -no-audio -no-snapshot -no-boot-anim -no-metrics -memory 2048 -cores 2 -camera-back none -camera-front none -port 5554`. The emulator raised guest RAM to 2560 MB. Pixel 5 profile was configured as 720×1560 at 294 dpi. Serial was emulator-5554.

The default image reached ADB online and package/window services, but SystemUI failed startup and the framework watchdog killed system_server after a 60-second main-thread stall. The ATD fallback reached sys.boot_completed=1, API 36, x86_64, and package service after about nine minutes; immediately afterward a 61-second main-thread watchdog kill restarted the framework. The boot flag remained 1 while package service was unavailable. Thus boot_completed alone did not establish a stable device.

The parent-confirmed fresh debug APK was fingerprinted before the one install attempt:

`c48c75493d758a6cf5c4d8263e24e739afe55c8e2d8f884d37ac080af20ef559  /workspace/dead-button/build/app/outputs/flutter-apk/app-debug.apk`

The exact install command was `adb -s emulator-5554 install -r /workspace/dead-button/build/app/outputs/flutter-apk/app-debug.apk`. It returned exit 1: `cmd: Can't find service: package`. The app was never started. The two PNGs in the scratch root are black native startup frames from the first image, not app screenshots or passing UI evidence.

Reproduction commands (source env.sh first; do not repurpose HOME):

```bash
source /workspace/scratch/dead-button-tools/env.sh
/workspace/scratch/dead-button-tools/android-sdk/cmdline-tools/latest/bin/android sdk install emulator
/workspace/scratch/dead-button-tools/android-sdk/cmdline-tools/latest/bin/android sdk install system-images/android-36/default/x86_64
/workspace/scratch/dead-button-tools/android-sdk/cmdline-tools/latest/bin/android sdk install system-images/android-36/aosp_atd/x86_64
export ANDROID_AVD_HOME=/workspace/scratch/dead-button-tools/avd
/workspace/scratch/dead-button-tools/start-api36-emulator.sh
# Stop the first device before trying the fallback on the same port.
/workspace/scratch/dead-button-tools/start-api36-atd-emulator.sh
adb -s emulator-5554 shell 'getprop sys.boot_completed; service check package'
adb -s emulator-5554 exec-out screencap -p > startup.png
```

The normal-user ADB cache initially failed inside the read-only home sandbox. Supported command escalation created ~/.android and started the normal-user ADB server; subsequent ordinary sandbox ADB commands worked. ATD launch used supported command escalation for normal emulator/ADB cache files. No sudo or sandbox configuration was changed.

Sanitized failure logs are in `runtime/default-system-failure.log`, `runtime/atd-system-failure.log`, `runtime/default-emulator.log`, and `runtime/atd-emulator.log`. Authentication metadata lines are redacted. Machine-readable facts are in `result.json`.

Only the emulator processes launched for these attempts (4353 and 11658) were stopped. SDK, AVDs and launch scripts remain under scratch; the normal-user ADB server remains available. Both emulator launch sessions returned exit 139 during requested SIGTERM shutdown; this shutdown behavior is distinct from the earlier guest framework watchdog failures. No repository files or git state were changed.

Native acceptance requires a stable physical Android device or an emulator host with working CPU virtualization/KVM. Real-device 60 FPS, gestures, audio and haptics remain unverified. ATD is designed for automated testing and has reduced services/rendering support, so any future ATD evidence must retain that limitation.
