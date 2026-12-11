# prebuilt

Place the final 32-bit ARM kernel here:

```text
zImage-dtb
```

It must be:

```text
zImage + mt6589-supra-m845g.dtb
```

from:

```text
/home/melek/mt6589-ack/ack-6.6/out/supra_m845g/zImage-dtb
```

The file currently in this folder (if present) is only a placeholder from the
first minimal ACK 6.6 build. Replace it after the eMMC/USB/PMIC/touch kernel
build is complete.

For MTK LK, the recovery image may also need the 0x200-byte `KERNEL`/`ROOTFS`
MKIMG wrappers. The modern LK in this project accepts a raw v0 image and skips
the wrappers when present; the stock LK expects them.
