#!/usr/bin/env bash
# ============================================================
# توليد ملف ترجمة SRT من صوت أو فيديو باستخدام Whisper
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   pip install -U openai-whisper
#   FFmpeg (sudo apt install ffmpeg / brew install ffmpeg)
# التشغيل (سطر واحد):
#   bash generate_subtitles.sh input.mp3
#   bash generate_subtitles.sh input.mp4 subs_dir
# اختياري:
#   WHISPER_MODEL=medium bash generate_subtitles.sh input.mp3      (tiny / base / small / medium / large-v3 / turbo)
#   WHISPER_LANG=en bash generate_subtitles.sh input.mp3           (ar / en / أي كود لغة)
#   WHISPER_FORMATS=srt,vtt bash generate_subtitles.sh input.mp3
#   WHISPER_MAX_WIDTH=42 bash generate_subtitles.sh input.mp3      (أقصى طول للسطر قبل ما يتقسم)
# ============================================================
set -euo pipefail

INPUT="${1:?الاستخدام: bash generate_subtitles.sh <ملف صوت أو فيديو> [مجلد الترجمة]}"
OUTDIR="${2:-subtitles}"
MODEL="${WHISPER_MODEL:-small}"
LANG_CODE="${WHISPER_LANG:-ar}"
FORMATS="${WHISPER_FORMATS:-srt}"
MAX_WIDTH="${WHISPER_MAX_WIDTH:-42}"

if ! command -v whisper >/dev/null 2>&1; then
  echo "محتاج تثبت Whisper الأول: pip install -U openai-whisper" >&2
  exit 1
fi
if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "محتاج FFmpeg يكون متثبت عشان Whisper يقرأ الصوت." >&2
  exit 1
fi
if [ ! -f "$INPUT" ]; then
  echo "الملف مش موجود: $INPUT" >&2
  exit 1
fi

mkdir -p "$OUTDIR"

# --task transcribe معناها: اكتب الكلام زي ما هو. متستخدمش translate إلا لو عايز النص إنجليزي.
whisper "$INPUT" \
  --model "$MODEL" \
  --language "$LANG_CODE" \
  --task transcribe \
  --output_format "$FORMATS" \
  --output_dir "$OUTDIR" \
  --max_line_width "$MAX_WIDTH" \
  --max_line_count 2 \
  --verbose False

BASE="$(basename "${INPUT%.*}")"
echo "تم. الملفات في: $OUTDIR"
for f in "$OUTDIR/$BASE".*; do
  [ -f "$f" ] && echo "  - $f"
done
echo "راجع الترجمة بإيدك قبل الحرق: الأسماء والمصطلحات بتطلع غلط أحياناً."
echo "للحرق على الفيديو: bash ../Templates/burn_subtitles.sh video.mp4 \"$OUTDIR/$BASE.srt\""
