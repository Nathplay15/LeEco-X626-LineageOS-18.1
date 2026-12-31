#!/sbin/sh
# X626 stability revert patch: restores the backed-up files
# saved by the stability patch in /x626-patch-backup. Does not wipe data.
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
B=$T/x626-patch-backup
for f in fstab.mt6797 init.mt6797.rc default.prop build.prop; do
  [ -f $B/$f ] || die "missing backup: $f, nothing modified"
done
ui "Reverting X626 stability patch"
cp $B/fstab.mt6797 $T/fstab.mt6797 || die "restore failed: fstab"
cp $B/init.mt6797.rc $T/init.mt6797.rc || die "restore failed: init"
cp $B/default.prop $T/default.prop || die "restore failed: default.prop"
cp $B/build.prop $T/system/build.prop || die "restore failed: build.prop"
sync; umount $T
ui "OK. Reboot from TWRP."
ui "Note: already-persisted props are not touched."
exit 0
