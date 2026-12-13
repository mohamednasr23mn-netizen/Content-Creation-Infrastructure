#!/usr/bin/env bash
# ============================================================
# تنظيف صوت من الضوضاء وتوحيد المستوى
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   FFmpeg (sudo apt install ffmpeg)
# التشغيل (سطر واحد):
#   bash clean_audio.sh recording.m4a
#   bash clean_audio.sh recording.m4a clean.wav
# اللي بيعمله بالترتيب:
#   highpass يشيل الهدير المنخفض، afftdn يشيل الضوضاء الثابتة، loudnorm يوحد المستوى
# ============================================================
set -euo pipefail

IN="${1:?الاستخدام: bash clean_audio.sh <ملف الصوت> [ملف الناتج]}"
OUT="${2:-${IN%.*}_clean.wav}"
NOISE="${NOISE:-12}"     # قوة إزالة الضوضاء، من 6 لـ 24 (الأعلى أقوى بس ممكن يأثر على الصوت)
TARGET="${TARGET:--16}"  # مستوى الصوت النهائي بالـ LUFS، -16 مناسب ليوتيوب

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "محتاج FFmpeg يكون متثبت." >&2
  exit 1
fi

ffmpeg -y -i "$IN" \
  -af "highpass=f=80,afftdn=nr=${NOISE}:nf=-25,loudnorm=I=${TARGET}:TP=-1.5:LRA=11" \
  -ar 48000 -ac 1 -c:a pcm_s16le "$OUT"

echo "تم: $OUT"
echo "لو الصوت اتنضف زيادة عن اللزوم، قلل NOISE (مثلاً NOISE=8) وأعد التشغيل."
