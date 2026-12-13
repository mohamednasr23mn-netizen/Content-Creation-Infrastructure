#!/usr/bin/env bash
# ============================================================
# إزالة الخلفية من صورة أو فولدر صور باستخدام rembg
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   pip install "rembg[cpu,cli]"        (أو "rembg[gpu,cli]" لو عندك كارت Nvidia)
#
# التشغيل (سطر واحد):
#   bash cutout.sh product.png
#   bash cutout.sh product.png cut.png
#   bash cutout.sh shots/               # فولدر كامل
#
# اختياري:
#   MODEL=birefnet-general   اسم الموديل (افتراضي u2net)
#   ALPHA=1                  alpha matting للحواف والشعر
#   MASK=1                   يطلع الماسك بس (أبيض وأسود)
#   PPM=1                    ماسك ثنائي صارم (من غير شفافية جزئية)
#   BGC=white                خلفية بلون بدل الشفافية
#   EXTRAS='{"...":"..."}'   بارامترات زيادة بصيغة JSON
# ============================================================
set -euo pipefail

INPUT="${1:?الاستخدام: bash cutout.sh <صورة أو فولدر> [ملف الناتج]}"
OUT="${2:-}"
MODEL="${MODEL:-u2net}"
ALPHA="${ALPHA:-0}"
MASK="${MASK:-0}"
PPM="${PPM:-0}"
BGC="${BGC:-}"
EXTRAS="${EXTRAS:-}"

if ! command -v rembg >/dev/null 2>&1; then
  cat >&2 <<'MSG'
محتاج rembg يكون متثبت.
  CPU:  pip install "rembg[cpu,cli]"
  GPU:  pip install "rembg[gpu,cli]"   (مع onnxruntime-gpu و CUDA)
MSG
  exit 1
fi

ARGS=(-m "$MODEL")
[ "$ALPHA" = "1" ] && ARGS+=(-a)
[ "$MASK" = "1" ] && ARGS+=(-om)
[ "$PPM" = "1" ] && ARGS+=(-ppm)
[ -n "$BGC" ] && ARGS+=(-bgc "$BGC")
[ -n "$EXTRAS" ] && ARGS+=(-x "$EXTRAS")

if [ -d "$INPUT" ]; then
  OUT="${OUT:-${INPUT%/}_cutout}"
  echo "بشتغل على الفولدر: $INPUT  →  $OUT"
  rembg p "${ARGS[@]}" "$INPUT" "$OUT"
else
  OUT="${OUT:-${INPUT%.*}.out.png}"
  echo "بشتغل على: $INPUT  →  $OUT"
  rembg i "${ARGS[@]}" "$INPUT" "$OUT"
fi

echo "تم: $OUT"
echo "لو الحواف فيها هالة من لون الخلفية، جرّب ALPHA=1. ولو الحواف ناعمة أوي، جرّب PPM=1."
