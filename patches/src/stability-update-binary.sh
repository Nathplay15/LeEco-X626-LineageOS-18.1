#!/sbin/sh
# X626 stability patch: 2 GB ZRAM, A72 cap, fast charging off,
# dex2oat bounded to A53 cores, eMMC read-ahead. Does not wipe data.
OUT=/proc/self/fd/$2; ZIP=$3
ui(){ echo "ui_print $1" > $OUT; echo "ui_print" > $OUT; }
T=/tmp/x626sys
die(){ ui "ERROR: $1"; umount $T 2>/dev/null; exit 1; }
BY=/dev/block/platform/mtk-msdc.0/11230000.msdc0/by-name
mkdir -p $T
for m in /system_root /system; do umount $m 2>/dev/null; done
mount -t ext4 -o rw $BY/system $T || die "cannot mount system"
[ -f $T/system/build.prop ] || die "unrecognized ROM"
grep -q 'ro.lineage.device=le_x620' $T/system/build.prop || die "unrecognized ROM"
grep -q 'ro.build.version.incremental=eng.root.20261229.171004' $T/system/build.prop || die "this patch targets the 2026-12-29 ROM build"
for f in fstab.mt6797 init.mt6797.rc default.prop system/build.prop; do
  [ -f $T/$f ] || die "missing file: $f, nothing modified"
done
grep -q 'zram0' $T/fstab.mt6797 || die "no zram line in fstab, nothing modified"
ui "X626 stability patch: ZRAM, thermals, dex2oat"
ui "Data is not wiped"
# Back up originals (once only, never overwritten)
B=$T/x626-patch-backup
mkdir -p $B || die "cannot create backup directory"
for f in fstab.mt6797 init.mt6797.rc default.prop; do
  [ -f $B/$f ] || cp $T/$f $B/$f || die "backup failed: $f"
done
[ -f $B/build.prop ] || cp $T/system/build.prop $B/build.prop || die "backup failed: build.prop"
sync
# In-place edit via temp file, verified at every step
e(){ f=$1; shift; sed "$@" "$f" > /tmp/e.tmp && [ -s /tmp/e.tmp ] && cat /tmp/e.tmp > "$f" || die "edit failed: $f"; }
setp(){ f=$1; k=$2; v=$3
  if grep -q "^$k=" "$f"; then e "$f" -e "s|^$k=.*|$k=$v|"
  else echo "$k=$v" >> "$f" || die "prop append failed: $k"; fi
  grep -q "^$k=$v\$" "$f" || die "prop verification failed: $k"
}
# 1. ZRAM 1 GB -> 2 GB (lz4 stays the kernel default)
e $T/fstab.mt6797 -e 's/zramsize=[0-9][0-9]*/zramsize=2147483648/'
grep -q 'zramsize=2147483648' $T/fstab.mt6797 || die "zram verification failed"
ui "ZRAM: 2 GB"
# 2+5. A72 cap (PPM) and read-ahead, appended to init.mt6797.rc
if ! grep -q 'x626-stability-patch' $T/init.mt6797.rc; then
  cat >> $T/init.mt6797.rc <<'EOF'

# x626-stability-patch
on post-fs-data
    write /sys/block/zram0/max_comp_streams 4
    write /sys/block/mmcblk0/queue/read_ahead_kb 256

on boot
    write /proc/ppm/policy/userlimit_max_cpu_freq "2 1859000"
EOF
  [ $? -eq 0 ] || die "init append failed"
fi
grep -q 'userlimit_max_cpu_freq "2 1859000"' $T/init.mt6797.rc || die "PPM verification failed"
grep -q 'read_ahead_kb 256' $T/init.mt6797.rc || die "read-ahead verification failed"
ui "A72 cap and read-ahead: OK"
# 3. Fast charging off by default (an existing persisted value wins)
setp $T/system/build.prop persist.sys.le_fast_chrg_enable 0
ui "Fast charging: off by default"
# 4. dex2oat bounded to A53 cores; pm.dexopt.shared=quicken without touching
#    the speed settings of the third-party patch (first-boot/boot/bg-dexopt unchanged)
for f in $T/default.prop $T/system/build.prop; do
  setp $f dalvik.vm.dex2oat-threads 4
  setp $f dalvik.vm.boot-dex2oat-threads 4
  setp $f dalvik.vm.image-dex2oat-threads 4
  setp $f dalvik.vm.dex2oat-cpu-set 0,1,2,3,4,5
  setp $f dalvik.vm.boot-dex2oat-cpu-set 0,1,2,3,4,5
done
setp $T/default.prop pm.dexopt.shared quicken
ui "dex2oat bounded to A53 cores: OK"
sync; umount $T
ui "OK. Reboot from TWRP."
ui "Originals backed up to /x626-patch-backup"
exit 0
