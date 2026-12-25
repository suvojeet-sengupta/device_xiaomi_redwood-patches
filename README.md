# Source patches for redwood on PixelOS

Patches for the POCO X5 Pro 5G (redwood) on PixelOS 17.2 (Android 17
QPR2, `seventeen-qpr2`), kept out of
[the device tree](https://github.com/xiaomi-sm7325-devs/device_xiaomi_redwood)
so that it only holds device files. The `pixelos` branch has them for
PixelOS 17 (`seventeen`), and the `clo-6.12` branch has the Paranoid
Android and PenguinOS patches.

QPR2 has App Lock built in (Settings > Security & privacy > App lock), so
the App Lock feature is gone from this branch.

The redwood local manifest (`seventeen-qpr2-setup`) syncs this branch to `device/xiaomi/redwood-patches`.
`envsetup.sh` then runs `vendorsetup.sh`, which applies the patches. There is
nothing to apply by hand, and patches already applied are skipped.

- `common/` holds fixes
  - `build/blueprint`: stops writing the Siso-only `remote_enabled` rule
    variable, which older ninja builds (ServerHive's `/opt/ninja`) reject.
  - `hardware/xiaomi`: drops RemoteButtons. LineageOS moved its common code
    to `device/lineage/atv`, which PixelOS doesn't sync, so soong stops on
    the missing namespace; redwood never ships the TV remote app anyway.
    It also adds the `<functional>` include the fingerprint HAL needs with
    QPR2's libc++.
  - `packages/modules/Connectivity`: lets netbpfload boot a 7.3 kernel on
    QPR2. netd's programs for 7.3+ need the 27Q2 platform, so before 27Q2
    it loads the pre-7.3 ones there instead of none, which ended in a
    netd1shot-fail reboot.
- `features/<name>/` holds one feature, applied after the fixes in name order

A patch sits at the path of the project it applies to, for example
`features/HideImeSpace/packages/apps/Settings/0001-*.patch`.

## Features

- `CompactRecentApps`: `config_defaultCompactThrottleMinOomAdj` sets the
  lowest oom_adj a frozen cached app needs to be fully compacted, unless
  DeviceConfig sets `compact_throttle_min_oom_adj`. The device tree raises
  it so the most recently used apps aren't compacted and then faulted back
  in when the user switches to them again.
- `HideImeSpace`: a switch in Settings > System > Gestures > Navigation mode >
  gesture settings that removes the back and keyboard switch bar below the
  keyboard. The IME leaves the bar out itself, so nothing else takes over
  its buttons. Based on crDroid's.
- `NavGestures`: in Settings > System > Gestures > Navigation mode >
  gesture settings, a switch that hides the back gesture arrow, and back
  sensitivity sliders that use every level the device defines (redwood
  adds two more sensitive ones).
- `LowPowerStandby`: a Low power standby switch in Settings > Battery. It
  stops background apps from holding wakelocks or using the network while
  the phone is idle; Play services push still gets through. The device tree
  marks the feature supported and leaves it off by default.
- `Recovery`: recovery installs zips that are not signed with the build's
  keys, such as AnyKernel3 kernels, instead of stopping on the signature
  check. It still logs that the check failed.
- `SecureLockscreen`: a Secure lock screen controls switch below Ignore
  window secure flags in the security settings. While the phone is locked
  with a PIN, pattern or password, the power menu stays closed and the
  internet, Wi-Fi, mobile data, Bluetooth, airplane mode, hotspot, location
  and NFC tiles ask for an unlock first.
- `ShadeBlur`: Disable all blur and Disable panel blur switches in
  Settings > Display. The first turns off window blur everywhere (the
  developer option's disable_window_blurs); the second only the
  notification panel and quick settings blur. Both apply live.
- `SmartCharging`: Smart charging and Force fast charging switches in
  Settings > Battery. Smart charging is the charger firmware's own smart
  charging and is on by default; force fast charging drops the thermal
  current limits, so
  the phone charges at full speed but runs hotter. Turning one on turns the
  other off. The device tree writes them to the charger and restores them
  after a reboot.
- `SoundTile`: a Sound quick settings tile that moves the ringer from ring
  to vibrate to silent on each tap and opens the sound settings on a long
  press.
- `Debrand`: removes traces that name the build or mark it LineageOS based.
  A local build no longer writes the account and machine into ro.build.user
  and ro.build.host (builder / android-build), every partition carries the
  same real fingerprint instead of eng.<user> on system or the literal
  "self" on vendor, ro.build.flavor follows the device product, and
  ro.lineagelegal.url is dropped.
- `Stealth`: keeps detection apps from tripping on the ROM itself.
  Hide developer options from apps (on by default, below Secure lock screen
  controls) has the settings provider report developer options, USB and
  wireless debugging as off and verify-apps-over-USB as unset to
  third-party apps, on every read path. Ignore window secure flags moves
  into the window manager, so apps keep the FLAG_SECURE they set. A
  BuildFingerprint/BuildDesc override of `self` makes the build compose
  them from its own fields. The device tree no longer sets it: the setup
  scripts give the build a numeric BUILD_NUMBER, so the default fingerprint
  is already real.
  User builds leave out adb root and its SELinux domain, so the
  `u:r:adbroot:s0` context that detection apps probe for doesn't exist.
- `TouchModes`: makes High touch polling rate in Settings > Display read
  the Goodix driver's "480HZ" right, and adds a Touch game mode switch
  below it. The device tree applies both to the touch controller.
- `Updater`: PixelOS's Updater reads redwood's own update feed, the `ota` branch
  of the device tree repo, instead of the official one. The device tree ships the app on
  unofficial builds. A zip on the phone installs from its menu, Install local
  update. The changelog is shown for downloaded and installing updates too,
  not only for ones the feed offers, and as Latest changes when the phone
  is up to date; each update check reads it again. The changelog opens
  from a button in a sheet. A card at the bottom of every screen shows the
  installed build and kernel, and what the `ota` branch's
  `info/<device>.json` sets: Maintained by, a Donate button, a notice and
  up to six links. An offered update shows as a highlighted card with its
  progress, and an Update details card lists its size, Android version,
  security patch and install type.

  The patches are rebased on PixelOS's seventeen-qpr2 Updater, which fixed
  the changelog loading itself, so `0003` no longer carries that fix.
  QPR2's Updater dropped the update's Android version, security patch and
  install note from its state, so `0006` fills them in again.
