#!/usr/bin/env bash
# Finds what a HyperOS 4 Rust/Flutter app needs that HyperOS 3 + the bridge don't provide.
# Use it on a new app before expecting it to work: the output is the to-do list for shim/kashins.c.
#
#   find_missing_symbols.sh APP_LIB_DIR RUNTIME_DIR [OS4_LIBS_DIR]
#
#   APP_LIB_DIR   the app's native libraries (lib/arm64-v8a of the APK, e.g. libapp_launcher.so)
#   RUNTIME_DIR   runtime 1.5.0 files (same layout as build_bridge.sh) - plus the shim, if already built
#   OS4_LIBS_DIR  optional: HyperOS 4 /system_ext/lib64 (flutter, misqlite3, maml) so they count as provided
#
# Part 1: imports the dynamic linker resolves at load time (undefined symbols). A miss here is a crash.
# Part 2: names the app may dlsym() at run time, taken from strings with Xiaomi's Name_function style. A miss
#         here only turns a feature off (that is how the launcher behaves), see docs/missing-symbols.md.
# Needs llvm-nm (NDK / Termux) or binutils nm, and strings.
set -u
APP=${1:?app lib dir}; RUNTIME=${2:?runtime dir}; OS4=${3:-}
NM=$(command -v llvm-nm || command -v nm) || { echo "need llvm-nm or nm" >&2; exit 2; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

dirs=("$RUNTIME/system_ext/lib64" "$RUNTIME/system/lib64"); [ -n "$OS4" ] && dirs+=("$OS4")
for d in "${dirs[@]}"; do
    for f in "$d"/*.so; do [ -f "$f" ] && "$NM" -D --defined-only "$f" 2>/dev/null; done
done | awk 'NF>=3 {print $3}' | sed 's/@.*//' | sort -u > "$T/provided"
# the shim built next to the sources also provides symbols
[ -f "$(dirname "$0")/../shim/libkashins.dylib.so" ] && "$NM" -D --defined-only "$(dirname "$0")/../shim/libkashins.dylib.so" | awk 'NF>=3{print $3}' >> "$T/provided"
sort -u -o "$T/provided" "$T/provided"

echo "== Part 1: undefined imports not provided by runtime / OS4 libs / bridge (load-time) =="
for f in "$APP"/*.so; do
    "$NM" -D --undefined-only "$f" 2>/dev/null | awk '{print $NF}' | sed 's/@.*//' \
      | grep -vE '^(_?_?(cxa|gxx|stack_chk|aeabi|emutls)|__)' | sort -u > "$T/need"
    # libc/libm/libdl and friends live in the system: only report Xiaomi-style or Rust names
    miss=$(comm -23 "$T/need" "$T/provided" | grep -E '^([A-Z][A-Za-z0-9]*_[a-z]|hyper_os|hyos|_ZN|_R)' || true)
    [ -n "$miss" ] && { echo "-- $(basename "$f")"; echo "$miss"; }
done

echo
echo "== Part 2: dlsym candidates (run time, feature switches) not provided =="
for f in "$APP"/*.so; do strings -n 8 "$f"; done \
  | grep -E '^[A-Z][A-Za-z0-9]+_[a-z][A-Za-z0-9_]+$' | sort -u > "$T/cand"
comm -23 "$T/cand" "$T/provided"
