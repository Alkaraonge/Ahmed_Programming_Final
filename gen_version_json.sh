#!/usr/bin/env bash
# ============================================================================
# gen_version_json.sh
# يولّد version.json تلقائياً من الـ APK المبني — بدون أي تعديل يدوي.
# يحل مشكلتَي v1.0.5:
#   1) versionCode المختلف (100005 مقابل 105)  -> يشتق الكود من versionName
#   2) رابط التحميل القديم/الخاطئ              -> يبنيه من رقم الإصدار تلقائياً
#
# الاستخدام:
#   ./gen_version_json.sh <الملف.apk> [رقم_الإصدار] [اسم_ملف_الأصل]
#
# مثال:
#   ./gen_version_json.sh Ahmed_BYD_Final_v1.0.6.apk
#   ./gen_version_json.sh app.apk v1.0.6 Ahmed_BYD_Final_v1.0.6.apk
# ============================================================================
set -euo pipefail

APK="${1:?الاستخدام: $0 <apk> [tag] [asset_name]}"
TAG="${2:-}"
ASSET="${3:-$(basename "$APK")}"

command -v aapt >/dev/null 2>&1 || { echo "ERROR: aapt مو موجود. ثبّته: sudo apt install aapt"; exit 1; }

# --- 1) استخراج versionName / versionCode من الـ APK نفسه -------------------
VERSION_NAME=$(aapt dump badging "$APK" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p")
VERSION_CODE_APK=$(aapt dump badging "$APK" | sed -n "s/.*versionCode='\([0-9]*\)'.*/\1/p")

if [ -z "$VERSION_NAME" ]; then
  echo "ERROR: ما قدرت أقرأ versionName من $APK"; exit 1
fi

# --- 2) اشتقاق versionCode من versionName بالمخطط المعتمد ------------------
# المخطط: major*100000 + minor*1000 + patch  (1.0.5 -> 100005)
IFS='.' read -r MAJ MIN PAT <<< "$VERSION_NAME"
MAJ=${MAJ:-0}; MIN=${MIN:-0}; PAT=${PAT:-0}
CODE_DERIVED=$(( MAJ*100000 + MIN*1000 + PAT ))

# لو الـ APK فيه كود مختلف عن المشتق، نستخدم المشتق ونحذّر
if [ -n "$VERSION_CODE_APK" ] && [ "$VERSION_CODE_APK" != "$CODE_DERIVED" ]; then
  echo "WARNING: versionCode بالـ APK = $VERSION_CODE_APK لكن المطلوب = $CODE_DERIVED"
  echo "         عدّل versionCode بـ build.gradle: versionCode $CODE_DERIVED"
fi

# --- 3) رقم الإصدار إذا ما ممرر --------------------------------------------
if [ -z "$TAG" ]; then
  TAG="v${VERSION_NAME}"
fi

# --- 4) بصمة SHA-256 والحجم (الـ store يتحقق منهما) --------------------------
SHA256=$(sha256sum "$APK" | awk '{print $1}')
SIZE=$(stat -c%s "$APK")

# --- 5) رابط التحميل الصحيح --------------------------------------------------
DOWNLOAD_URL="https://github.com/Alkaraonge/Ahmed_Programming_Final/releases/download/${TAG}/${ASSET}"

# --- 6) كتابة version.json ----------------------------------------------------
cat > version.json <<EOF
{
  "code": ${CODE_DERIVED},
  "version": "${VERSION_NAME}",
  "url": "${DOWNLOAD_URL}",
  "sha256": "${SHA256}",
  "size": ${SIZE},
  "tag": "${TAG}"
}
EOF

echo "=========================================="
echo " تم توليد version.json:"
cat version.json
echo "=========================================="
