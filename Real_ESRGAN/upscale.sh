#!/usr/bin/env bash
# ============================================================
# تكبير صورة أو فيديو باستخدام Real-ESRGAN
# ------------------------------------------------------------
# المطلوب قبل التشغيل (واحد من الاتنين يكفي):
#   1) نسخة بايثون: مجلد Real-ESRGAN فيه inference_realesrgan.py
#      (شغّل السكريبت من جوه المجلد، أو حدّد PY_DIR=/path/to/Real-ESRGAN)
#   2) نسخة تنفيذية: realesrgan-ncnn-vulkan في الـ PATH
#      (أو حدّد NCNN_BIN=/path/to/realesrgan-ncnn-vulkan)
#
# التشغيل (سطر واحد):
#   bash upscale.sh still.png
#   bash upscale.sh clip.mp4 clip_2x.mp4
#
# اختياري:
#   SCALE=2              مقاس التكبير النهائي (افتراضي 2)
#   MODEL=RealESRGAN_x4plus   اسم موديل نسخة بايثون
#   TILE=256             للكروت اللي ذاكرتها قليلة (0 = من غير تقسيم)
#   FACE=1               تحسين الوشوش (نسخة بايثون بس)
#   MODE=python|ncnn     (افتراضي auto: بيختار اللي متاح)
#   PY_DIR=/path/to/Real-ESRGAN
#   CRF=18               جودة إعادة ترميز الفيديو
# ============================================================
set -euo pipefail

INPUT="${1:?الاستخدام: bash upscale.sh <صورة أو فيديو> [ملف الناتج]}"
OUT="${2:-}"
SCALE="${SCALE:-2}"
MODEL="${MODEL:-RealESRGAN_x4plus}"
TILE="${TILE:-0}"
FACE="${FACE:-0}"
MODE="${MODE:-auto}"
PY_DIR="${PY_DIR:-.}"
NCNN_BIN="${NCNN_BIN:-realesrgan-ncnn-vulkan}"
CRF="${CRF:-18}"

if [ ! -e "$INPUT" ]; then
  echo "المسار مش موجود: $INPUT" >&2
  exit 1
fi

# اختيار الطريقة
if [ "$MODE" = "auto" ]; then
  if command -v "$NCNN_BIN" >/dev/null 2>&1; then
    MODE="ncnn"
  elif [ -f "$PY_DIR/inference_realesrgan.py" ]; then
    MODE="python"
  else
    cat >&2 <<'MSG'
مش لاقي أي نسخة من Real-ESRGAN.
نسخة بايثون: git clone https://github.com/xinntao/Real-ESRGAN.git ثم شغّل السكريبت من جواه
نسخة تنفيذية: نزّل realesrgan-ncnn-vulkan من صفحة الإصدارات وحطه في الـ PATH
MSG
    exit 1
  fi
fi

# اسم موديل نسخة ncnn مختلف عن اسم موديل نسخة بايثون
ncnn_model() {
  case "$1" in
    RealESRGAN_x4plus) echo "realesrgan-x4plus" ;;
    RealESRGAN_x4plus_anime_6B) echo "realesrgan-x4plus-anime" ;;
    realesr-animevideov3) echo "realesr-animevideov3" ;;
    *) echo "realesrgan-x4plus" ;;
  esac
}

is_video() {
  case "${1,,}" in
    *.mp4|*.mov|*.mkv|*.avi|*.webm|*.m4v) return 0 ;;
    *) return 1 ;;
  esac
}

upscale_image() {
  local src="$1" dst="$2"
  if [ "$MODE" = "ncnn" ]; then
    local extra=()
    [ "$TILE" != "0" ] && extra+=(-t "$TILE")
    "$NCNN_BIN" -i "$src" -o "$dst" -n "$(ncnn_model "$MODEL")" -s "$SCALE" "${extra[@]}"
  else
    local extra=()
    [ "$TILE" != "0" ] && extra+=(--tile "$TILE")
    [ "$FACE" = "1" ] && extra+=(--face_enhance)
    local outdir
    outdir="$(dirname "$dst")"
    ( cd "$PY_DIR" && python3 inference_realesrgan.py -n "$MODEL" -i "$src" -o "$outdir" \
        --outscale "$SCALE" --ext png "${extra[@]}" )
    # سكريبت بايثون بيسمّي الناتج <الاسم>_out.png، فنعيد تسميته للاسم اللي طلبته
    local produced="${outdir}/$(basename "${src%.*}")_out.png"
    [ "$produced" != "$dst" ] && mv -f "$produced" "$dst"
  fi
}

upscale_video() {
  local src="$1" dst="$2"
  if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
    echo "محتاج ffmpeg و ffprobe للفيديو. ثبّتهم الأول (brew install ffmpeg أو apt install ffmpeg)." >&2
    exit 1
  fi

  local tmp
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' RETURN
  mkdir -p "$tmp/in" "$tmp/out"

  echo "1/3 استخراج الإطارات..."
  ffmpeg -loglevel error -i "$src" -qscale:v 1 "$tmp/in/%06d.png"

  echo "2/3 تكبير الإطارات (ده الجزء اللي بياخد وقت)..."
  if [ "$MODE" = "ncnn" ]; then
    local extra=()
    [ "$TILE" != "0" ] && extra+=(-t "$TILE")
    "$NCNN_BIN" -i "$tmp/in" -o "$tmp/out" -n "$(ncnn_model "$MODEL")" -s "$SCALE" "${extra[@]}"
    PATTERN="%06d.png"
  else
    local extra=()
    [ "$TILE" != "0" ] && extra+=(--tile "$TILE")
    [ "$FACE" = "1" ] && extra+=(--face_enhance)
    ( cd "$PY_DIR" && python3 inference_realesrgan.py -n "$MODEL" -i "$tmp/in" -o "$tmp/out" \
        --outscale "$SCALE" --ext png --suffix out "${extra[@]}" )
    PATTERN="%06d_out.png"
  fi

  local fps
  fps="$(ffprobe -v error -select_streams v:0 -show_entries stream=r_frame_rate -of csv=p=0 "$src")"
  echo "3/3 تركيب الفيديو على $fps إطار/ثانية..."
  ffmpeg -loglevel error -y -framerate "$fps" -i "$tmp/out/$PATTERN" -i "$src" \
    -map 0:v:0 -map 1:a? -c:v libx264 -crf "$CRF" -pix_fmt yuv420p -c:a copy -shortest "$dst"
}

if is_video "$INPUT"; then
  OUT="${OUT:-${INPUT%.*}_${SCALE}x.mp4}"
  upscale_video "$INPUT" "$OUT"
else
  OUT="${OUT:-${INPUT%.*}_${SCALE}x.png}"
  upscale_image "$INPUT" "$OUT"
fi

echo "تم: $OUT"
echo "لو الكارت صغير وطلع خطأ ذاكرة، جرّب TILE=256 أو TILE=128."
