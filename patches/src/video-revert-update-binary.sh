#!/sbin/sh
# X626 video revert patch: restores the original codecs XML,
# without declared AVC/VP8/VP9 decoders. Does not wipe data.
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
F=$T/system/etc/media_codecs_mediatek_video.xml
[ -f $F ] || die "codecs file missing, nothing modified"
ui "Reverting X626 video patch: original codecs XML"
unzip -p "$ZIP" codecs.xml > /tmp/c.xml && [ -s /tmp/c.xml ] || die "cannot read zip"
if grep -q 'OMX.MTK.VIDEO.DECODER.VP9' /tmp/c.xml; then die "invalid xml in zip"; fi
cat /tmp/c.xml > $F || die "write failed"
[ "$(wc -c < $F)" -eq "$(wc -c < /tmp/c.xml)" ] || die "size verification failed"
sync; umount $T
ui "OK. Reboot from TWRP."
exit 0
