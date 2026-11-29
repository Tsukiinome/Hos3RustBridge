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

Not tested on a device by the author of this changelog's tooling; only the shell scripts were exercised on sample
libraries.
