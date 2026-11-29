# Changelog

## v1.3-tsuki (fork by Tsukiinome)

Based on the original bridge v1.2 by 🅺🅰🆂🅷🅸 (@kakashi1v1). Patches and the runtime/engine file set are unchanged.

- Authorship: `module.prop` author is "Tsukiinome (original by 🅺🅰🆂🅷🅸)"; installer banner, README and LICENSE credit
  both. Kashi stays credited as the original author everywhere.
- `META-INF/.../magisk/module.prop` was still v1.1: now in sync with `module/module.prop`.
- `tools/check_inputs.sh`: checks the SHA-1 of the runtime 1.5.0 libraries the three patches need, with a readable
  report, before `build_bridge.sh`.
- `tools/find_missing_symbols.sh`: for any other HyperOS 4 Rust/Flutter app, lists the imports (load-time) and the
  `dlsym` candidates (run time) that HyperOS 3 plus the bridge do not provide. This is the starting point for
  widening compatibility beyond the launcher.
- `shim/kashins.c`: exports `kashins_version()` to identify the installed build.

- `tools/restore_originals.py`: rebuilds the three stock runtime 1.5.0 libraries (`app_public`, `service_manager`,
  `security_public`) from Kashi's release zip by undoing his patches, and only writes a file if its SHA-1 matches the
  one the patch expects. With it the module can be rebuilt from the release zip alone, no HyperOS 4 device needed.
  Verified: the three libraries re-patched from the restored originals are byte-identical to the ones in the release.
- Fixed the (documentation-only) original-instruction list in `patches/patch_security_public.py`: word 4 is
  `and x8, x0, #0xff00` as in the sibling `PermissionManager_*` wrappers, not `and x9`. The patch code itself was fine.
- Imported `module/kashi_mount_check.sh` and its two call sites (`service.sh`, installer) from Kashi's newer release
  zip: on KernelSU/APatch it warns when no mount metamodule is installed. Credit: Mods Center / Kashi.
- `tools/build_bridge.sh`: `SHIM_PREBUILT=/path/libkashins.dylib.so` skips compiling the shim.

Testing: a zip rebuilt from Kashi's v1.2 release with this tooling has every binary (libraries, `hyos_spawner`, the jar, busybox) identical to the release;
only `module.prop` (x2) and the installer banner differ. It has **not** been run on a device by the author of this
fork's tooling. The shim's `kashins_version()` export is not in that build (no Android NDK available when building).
