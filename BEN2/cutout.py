#!/usr/bin/env python3
# ============================================================
# قص الموضوع من صورة أو فولدر صور باستخدام BEN2
# ------------------------------------------------------------
# المطلوب قبل التشغيل:
#   pip install "git+https://github.com/PramaLLC/BEN2.git"
#
# التشغيل (سطر واحد):
#   python cutout.py product.jpg
#   python cutout.py product.jpg cut.png
#   python cutout.py shots/                # فولدر كامل
#
# اختياري:
#   --refine                               # مرحلة تصحيح الحواف (أبطأ وأنضف للشعر)
#   --mask                                 # الماسك بس (أبيض وأسود)
#   --bg white                             # خلفية بلون بدل الشفافية
#   --device cuda|cpu                      # افتراضي: أول جهاز متاح
#   --ext png                              # امتداد المخرجات
# ============================================================
import argparse
import sys
from pathlib import Path

import torch
from PIL import Image, ImageOps

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".bmp", ".tif", ".tiff"}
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
    return "cuda" if torch.cuda.is_available() else "cpu"


def load_model(device):
    from ben2 import BEN_Base

    print("بحمّل موديل BEN2  (أول مرة بينزّل الأوزان، خد وقتك)")
    model = BEN_Base.from_pretrained("PramaLLC/BEN2")
    return model.to(device).eval()


def cut(model, image, refine):
    """بيرجّع صورة RGBA، والماسك هو الـ alpha بتاعها."""
    img = ImageOps.exif_transpose(image).convert("RGB")
    return model.inference(img, refine_foreground=refine)


def save_result(fg, out_path, bg=None, mask_only=False):
    mask = fg.getchannel("A")
    if mask_only:
        mask.save(out_path)
        return
    if bg:
        canvas = Image.new("RGB", fg.size, bg)
        canvas.paste(fg.convert("RGB"), (0, 0), mask)
        canvas.save(out_path)
    else:
        fg.save(out_path)


def main():
    ap = argparse.ArgumentParser(
        description="قص الموضوع من صورة أو فولدر صور باستخدام BEN2"
    )
    ap.add_argument("input", help="صورة أو فولدر صور")
    ap.add_argument("output", nargs="?", help="ملف أو فولدر الناتج (اختياري)")
    ap.add_argument("--refine", action="store_true",
                    help="مرحلة تصحيح الحواف (أبطأ، أحسن للشعر)")
    ap.add_argument("--mask", action="store_true", help="الماسك بس، من غير الصورة")
    ap.add_argument("--bg", default="", help="خلفية بلون بدل الشفافية: white, black, #RRGGBB")
    ap.add_argument("--device", default="", help="cuda أو cpu")
    ap.add_argument("--ext", default="png", help="امتداد المخرجات (افتراضي png)")
    args = ap.parse_args()

    src = Path(args.input).expanduser()
    if not src.exists():
        sys.exit(f"مش لاقي: {src}")

    bg = parse_color(args.bg)
    ext = args.ext.lower().lstrip(".")
    device = pick_device(args.device)
    print(f"الجهاز: {device}")
    model = load_model(device)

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
                    fg = cut(model, img, args.refine)
                save_result(fg, out_dir / f"{path.stem}.{ext}", bg, args.mask)
                print(f"  [{i}/{len(files)}] {path.name}")
            except Exception as exc:
                print(f"  [{i}/{len(files)}] {path.name}  فشلت: {exc}", file=sys.stderr)
        print(f"تم: {out_dir}")
        return

    out_path = Path(args.output).expanduser() if args.output else src.with_suffix(f".out.{ext}")
    with Image.open(src) as img:
        fg = cut(model, img, args.refine)
    save_result(fg, out_path, bg, args.mask)
    print(f"تم: {out_path}")
    if not args.refine:
        print("لو الحواف فيها شعر متقطع، جرّب --refine.")


if __name__ == "__main__":
    main()
