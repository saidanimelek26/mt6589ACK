# TWRP 12.1 device tree: Supra M845G (MT6589)

Recovery device tree for the Supra M845G tablet: a MT6589 board with 1 GiB of
RAM, an 8 GiB eMMC and a 7.9 inch 768x1024 DSI panel driven by an AUO
B079XAT02.  TWRP 12.1 is built against the Android Common Kernel 6.6 port
kept in
[saidainimelek26/mt6589-ack-6.6](https://github.com/saidanimelek26/mt6589-ack-6.6).

## State

| Function | State |
|---|---|
| Boot, display, minui UI | works |
| Goodix GT911 touch | works |
| Mount system, cache and data | works |
| Format and wipe | works |
| Reboot and power off | works |
| USB adb gadget | binds; host enumeration not confirmed |
| MTP | not implemented in the kernel |
| Battery percentage, charging UI | no `power_supply` driver |
| Brightness control | panel accepts BLS writes, no visible change |

The kernel keeps the framebuffer that the bootloader left at `0xbf800000`, so
recovery does not reinitialise the display.  `recovery.sh` unbinds the
framebuffer console before TWRP starts, which keeps minui single-buffered.

## Build

The tree expects to live at `device/supra/m845g` inside a TWRP 12.1 minimal
manifest source tree:

```sh
repo init -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp -b twrp-12.1
repo sync -c -j4 --no-clone-bundle --no-tags
cp -a <this tree> device/supra/m845g
. build/envsetup.sh
lunch twrp_m845g-eng
mka recoveryimage
```

The image is written to `out/target/product/m845g/recovery.img`.

`.github/workflows/BUILD.yml` performs the same steps on GitHub Actions and
uploads `recovery.img` as a workflow artifact.  It runs from *Actions* against
this repository with `workflow_dispatch`.

## Kernel

`prebuilt/zImage-dtb` is the ARM32 `zImage` with `mt6589-supra-m845g.dtb`
appended.  To rebuild it and install it here:

```sh
cd mt6589-ack-6.6
INSTALL_TWRP=1 ./build-supra.sh
```

The kernel provides the pieces recovery depends on:

- `simple-framebuffer` on the memory left by the bootloader;
- Goodix GT911 on I2C0, address `0x5d`, interrupt GPIO124, reset GPIO140;
- MUSB with the vendor endpoint and FIFO layout;
- the BLS backlight and the MT6320 PMIC;
- the MediaTek watchdog, which makes `reboot` work;
- `block/partitions/mtk_fixed.c`, which publishes the partition table below.

## Boot image

`mkbootimg` wraps the kernel and the recovery ramdisk in a legacy v0 Android
boot image.  These values match the stock images:

| Field | Value |
|---|---|
| magic | `ANDROID!` |
| kernel_addr | `0x10008000` |
| ramdisk_addr | `0x11000000` |
| second_addr | `0x10f00000` |
| tags_addr | `0x10000100` |
| page size | `2048` |
| header version | `0` |

`tools/check_bootimg.py recovery.img` verifies a built image.

## Partition layout

The MTK table sits at `0xC00000` and is not MBR or GPT, so the kernel
publishes a fixed table.  The numbering is unchanged for every partition
before ANDROID; RECOVERY was enlarged from the stock 6 MiB to 100 MiB and
ANDROID was reduced to 650 MiB to make room.

| # | Name | Offset | Size | TWRP mount |
|---|---|---|---|---|
| 11 | BOOTIMG | `0x02d80000` | 6 MiB | `/boot` |
| 14 | MISC | `0x03f80000` | 512 KiB | `/misc` |
| 18 | ANDROID | `0x04d80000` | 650 MiB | `/system` |
| 19 | RECOVERY | `0x2d780000` | 100 MiB | `/recovery` |
| 20 | CACHE | `0x33b80000` | 26 MiB | `/cache` |
| 21 | USRDATA | `0x35580000` | 1 GiB | `/data` |
| 22 | FAT | `0x75580000` | rest of the eMMC | not mounted |

Partition 12, `RECOVERY_OLD`, is the stock 6 MiB recovery slot and is unused.
The FAT partition belongs to the stock Android installation; TWRP uses
`/data/media` for internal storage and leaves it alone.  A microSD card is
mounted at `/external_sd` when present.

This layout only exists because the kernel parser defines it.  Flashing with
SP Flash Tool requires a scatter file and PMT that describe the same offsets;
a stock scatter points at the old RECOVERY, CACHE and USRDATA positions.

## Bootloader

Recovery is started by NOVA LK
([saidainimelek26/nova-lk-mt6589](https://github.com/saidanimelek26/nova-lk-mt6589)),
built with:

```make
MTK_NOVA_BOOT_MENU := yes
```

LK must leave the watchdog disabled when it hands over to the kernel.  The
kernel takes longer than LK's 10 s watchdog timeout to probe its own watchdog
driver, and recovery would reset before the UI appears.

## Flashing

`recovery.img` is written to the RECOVERY partition (`/dev/block/mmcblk0p19`,
offset `0x2d780000`, 100 MiB).  The boot image is a normal `ANDROID!` image
with no MTK header.

Never write the preloader partition, and keep a copy of NVRAM before changing
the partition table.
