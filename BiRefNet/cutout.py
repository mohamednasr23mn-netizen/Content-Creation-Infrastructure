#!/usr/bin/env python3
# ============================================================
# قص الموضوع من صورة أو فولدر صور باستخدام BiRefNet
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   pip install -r https://raw.githubusercontent.com/ZhengPeng7/BiRefNet/main/requirements.txt
#   pip install transformers
#
# التشغيل (سطر واحد):
#   python cutout.py product.jpg
#   python cutout.py product.jpg cut.png
#   python cutout.py shots/                # فولدر كامل
#
# اختياري:
#   --model ZhengPeng7/BiRefNet            # موديل تاني من نفس العيلة
#   --mask                                 # الماسك بس (أبيض وأسود)
#   --bg white                             # خلفية بلون بدل الشفافية
#   --device cuda|cpu|mps                  # افتراضي: أول جهاز متاح
#   --half                                 # fp16 على الكارت (أسرع وأخف)
#   --ext png                              # امتداد المخرجات
# ============================================================
import argparse
import sys
from pathlib import Path

import torch
from PIL import Image, ImageOps
from torchvision import transforms

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".bmp", ".tif", ".tiff"}
SIZE = (1024, 1024)
COLORS = {
    "white": (255, 255, 255),
    "black": (0, 0, 0),
    "gray": (128, 128, 128),
    "green": (0, 255, 0),
    "blue": (0, 0, 255),
    "red": (255, 0, 0),
}


def parse_color(value):
    if not value:
        return None
    key = value.strip().lower()
    if key in COLORS:
        return COLORS[key]
    if key.startswith("#") and len(key) == 7:
        return tuple(int(key[i:i + 2], 16) for i in (1, 3, 5))
    sys.exit(f"لون مش معروف: {value} (استخدم white/black/gray/green/blue/red أو #RRGGBB)")


def pick_device(name):
    if name:
        return name
    if torch.cuda.is_available():
        return "cuda"
    if getattr(torch.backends, "mps", None) and torch.backends.mps.is_available():
        return "mps"
    return "cpu"


def load_model(model_id, device, half):
    from transformers import AutoModelForImageSegmentation

    torch.set_float32_matmul_precision("high")
    print(f"بحمّل الموديل: {model_id}  (أول مرة بينزّل الأوزان، خد وقتك)")
    model = AutoModelForImageSegmentation.from_pretrained(
        model_id, trust_remote_code=True
    )
    model.eval().to(device)
    if half and device == "cuda":
        model.half()
    return model


def cut(model, image, device, half):
    """بيرجّع ماسك بمقاس الصورة الأصلية (L mode)."""
    img = ImageOps.exif_transpose(image).convert("RGB")
    w, h = img.size
    tf = transforms.Compose([
        transforms.Resize(SIZE),
        transforms.ToTensor(),
        transforms.Normalize([0.485, 0.456, 0.406], [0.229, 0.224, 0.225]),
    ])
    batch = tf(img).unsqueeze(0).to(device)
    if half and device == "cuda":
        batch = batch.half()
    with torch.no_grad():
        pred = model(batch)[-1].sigmoid().float().cpu()[0].squeeze()
    return transforms.ToPILImage()(pred).resize((w, h), Image.BILINEAR)


def save_result(image, mask, out_path, bg=None, mask_only=False):
    if mask_only:
        mask.save(out_path)
        return
    img = ImageOps.exif_transpose(image).convert("RGB")
    if bg:
        canvas = Image.new("RGB", img.size, bg)
        canvas.paste(img, (0, 0), mask)
        canvas.save(out_path)
    else:
        rgba = img.convert("RGBA")
        rgba.putalpha(mask)
        rgba.save(out_path)


def main():
    ap = argparse.ArgumentParser(
        description="قص الموضوع من صورة أو فولدر صور باستخدام BiRefNet"
    )
    ap.add_argument("input", help="صورة أو فولدر صور")
    ap.add_argument("output", nargs="?", help="ملف أو فولدر الناتج (اختياري)")
    ap.add_argument("--model", default="ZhengPeng7/BiRefNet",
                    help="موديل HuggingFace (افتراضي ZhengPeng7/BiRefNet)")
    ap.add_argument("--mask", action="store_true", help="الماسك بس، من غير الصورة")
    ap.add_argument("--bg", default="", help="خلفية بلون بدل الشفافية: white, black, #RRGGBB")
    ap.add_argument("--device", default="", help="cuda أو cpu أو mps")
    ap.add_argument("--half", action="store_true", help="fp16 على الكارت")
    ap.add_argument("--ext", default="png", help="امتداد المخرجات (افتراضي png)")
    args = ap.parse_args()

    src = Path(args.input).expanduser()
    if not src.exists():
        sys.exit(f"مش لاقي: {src}")

    bg = parse_color(args.bg)
    ext = args.ext.lower().lstrip(".")
    device = pick_device(args.device)
    print(f"الجهاز: {device}")
    model = load_model(args.model, device, args.half)

    if src.is_dir():
        files = sorted(p for p in src.iterdir() if p.suffix.lower() in IMAGE_EXTS)
        if not files:
            sys.exit(f"مفيش صور في: {src}")
        out_dir = Path(args.output).expanduser() if args.output else src.with_name(src.name.rstrip("/") + "_cutout")
        out_dir.mkdir(parents=True, exist_ok=True)
        print(f"بشتغل على {len(files)} صورة  →  {out_dir}")
        for i, path in enumerate(files, 1):
            try:
                with Image.open(path) as img:
                    mask = cut(model, img, device, args.half)
                    save_result(img, mask, out_dir / f"{path.stem}.{ext}", bg, args.mask)
                print(f"  [{i}/{len(files)}] {path.name}")
            except Exception as exc:
                print(f"  [{i}/{len(files)}] {path.name}  فشلت: {exc}", file=sys.stderr)
        print(f"تم: {out_dir}")
        return

    out_path = Path(args.output).expanduser() if args.output else src.with_suffix(f".out.{ext}")
    with Image.open(src) as img:
        mask = cut(model, img, device, args.half)
        save_result(img, mask, out_path, bg, args.mask)
    print(f"تم: {out_path}")
    if not args.mask and not bg:
        print("لو الحواف فيها هالة من لون الخلفية، جرّب --model ZhengPeng7/BiRefNet-matting.")


if __name__ == "__main__":
    main()
