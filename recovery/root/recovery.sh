#!/system/bin/sh
setprop ro.vndk.version 31 2>/dev/null
setprop sys.use_memfd true 2>/dev/null
echo on > /proc/sys/kernel/printk_devkmsg 2>/dev/null
echo 0 > /proc/sys/kernel/printk_ratelimit 2>/dev/null
echo 8 > /proc/sys/kernel/printk 2>/dev/null
exec > /dev/kmsg 2>&1

# fbcon owns the framebuffer LK left behind; release it for minui.
for v in /sys/class/vtconsole/vtcon*; do
    case "$(cat "$v/name" 2>/dev/null)" in
        *frame*) echo 0 > "$v/bind" 2>/dev/null ;;
    esac
done

setprop sys.usb.configfs 1 2>/dev/null
setprop sys.usb.config adb 2>/dev/null

/system/bin/recovery &
RPID=$!

while kill -0 $RPID 2>/dev/null; do
    sleep 10
    cfg=$(getprop sys.usb.config)
    if [ "$cfg" != "adb" ] && [ "$cfg" != "" ]; then
        setprop sys.usb.config adb
        setprop sys.usb.configfs 1
    fi
done

wait $RPID
if [ -f /tmp/recovery.log ]; then
    tail -n 60 /tmp/recovery.log
fi
