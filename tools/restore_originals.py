#!/usr/bin/env python3
"""Rebuild the three ORIGINAL runtime 1.5.0 libraries from a Kashi release zip (where they are already patched),
so tools/build_bridge.sh can be run without owning the stock files.

Each patch in patches/ is undone exactly and the result is checked against the SHA-1 the patch script expects;
a library is written only if the hash matches. usage: restore_originals.py PATCHED_LIB64_DIR OUT_DIR
(PATCHED_LIB64_DIR = system/system_ext/lib64 of the unpacked release zip)"""
import hashlib, os, struct, sys

src_dir, out_dir = sys.argv[1:3]
os.makedirs(out_dir, exist_ok=True)
sha1 = lambda b: hashlib.sha1(b).hexdigest()
word = lambda d, o: struct.unpack_from('<I', d, o)[0]
put = lambda d, o, v: struct.pack_into('<I', d, o, v)

def adrp(rd, pc, t):
    imm = (t >> 12) - (pc >> 12)
    return 0x90000000 | ((imm & 3) << 29) | (((imm >> 2) & 0x7ffff) << 5) | rd

def app_public(d):                       # inverse of patches/patch_app_public.py
    HOOK, CAVE, SLOT = 0x67bb0, 0x74060, 0x80800
    cave = [adrp(16, CAVE, SLOT & ~0xfff),
            0xf9000000 | (((SLOT & 0xfff) >> 3) << 10) | (16 << 5) | 21,
            0x52800011 | (0x5348 << 5), 0x72a00011 | (0x4b41 << 5),
            0xf9000000 | ((((SLOT & 0xfff) + 8) >> 3) << 10) | (16 << 5) | 17,
            0x390002ff, 0x14000000 | (((HOOK + 4 - (CAVE + 24)) >> 2) & 0x3ffffff)]
    assert list(struct.unpack_from('<7I', d, CAVE)) == cave, 'cave is not the expected patch code'
    assert word(d, HOOK) == 0x14000000 | (((CAVE - HOOK) >> 2) & 0x3ffffff), 'hook branch not found'
    d[CAVE:CAVE + 28] = bytes(28)
    put(d, HOOK, 0x390002ff)
    new, old = b'libkashins.dylib.so\0', b'libsysinfo.dylib.so\0'
    assert d.count(new) == 1
    i = d.index(new); d[i:i + len(old)] = old

def service_manager(d):                  # inverse of patches/patch_service_manager.py
    STR, OLD, NEW = 0x4130f, b'hyper_os_cust_feature_resolve', b'HyperOSCustFeatureResolve'
    assert d[STR:STR + len(NEW)] == NEW
    mov = lambda imm: 0x52800009 | (imm << 5)
    for s in (0x6e0cc, 0x708d4, 0x73174):
        assert word(d, s) == mov(len(NEW)), hex(s)
        put(d, s, mov(len(OLD)))
    assert d[STR + len(NEW):STR + len(OLD)] == OLD[len(NEW):], 'string tail was not preserved'
    d[STR:STR + len(OLD)] = OLD

def security_public(d):                  # inverse of patches/patch_security_public.py
    F = 0x456c
    # Same body as the sibling wrappers (check_permission, check_calling_permission, ...). Note: patch_security_public.py's
    # ORIG list has word 4 wrong (and x9) - the real instruction is `and x8, x0, #0xff00`; the SHA-1 below proves it.
    ORIG = [0xd503233f, 0xa9bf7bfd, 0x910003fd, None, 0x92781c08, 0x7200001f, 0x92608009, 0x9a9f1108,
            0xaa090100, 0xa8c17bfd, 0xd50323bf, 0xd65f03c0]
    PATCHED = [0x92608009, 0x7200001f, 0xd503201f, 0x9a8913e0, 0xa8c17bfd, 0xd50323bf, 0xd65f03c0, 0xd503201f]
    assert list(struct.unpack_from('<8I', d, F + 16)) == PATCHED, 'wrapper is not the patched one'
    struct.pack_into('<8I', d, F + 16, *ORIG[4:])

JOBS = [('libhyper_os_app_public.so', 'cd837a792cf27e7847d5e926138e804b531f2960', app_public),
        ('libhyper_os_service_manager.dylib.so', '04e57d31db9c87d438ebcc83ea80ad4052b9c771', service_manager),
        ('libhyper_os_security_public.so', '098ac591b328ebc367a8087f7c7e06d487153c30', security_public)]
bad = 0
for name, want, fn in JOBS:
    d = bytearray(open(os.path.join(src_dir, name), 'rb').read())
    try:
        fn(d)
    except AssertionError as e:
        print('FAIL    ', name, '-', e); bad += 1; continue
    got = sha1(d)
    if got != want:
        print('FAIL    ', name, 'SHA-1', got, 'expected', want); bad += 1; continue
    open(os.path.join(out_dir, name), 'wb').write(d)
    print('restored', name, got)
sys.exit(1 if bad else 0)
