### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers & GitHub @ Xiaomichael&cctv18

### AnyKernel setup
# global properties
properties() { '
kernel.string=AnyKernel3 by KernelSU Developers | Build by cctv18
do.devicecheck=0
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
device.name1=
device.name2=
device.name3=
device.name4=
device.name5=
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties

### AnyKernel install
## boot shell variables
BLOCK=boot
IS_SLOT_DEVICE=auto
RAMDISK_COMPRESSION=auto
PATCH_VBMETA_FLAG=auto
NO_MAGISK_CHECK=1

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh

ui_print "内核构建者: Coolapk@cctv18"

# Resolving occasional file system I/O latency issues which may cause binary execution exceptions
sync
sleep 0.5
chmod -R 755 $AKHOME/tools

# boot install
split_boot
if [ -f "split_img/ramdisk.cpio" ]; then
    unpack_ramdisk
    write_boot
else
    flash_boot
fi
## end boot install
# Install bundled KernelSU modules only in booted Android; skip safely in Recovery
ak_getprop() {
    if command -v getprop >/dev/null 2>&1; then
        getprop "$1" 2>/dev/null | tr -d '\r\n'
    fi
}

ak_is_recovery_env() {
    [ -d /twres ] || [ -d /FFiles ] || [ -e /sbin/recovery ] || [ -e /system/bin/recovery ] && return 0
    [ "$(ak_getprop init.svc.recovery)" = "running" ] && return 0
    [ "$(ak_getprop ro.twrp.boot)" = "1" ] && return 0
    [ "$(ak_getprop ro.bootmode)" = "recovery" ] && return 0
    return 1
}

BUNDLED_MODS=""
[ -f "$AKHOME/zram.zip" ] && BUNDLED_MODS="${BUNDLED_MODS}zram.zip:zram "
[ -f "$AKHOME/kpn.zip" ] && BUNDLED_MODS="${BUNDLED_MODS}kpn.zip:KP-N "

if [ -n "$BUNDLED_MODS" ]; then
    KSUD_PATH="/data/adb/ksud"
    if ak_is_recovery_env || [ "$(ak_getprop sys.boot_completed)" != "1" ]; then
        ui_print "Recovery / pre-boot environment detected; skipping ksud module install."
        ui_print "检测到 Recovery / 未完全开机环境，已安全跳过内置模块安装。"
        ui_print "Boot into Android and install the standalone module zip(s) in KernelSU Manager."
    elif [ ! -x "$KSUD_PATH" ]; then
        ui_print "KSUD not found or not executable ($KSUD_PATH), skipping bundled module installation..."
    else
        MODULE_INSTALL_FAILED=""
        for entry in $BUNDLED_MODS; do
            mod_file="${entry%%:*}"
            mod_label="${entry#*:}"
            MODULE_PATH="$AKHOME/$mod_file"
            ui_print "Installing $mod_label Module..."
            if "$KSUD_PATH" module install "$MODULE_PATH"; then
                ui_print "$mod_label Module Installation Complete!"
            else
                ui_print "ERROR: Failed to install $mod_label Module ($MODULE_PATH)"
                MODULE_INSTALL_FAILED="${MODULE_INSTALL_FAILED} $mod_file"
            fi
        done
        if [ -n "$MODULE_INSTALL_FAILED" ]; then
            abort "Module installation failed:${MODULE_INSTALL_FAILED}"
        fi
    fi
fi
