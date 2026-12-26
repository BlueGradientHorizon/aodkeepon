#!/system/bin/sh
MODDIR=${0%/*}
DATA=/data/adb/aodkeepon
LOG="$DATA/install.log"
PKG=com.magicporter.aodkeepon

mkdir -p "$DATA"
echo "$(date) start" >> "$LOG"

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ "$i" -lt 180 ]; do
  sleep 1
  i=$((i + 1))
done

sleep 3

SRC="$MODDIR/files/aodkeepon.apk"
if [ ! -f "$SRC" ]; then
  echo "$(date) missing $SRC" >> "$LOG"
  exit 0
fi

SRC_SHA=$(sha256sum "$SRC" | awk '{print $1}')
APK=$(/system/bin/pm path "$PKG" 2>/dev/null | sed -n 's/^package://p' | head -n 1)
CUR_SHA=""
if [ -n "$APK" ]; then
  CUR_SHA=$(sha256sum "$APK" 2>/dev/null | awk '{print $1}')
fi

if [ -n "$APK" ] && [ "$CUR_SHA" = "$SRC_SHA" ]; then
  echo "$(date) up to date $APK" >> "$LOG"
  exit 0
fi

n=0
PM_LOG=/data/local/tmp/aodkeepon_pm.log
while [ "$n" -lt 5 ]; do
  cp -f "$SRC" /data/local/tmp/aodkeepon.apk
  chmod 644 /data/local/tmp/aodkeepon.apk
  chcon u:object_r:shell_data_file:s0 /data/local/tmp/aodkeepon.apk 2>/dev/null
  /system/bin/pm install -r /data/local/tmp/aodkeepon.apk > "$PM_LOG" 2>&1
  cat "$PM_LOG" >> "$LOG" 2>/dev/null
  rm -f /data/local/tmp/aodkeepon.apk "$PM_LOG"
  sleep 2
  APK=$(/system/bin/pm path "$PKG" 2>/dev/null | sed -n 's/^package://p' | head -n 1)
  CUR_SHA=""
  if [ -n "$APK" ]; then
    CUR_SHA=$(sha256sum "$APK" 2>/dev/null | awk '{print $1}')
  fi
  if [ -n "$APK" ] && [ "$CUR_SHA" = "$SRC_SHA" ]; then
    echo "$(date) installed $APK sha=$SRC_SHA" >> "$LOG"
    echo "$(date) ACTION REQUIRED: AFTER REBOOT ENABLE THE aodkeepon MODULE IN LSPOSED (SCOPES: SYSTEM AND COM.ANDROID.SYSTEMUI) AND REBOOT AGAIN TO APPLY THE HOOKS." >> "$LOG"
    exit 0
  fi
  n=$((n + 1))
done

echo "$(date) apk install failed" >> "$LOG"
