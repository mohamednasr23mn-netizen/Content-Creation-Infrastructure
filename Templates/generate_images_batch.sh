#!/usr/bin/env bash
# ============================================================
# توليد صور دفعة واحدة من ملف فيه برومبت في كل سطر
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   1) Stable Diffusion WebUI شغال ومفتوح على المنفذ 7860
#      (شغّله بـ --api عشان يفتح الـ API)
#   2) ملف prompts.txt فيه برومبت في كل سطر، والسطور اللي بتبدأ بـ # بتتجاهل
# التشغيل (سطر واحد):
#   bash generate_images_batch.sh prompts.txt
# اختياري:
#   SD_API=http://127.0.0.1:7860 STEPS=30 WIDTH=768 HEIGHT=1344 bash generate_images_batch.sh prompts.txt out
#   NEGATIVE="blurry, text, watermark" bash generate_images_batch.sh prompts.txt
# ============================================================
set -euo pipefail

PROMPTS="${1:?الاستخدام: bash generate_images_batch.sh <ملف البرومبت> [مجلد الناتج]}"
OUTDIR="${2:-images_out}"
API="${SD_API:-http://127.0.0.1:7860}"
STEPS="${STEPS:-25}"
WIDTH="${WIDTH:-512}"
HEIGHT="${HEIGHT:-512}"
NEGATIVE="${NEGATIVE:-blurry, low quality, text, watermark}"

if [ ! -f "$PROMPTS" ]; then
  echo "ملف البرومبت مش موجود: $PROMPTS" >&2
  exit 1
fi

mkdir -p "$OUTDIR"

python3 - "$PROMPTS" "$OUTDIR" "$API" "$STEPS" "$WIDTH" "$HEIGHT" "$NEGATIVE" <<'PY'
import base64
import json
import os
import sys
import urllib.request

prompts_file, outdir, api, steps, width, height, negative = sys.argv[1:8]

prompts = []
with open(prompts_file, encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if line and not line.startswith("#"):
            prompts.append(line)

if not prompts:
    sys.exit("ملف البرومبت فاضي.")

print(f"عدد البرومبتات: {len(prompts)}")
for i, prompt in enumerate(prompts, start=1):
    payload = {
        "prompt": prompt,
        "negative_prompt": negative,
        "steps": int(steps),
        "width": int(width),
        "height": int(height),
    }
    req = urllib.request.Request(
        api.rstrip("/") + "/sdapi/v1/txt2img",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(req, timeout=900) as resp:
            result = json.loads(resp.read().decode("utf-8"))
    except Exception as exc:
        print(f"[{i}/{len(prompts)}] فشل: {exc}")
        continue

    for j, image in enumerate(result.get("images", []), start=1):
        raw = image.split(",", 1)[-1]
        path = os.path.join(outdir, f"{i:03d}_{j}.png")
        with open(path, "wb") as out:
            out.write(base64.b64decode(raw))
        print(f"[{i}/{len(prompts)}] تم: {path}")

print("خلصت. الصور في المجلد:", outdir)
PY
