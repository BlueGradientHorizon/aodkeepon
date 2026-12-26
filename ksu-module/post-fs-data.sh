#!/system/bin/sh
MODDIR=${0%/*}
DATA=/data/adb/aodkeepon
FDIR="$DATA/features"
LOG="$DATA/features.log"

mkdir -p "$FDIR"
: > "$LOG" 2>/dev/null

patch_file() {
  src="$1"
  idx="$2"
  out="$FDIR/${idx}_$(basename "$src")"
  if ! sed -E \
    -e 's#(<bool name="support_special_localized_aod_brightness">)[^<]*(</bool>)#\1false\2#g' \
    -e 's#(<bool name="is_aod_normal_brightness">)[^<]*(</bool>)#\1false\2#g' \
    "$src" > "$out" 2>/dev/null; then
    rm -f "$out"
    return 0
  fi
  if grep -q 'name="support_special_localized_aod_brightness">false<' "$out" 2>/dev/null || grep -q 'name="is_aod_normal_brightness">false<' "$out" 2>/dev/null; then
    chmod 0644 "$out"
    chown 0:0 "$out" 2>/dev/null
    chcon u:object_r:system_file:s0 "$out" 2>/dev/null
    if mount --bind "$out" "$src"; then
      echo "$(date) patched $src" >> "$LOG"
    else
      echo "$(date) mount failed $src" >> "$LOG"
    fi
  else
    rm -f "$out"
    echo "$(date) skipped $src (no matching single-line bool tag)" >> "$LOG"
  fi
}

idx=0
for dir in \
  /product/etc/device_features \
  /system_ext/etc/device_features \
  /system/etc/device_features \
  /vendor/etc/device_features \
  /odm/etc/device_features \
  /my_product/etc/device_features \
  /cust/etc/device_features
do
  [ -d "$dir" ] || continue
  for f in "$dir"/*.xml; do
    [ -f "$f" ] || continue
    if grep -q 'name="support_special_localized_aod_brightness">true<' "$f" 2>/dev/null || grep -q 'name="is_aod_normal_brightness">true<' "$f" 2>/dev/null; then
      patch_file "$f" "$idx"
      idx=$((idx + 1))
    fi
  done
done

sync
