#!/usr/bin/env python3
"""Verify the Android boot header of a built boot/recovery image."""

import struct
import sys

EXPECTED = {
    "kernel_addr": 0x10008000,
    "ramdisk_addr": 0x11000000,
    "second_addr": 0x10F00000,
    "tags_addr": 0x10000100,
    "page_size": 0x800,
    "header_version": 0,
}


def main(path):
    with open(path, "rb") as f:
        hdr = f.read(2048)
    if len(hdr) < 2048 or hdr[:8] != b"ANDROID!":
        print("FAIL: not an Android boot image (magic %r)" % hdr[:8])
        return 1

    (ksz, kaddr, rsz, raddr, ssz, saddr, tags, page,
     hver, osver) = struct.unpack_from("<10I", hdr, 8)

    got = {
        "kernel_addr": kaddr,
        "ramdisk_addr": raddr,
        "second_addr": saddr,
        "tags_addr": tags,
        "page_size": page,
        "header_version": hver,
    }

    print("kernel_size  = 0x%x" % ksz)
    print("ramdisk_size = 0x%x" % rsz)
    ok = True
    for key, want in EXPECTED.items():
        val = got[key]
        status = "OK" if val == want else "FAIL"
        if val != want:
            ok = False
        print("%-14s = 0x%x  (expected 0x%x)  %s" % (key, val, want, status))

    cmd = hdr[64:576].split(b"\0", 1)[0].decode("ascii", "replace")
    print("cmdline      = %r" % cmd)
    print("RESULT:", "OK" if ok else "FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1]))
