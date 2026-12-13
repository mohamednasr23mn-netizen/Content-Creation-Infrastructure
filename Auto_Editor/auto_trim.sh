#!/usr/bin/env bash
# ============================================================
# قص الصمت والتوقفات من فيديو أو صوت باستخدام Auto_Editor
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   auto-editor (brew install auto-editor أو الملف التنفيذي من صفحة Releases)
# التشغيل (سطر واحد):
#   bash auto_trim.sh input.mp4
#   bash auto_trim.sh input.mp4 out.mp4
# اختياري:
#   MARGIN=0.1sec bash auto_trim.sh input.mp4        (مساحة حوالين الكلام)
#   EDIT="audio:threshold=0.02" bash auto_trim.sh input.mp4
#   EDIT="motion:threshold=0.02" bash auto_trim.sh broll.mp4   (لما مفيش كلام)
#   STATS=1 bash auto_trim.sh input.mp4              (يعرض نسبة القص بس، من غير ملف ناتج)
# ============================================================
set -euo pipefail

INPUT="${1:?الاستخدام: bash auto_trim.sh <ملف فيديو أو صوت> [ملف الناتج]}"
OUT="${2:-${INPUT%.*}_trimmed.mp4}"
MARGIN="${MARGIN:-0.2sec}"
EDIT="${EDIT:-audio:threshold=0.04}"
SMOOTH="${SMOOTH:-0.2s,0.1s}"
CRF="${CRF:-20}"
STATS="${STATS:-0}"

if ! command -v auto-editor >/dev/null 2>&1; then
  cat >&2 <<'MSG'
محتاج auto-editor يكون متثبت.
  ماك:            brew install auto-editor
  لينكس (أرش):    yay -S auto-editor
  أي نظام:        نزّل الملف التنفيذي من https://github.com/WyattBlue/auto-editor/releases
                  وبعدين chmod +x auto-editor وحركه لمجلد في الـ PATH
ملاحظة: الأداة مش بتتنشر على pip خلاص، فمتستخدمش pip install.
MSG
  exit 1
fi
if [ ! -f "$INPUT" ]; then
  echo "الملف مش موجود: $INPUT" >&2
  exit 1
fi

if [ "$STATS" = "1" ]; then
  echo "معاينة بس، من غير ملف ناتج:"
  auto-editor "$INPUT" --edit "$EDIT" --margin "$MARGIN" --stats
  exit 0
fi

auto-editor "$INPUT" \
  --edit "$EDIT" \
  --margin "$MARGIN" \
  --smooth "$SMOOTH" \
  -crf "$CRF" \
  --no-open \
  -o "$OUT"

echo "تم: $OUT"
echo "لو القص قاسي أوي، كبّر MARGIN (مثلاً MARGIN=0.3sec). ولو لسه فيه صمت، صغّره."
