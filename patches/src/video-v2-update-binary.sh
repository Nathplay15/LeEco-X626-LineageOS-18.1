#!/sbin/sh
# X626 video v2 patch: declares the MTK hardware decoders
# AVC (with wants-NAL-fragments), VP8 and VP9. Does not wipe data.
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
F=$T/system/etc/media_codecs_mediatek_video.xml
[ -f $F ] || die "codecs file missing, nothing modified"
ui "X626 video v2 patch: hardware AVC + VP8 + VP9"
unzip -p "$ZIP" codecs.xml > /tmp/c.xml && [ -s /tmp/c.xml ] || die "cannot read zip"
grep -q 'OMX.MTK.VIDEO.DECODER.AVC' /tmp/c.xml || die "invalid xml in zip"
grep -q 'OMX.MTK.VIDEO.DECODER.VPX' /tmp/c.xml || die "invalid xml in zip"
grep -q 'OMX.MTK.VIDEO.DECODER.VP9' /tmp/c.xml || die "invalid xml in zip"
B=$T/x626-patch-backup
mkdir -p $B || die "cannot create backup directory"
[ -f $B/media_codecs_mediatek_video.xml ] || cp $F $B/media_codecs_mediatek_video.xml || die "backup failed"
cat /tmp/c.xml > $F || die "write failed"
[ "$(wc -c < $F)" -eq "$(wc -c < /tmp/c.xml)" ] || die "size verification failed"
sync; umount $T
ui "OK. Reboot from TWRP, then test YouTube 720p/1080p."
exit 0
