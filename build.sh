#!/usr/bin/env bash
# Build the aodkeepon LSPosed module APK and a ready-to-install KernelSU module zip.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APKTOOL="${APKTOOL:-apktool}"
KEYSTORE="${KEYSTORE:-$ROOT/tools/aodlinkage.jks}"
KEY_ALIAS="${KEY_ALIAS:-test}"
KEY_PASS="${KEY_PASS:-android}"
OUT_DIR="$ROOT/dist"
OUT_APK="$OUT_DIR/aodkeepon.apk"
OUT_KSU_ZIP="$OUT_DIR/aodkeepon.zip"
KSU_TEMPLATE="$ROOT/ksu-module"

if ! command -v "$APKTOOL" >/dev/null 2>&1; then
  echo "apktool not found/executable: $APKTOOL" >&2
  exit 1
fi
for tool in zipalign apksigner python3; do
  command -v "$tool" >/dev/null 2>&1 || { echo "missing $tool" >&2; exit 1; }
done
[ -f "$KEYSTORE" ] || { echo "keystore not found: $KEYSTORE" >&2; exit 1; }
for f in module.prop customize.sh post-fs-data.sh service.sh uninstall.sh; do
  [ -f "$KSU_TEMPLATE/$f" ] || { echo "missing KSU template file: $KSU_TEMPLATE/$f" >&2; exit 1; }
done

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

rm -rf "$ROOT/build"
"$APKTOOL" b "$ROOT" -o "$TMP/aodkeepon_unsigned.apk" -f
zipalign -f 4 "$TMP/aodkeepon_unsigned.apk" "$TMP/aodkeepon_aligned.apk"
mkdir -p "$OUT_DIR"
apksigner sign \
  --ks "$KEYSTORE" \
  --ks-pass "pass:$KEY_PASS" \
  --ks-key-alias "$KEY_ALIAS" \
  --out "$OUT_APK" \
  "$TMP/aodkeepon_aligned.apk"
rm -f "$OUT_APK.idsig"
rm -rf "$ROOT/build"

STAGE="$TMP/ksu"
mkdir -p "$STAGE/files"
cp "$KSU_TEMPLATE/module.prop" "$STAGE/module.prop"
cp "$KSU_TEMPLATE/customize.sh" "$STAGE/customize.sh"
cp "$KSU_TEMPLATE/post-fs-data.sh" "$STAGE/post-fs-data.sh"
cp "$KSU_TEMPLATE/service.sh" "$STAGE/service.sh"
cp "$KSU_TEMPLATE/uninstall.sh" "$STAGE/uninstall.sh"
cp "$OUT_APK" "$STAGE/files/aodkeepon.apk"
chmod 0644 "$STAGE/module.prop" "$STAGE/files/aodkeepon.apk"
chmod 0755 "$STAGE/customize.sh" "$STAGE/post-fs-data.sh" "$STAGE/service.sh" "$STAGE/uninstall.sh"

python3 - "$STAGE" "$OUT_KSU_ZIP" <<'PY'
import os
import sys
import zipfile

stage, out_zip = sys.argv[1], sys.argv[2]
entries = [
    ("module.prop", 0o644, False),
    ("customize.sh", 0o755, False),
    ("post-fs-data.sh", 0o755, False),
    ("service.sh", 0o755, False),
    ("uninstall.sh", 0o755, False),
    ("files/", 0o755, True),
    ("files/aodkeepon.apk", 0o644, False),
]

with zipfile.ZipFile(out_zip, "w", zipfile.ZIP_DEFLATED) as zf:
    for name, mode, is_dir in entries:
        info = zipfile.ZipInfo(name)
        info.compress_type = zipfile.ZIP_STORED if is_dir else zipfile.ZIP_DEFLATED
        info.external_attr = ((0o040000 | mode) if is_dir else (0o100000 | mode)) << 16
        if is_dir:
            zf.writestr(info, b"")
        else:
            with open(os.path.join(stage, name), "rb") as src:
                zf.writestr(info, src.read())
PY

echo "built apk: $OUT_APK"
apksigner verify --print-certs "$OUT_APK" | sed -n '1,3p'
echo "built ksu module: $OUT_KSU_ZIP"
