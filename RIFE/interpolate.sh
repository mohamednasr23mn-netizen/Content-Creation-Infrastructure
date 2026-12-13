#!/usr/bin/env bash
# ============================================================
# مضاعفة إطارات فيديو (أو سلسلة صور) باستخدام RIFE
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   مجلد Practical-RIFE فيه inference_video.py، والموديل في train_log/
#   git clone https://github.com/hzwer/Practical-RIFE.git
#   pip3 install -r requirements.txt
#   نزّل موديل (4.25 مقترح) وحط *.py و flownet.pkl في train_log/
#
# التشغيل (سطر واحد):
#   bash interpolate.sh input.mp4          # 2x
#   bash interpolate.sh input.mp4 4        # 4x
#   bash interpolate.sh input.mp4 2 out.mp4
#
# اختياري:
#   DIR=/path/to/Practical-RIFE   مكان المستودع (افتراضي .)
#   SCALE=0.5                     للفيديوهات الكبيرة (4K) عشان يخلص بسرعة
#   FPS=60                        تحدّد الإطارات النهائية بنفسك
# ============================================================
set -euo pipefail

INPUT="${1:?الاستخدام: bash interpolate.sh <فيديو أو فولدر صور> [المضاعف] [ملف الناتج]}"
MULTI="${2:-2}"
OUT="${3:-}"
DIR="${DIR:-.}"
SCALE="${SCALE:-}"
FPS="${FPS:-}"

if [ ! -e "$INPUT" ]; then
  echo "المسار مش موجود: $INPUT" >&2
  exit 1
fi

if [ ! -f "$DIR/inference_video.py" ]; then
  cat >&2 <<'MSG'
مش لاقي inference_video.py.
نزّل المستودع: git clone https://github.com/hzwer/Practical-RIFE.git
وبعدين شغّل: DIR=/path/to/Practical-RIFE bash interpolate.sh input.mp4 2
MSG
  exit 1
fi

if [ ! -f "$DIR/train_log/flownet.pkl" ]; then
  echo "تحذير: مش لاقي الموديل في $DIR/train_log/" >&2
  echo "نزّل موديل من صفحة المستودع (4.25 مقترح) وفك الضغط وحط الملفات في train_log/." >&2
fi

if [ -z "$OUT" ]; then
  if [ -d "$INPUT" ]; then
    OUT="interpolated_${MULTI}X.mp4"
  else
    OUT="${INPUT%.*}_${MULTI}X.mp4"
  fi
fi

ARGS=(--multi="$MULTI" --output="$OUT")
if [ -d "$INPUT" ]; then
  ARGS+=(--img="$INPUT")
else
  ARGS+=(--video="$INPUT")
fi
[ -n "$SCALE" ] && ARGS+=(--scale="$SCALE")
[ -n "$FPS" ] && ARGS+=(--fps="$FPS")

echo "بشتغل على: $INPUT  (مضاعف $MULTI)"
( cd "$DIR" && python3 inference_video.py "${ARGS[@]}" )

echo "تم: $OUT"
echo "لو الحركة فيها قطع في مشهد سريع، جرّب مضاعف 2 بدل 4، أو اقصر المشهد."
