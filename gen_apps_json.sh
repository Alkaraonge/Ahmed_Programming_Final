#!/usr/bin/env bash
# ============================================================================
# gen_apps_json.sh — يولّد apps.json (كتالوج المتجر) من الـ APK المبني
# التطبيق بعد التعديل يسحب هذا الملف من:
#   https://raw.githubusercontent.com/Alkaraonge/Ahmed_Programming_Final/main/apps.json
#
# الاستخدام:
#   ./gen_apps_json.sh <الملف.apk> [رقم_الإصدار] [اسم_ملف_الأصل]
# مثال:
#   ./gen_apps_json.sh Ahmed_BYD_Clean_v1.0.6.apk
# ============================================================================
set -euo pipefail

APK="${1:?الاستخدام: $0 <apk> [tag] [asset_name]}"
TAG="${2:-}"
ASSET="${3:-$(basename "$APK")}"

command -v aapt >/dev/null 2>&1 || { echo "ERROR: aapt مو موجود. ثبّته: sudo apt install aapt"; exit 1; }

VERSION_NAME=$(aapt dump badging "$APK" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p")
[ -z "$VERSION_NAME" ] && { echo "ERROR: ما قدرت أقرأ versionName"; exit 1; }

IFS='.' read -r MAJ MIN PAT <<< "$VERSION_NAME"
MAJ=${MAJ:-0}; MIN=${MIN:-0}; PAT=${PAT:-0}
CODE_DERIVED=$(( MAJ*100000 + MIN*1000 + PAT ))

[ -z "$TAG" ] && TAG="v${VERSION_NAME}"

SHA256=$(sha256sum "$APK" | awk '{print $1}')
SIZE=$(stat -c%s "$APK")
FILE_URL="https://github.com/Alkaraonge/Ahmed_Programming_Final/releases/download/${TAG}/${ASSET}"

cat > apps.json <<EOF
[
  {
    "id": 1,
    "package": "com.ahmed.bydvoice",
    "versionCode": ${CODE_DERIVED},
    "versionName": "${VERSION_NAME}",
    "minSdk": 21,
    "size": ${SIZE},
    "sha256": "${SHA256}",
    "kind": "apk",
    "file": "${FILE_URL}",
    "names": {"en": "Ahmed BYD", "ar": "أحمد بي واي دي"},
    "notes": {"en": "update ${VERSION_NAME}", "ar": "التحديث ${VERSION_NAME}"},
    "icon": ""
  }
]
EOF

echo "=========================================="
echo " تم توليد apps.json:"
cat apps.json
echo "=========================================="
echo " ارفعه لجذر المستودع (branch main) باسم apps.json"
