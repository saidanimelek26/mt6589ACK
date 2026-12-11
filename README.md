# TWRP 12.1 device tree — Supra M845G (MT6589)

This is a **source-only** device tree. Do not build it from this folder; copy
it into a TWRP 12.1 source tree and build there.

## Copy into TWRP

```sh
cp -a device/supra/m845g <twrp-tree>/device/supra/m845g
```

## Kernel

Replace the placeholder:

```text
prebuilt/zImage-dtb
```

with the final ACK 6.6 kernel:

```text
/home/melek/mt6589-ack/ack-6.6/out/supra_m845g/zImage-dtb
```

`zImage-dtb` is the ARM32 `zImage` with `mt6589-supra-m845g.dtb` appended.
The kernel command line used by LK is:

```text
console=tty0 clk_ignore_unused printk.always_kmsg_dump=1 log_buf_len=16M
androidboot.hardware=mt6589 androidboot.selinux=permissive
```

## Android boot header

The kernel blob is **not** flashed raw. TWRP's `mkbootimg` wraps it together
with the recovery ramdisk in a legacy v0 Android boot image. These values match
the stock `boot.img` / `recovery.img`:

| Header field | Value |
|---|---|
| magic | `ANDROID!` |
| kernel_addr | `0x10008000` |
| ramdisk_addr | `0x11000000` |
| second_addr | `0x10f00000` |
| tags_addr | `0x10000100` |
| page_size | `2048` |
| header_version | `0` |

`BoardConfig.mk` sets them through:

```make
BOARD_KERNEL_BASE := 0x10000000
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x01000000
BOARD_SECOND_OFFSET := 0x00f00000
BOARD_TAGS_OFFSET := 0x00000100
BOARD_BOOT_HEADER_VERSION := 0
```

Verify a built image with:

```sh
python3 device/supra/m845g/tools/check_bootimg.py recovery.img
```

The DTB lives inside `zImage-dtb`. MT6589 has no separate `dtbo` partition, so
no standalone DTB/DTBO image is flashed.

## Build (manual)

Use the TWRP 12.1 minimal manifest, for example:

```sh
repo init -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp -b twrp-12.1
repo sync -c -j2 --no-clone-bundle --no-tags
```

Then:

```sh
. build/envsetup.sh
lunch twrp_m845g-eng
mka recoveryimage
```

This tree is 32-bit ARM only:

```text
TARGET_ARCH=arm
TARGET_CPU_ABI=armeabi-v7a
TARGET_IS_64_BIT=false
TARGET_USES_64_BIT_BINDER=false
```

## Partition layout

The kernel DTS now uses a **100 MiB RECOVERY** partition (`0x6400000`).
RECOVERY stays in its original slot and every later partition was shifted by
94 MiB, so the Linux device numbers are unchanged:

| Partition | Device | TWRP mount | Offset | Size |
|---|---|---|---|---|
| BOOTIMG | `/dev/block/mmcblk0p11` | `/boot` | `0x02d80000` | 6 MiB |
| RECOVERY | `/dev/block/mmcblk0p12` | `/recovery` | `0x03380000` | 100 MiB |
| SEC_RO | `/dev/block/mmcblk0p13` | — | `0x09780000` | 6 MiB |
| MISC | `/dev/block/mmcblk0p14` | `/misc` | `0x09d80000` | 512 KiB |
| LOGO | `/dev/block/mmcblk0p15` | — | `0x09e00000` | 3 MiB |
| EBR2 | `/dev/block/mmcblk0p16` | — | `0x0a100000` | 512 KiB |
| EXPDB | `/dev/block/mmcblk0p17` | — | `0x0a180000` | 10 MiB |
| ANDSYSIMG | `/dev/block/mmcblk0p18` | `/system` | `0x0ab80000` | 650 MiB |
| CACHE | `/dev/block/mmcblk0p19` | `/cache` | `0x33580000` | 126 MiB |
| USRDATA | `/dev/block/mmcblk0p20` | `/data` | `0x3b380000` | 1 GiB |
| SD card | `/dev/block/mmcblk1p1` | `/external_sd` | — | — |

`BOARD_RECOVERYIMAGE_PARTITION_SIZE` is already set to `0x6400000`.

The new SP Flash Tool scatter, PMT images and flashing steps are in:

```text
mt6589-ack/repartition/
```

Flashing the new layout moves ANDSYSIMG/CACHE/USRDATA, so the stock
`system.img`, `cache.img` and `userdata.img` must be reflashed after the PMT is
updated (a full data wipe is required). Backup NVRAM before repartitioning.

## Touch

The kernel DTS enables Goodix GT911 on I2C0:

```text
reg = <0x5d>
irq-gpios   = <&pio 124 GPIO_ACTIVE_LOW>
reset-gpios = <&pio 140 GPIO_ACTIVE_LOW>
```

If the panel answers at `0x14`, change `reg` to `<0x14>` in:

```text
arch/arm/boot/dts/mediatek/mt6589-supra-m845g.dts
```

## Display

LK leaves the 768x1024 RGB565 framebuffer at `0xbf800000`. The kernel uses
`simple-framebuffer`; TWRP renders through fbdev. The selected theme is
`portrait_hdpi`. If the UI is scaled incorrectly, try `portrait_mdpi` or
`landscape` in `BoardConfig.mk`.

## Kernel status

- eMMC, USB, I2C, PMIC MT6320, clocks, pinctrl, GT911, simplefb, pstore: enabled.
- MT6589 power domains (`spm`) are disabled in the DTS until ACK 6.6 gets
  MT6589 pm-domain data.
- MT6589 DRM/DSI, modem, camera, GPU: not enabled.
