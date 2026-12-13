#!/usr/bin/env bash
# ============================================================
# تحويل صورة ثابتة لفيديو بحركة كاميرا بطيئة (زوم + بان)
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   FFmpeg (sudo apt install ffmpeg)
# التشغيل (سطر واحد):
#   bash image_to_video_camera.sh image.jpg
#   bash image_to_video_camera.sh image.jpg out.mp4
# اختياري:
#   DURATION=8 WIDTH=1080 HEIGHT=1920 bash image_to_video_camera.sh image.jpg
#   MODE=pan bash image_to_video_camera.sh image.jpg      (zoom / pan)
# ============================================================
set -euo pipefail

IMG="${1:?الاستخدام: bash image_to_video_camera.sh <صورة> [ملف الناتج]}"
OUT="${2:-${IMG%.*}_motion.mp4}"
DURATION="${DURATION:-6}"     # طول الفيديو بالثواني
FPS="${FPS:-30}"
WIDTH="${WIDTH:-1080}"        # مقاس الناتج (1080x1920 للريلز/شورتس)
HEIGHT="${HEIGHT:-1920}"
MODE="${MODE:-zoom}"          # zoom = زوم بطيء داخل الصورة، pan = حركة أفقية

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "محتاج FFmpeg يكون متثبت." >&2
  exit 1
fi

FRAMES=$(( DURATION * FPS ))

# بنكبّر الصورة الأول (scale=8000) عشان حركة الزوم تطلع ناعمة من غير رعشة
if [ "$MODE" = "pan" ]; then
  FILTER="scale=8000:-1,zoompan=z=1.15:x='(iw-iw/zoom)*(on/${FRAMES})':y='ih/2-(ih/zoom/2)':d=${FRAMES}:s=${WIDTH}x${HEIGHT}:fps=${FPS},format=yuv420p"
else
  FILTER="scale=8000:-1,zoompan=z='min(zoom+0.0006,1.25)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=${FRAMES}:s=${WIDTH}x${HEIGHT}:fps=${FPS},format=yuv420p"
fi

ffmpeg -y -loop 1 -i "$IMG" -t "$DURATION" -vf "$FILTER" \
  -c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -movflags +faststart "$OUT"

echo "تم: $OUT (${DURATION} ثانية، ${WIDTH}x${HEIGHT}، وضع ${MODE})"
