#!/usr/bin/env bash
# ============================================================
# تحويل صوت أو فيديو لملف ترجمة SRT باستخدام faster-whisper
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   pip install faster-whisper
# التشغيل (سطر واحد):
#   bash audio_to_srt.sh input.mp3
#   bash audio_to_srt.sh input.mp4 out.srt
# اختياري:
#   WHISPER_MODEL=medium bash audio_to_srt.sh input.mp3   (small / medium / large-v3)
#   WHISPER_LANG=ar bash audio_to_srt.sh input.mp3        (ar / en / auto)
# ============================================================
set -euo pipefail

INPUT="${1:?الاستخدام: bash audio_to_srt.sh <الملف الصوت أو الفيديو> [ملف الترجمة]}"
OUTPUT="${2:-${INPUT%.*}.srt}"
MODEL="${WHISPER_MODEL:-small}"
LANG_CODE="${WHISPER_LANG:-auto}"

if ! command -v python3 >/dev/null 2>&1; then
  echo "محتاج python3 يكون متثبت." >&2
  exit 1
fi

python3 - "$INPUT" "$OUTPUT" "$MODEL" "$LANG_CODE" <<'PY'
import sys

try:
    from faster_whisper import WhisperModel
except ImportError:
    sys.exit("محتاج تثبت faster-whisper الأول: pip install faster-whisper")

src, out, model_size, lang = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]

# device=auto يعني هيختار كارت الشاشة لو موجود، وإلا هيشتغل على المعالج
model = WhisperModel(model_size, device="auto", compute_type="int8")
segments, info = model.transcribe(
    src,
    language=None if lang in ("", "auto") else lang,
    vad_filter=True,          # يشيل الصمت
    beam_size=5,
)

def ts(seconds: float) -> str:
    h = int(seconds // 3600)
    m = int(seconds % 3600 // 60)
    s = int(seconds % 60)
    ms = int(round((seconds - int(seconds)) * 1000))
    if ms == 1000:
        s, ms = s + 1, 0
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}"

count = 0
with open(out, "w", encoding="utf-8") as f:
    for i, seg in enumerate(segments, start=1):
        text = seg.text.strip()
        if not text:
            continue
        f.write(f"{i}\n{ts(seg.start)} --> {ts(seg.end)}\n{text}\n\n")
        count += 1

print(f"تم إنشاء {out} بعدد {count} سطر ترجمة.")
print(f"اللغة المكتشفة: {info.language} (ثقة {info.language_probability:.2f})")
PY
