#!/usr/bin/env bash
# ============================================================
# حرق ملف ترجمة SRT على فيديو (الترجمة تبقى جزء من الصورة)
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   FFmpeg (sudo apt install ffmpeg)
# التشغيل (سطر واحد):
#   bash burn_subtitles.sh video.mp4 subs.srt
#   bash burn_subtitles.sh video.mp4 subs.srt out.mp4
# اختياري:
#   FONT="Noto Naskh Arabic" SIZE=26 bash burn_subtitles.sh video.mp4 subs.srt
# ============================================================
set -euo pipefail

VIDEO="${1:?الاستخدام: bash burn_subtitles.sh <فيديو> <ملف srt> [ملف الناتج]}"
SRT="${2:?محتاج ملف الترجمة srt كمدخل تاني}"
OUT="${3:-${VIDEO%.*}_subtitled.mp4}"
FONT="${FONT:-Arial}"
SIZE="${SIZE:-22}"

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "محتاج FFmpeg يكون متثبت." >&2
  exit 1
fi
if [ ! -f "$SRT" ]; then
  echo "ملف الترجمة مش موجود: $SRT" >&2
  exit 1
fi

# المسار لازم يتهرب قبل ما يدخل في فلتر ffmpeg (النقطتين والشرطة المائلة)
ESC=$(printf '%s' "$SRT" | sed -e 's/\\/\\\\/g' -e 's/:/\\:/g' -e "s/'/\\\\'/g")

ffmpeg -y -i "$VIDEO" \
  -vf "subtitles='$ESC':force_style='FontName=${FONT},FontSize=${SIZE},PrimaryColour=&H00FFFFFF,OutlineColour=&H00000000,BorderStyle=1,Outline=2,Shadow=0,Alignment=2,MarginV=40'" \
  -c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -c:a copy "$OUT"

echo "تم: $OUT"
echo "لو النص العربي طالع مقلوب أو مربعات، غيّر الخط: FONT=\"اسم خط عربي متثبت\""
