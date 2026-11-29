#!/usr/bin/env bash
# Checks that the runtime 1.5.0 libraries match the exact builds the binary patches were written for.
#
#   check_inputs.sh RUNTIME_DIR
#
# Same SHA-1 values as patches/*.py. Run it before build_bridge.sh to get a clear answer instead of an assert.
set -u
RUNTIME=${1:?runtime dir (same layout as build_bridge.sh)}
L=$RUNTIME/system_ext/lib64
ok=0; bad=0
check() {  # file expected_sha1 patch_script
    if [ ! -f "$L/$1" ]; then echo "MISSING  $1"; bad=$((bad+1)); return; fi
    got=$(sha1sum "$L/$1" | cut -d' ' -f1)
    if [ "$got" = "$2" ]; then echo "OK       $1"; ok=$((ok+1))
    else echo "MISMATCH $1 (got $got, patch $3 expects $2)"; bad=$((bad+1)); fi
}
check libhyper_os_app_public.so            cd837a792cf27e7847d5e926138e804b531f2960 patch_app_public.py
check libhyper_os_service_manager.dylib.so 04e57d31db9c87d438ebcc83ea80ad4052b9c771 patch_service_manager.py
check libhyper_os_security_public.so       098ac591b328ebc367a8087f7c7e06d487153c30 patch_security_public.py
for f in system_ext/bin/hyos_spawner system_ext/framework/hyperos.rustruntime.jar system/lib64/libsysinfo.dylib.so system/lib64/libhex.dylib.so; do
    [ -f "$RUNTIME/$f" ] || { echo "MISSING  $f"; bad=$((bad+1)); }
done
echo "$ok patched-library checks passed, $bad problem(s)"
[ "$bad" -eq 0 ]
