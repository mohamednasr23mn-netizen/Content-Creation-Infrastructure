# BEN2: قص الموضوع بدقة الحواف والشعر (Background Erase Network)

موديل بيفصل الموضوع عن الخلفية، وطريقته إنه بيقص مرة أولى، وبعدين بيبعت البكسلات اللي مش واثق فيها لشبكة تانية تصححها. البكسلات دي بالظبط هي اللي في الشعر والفرو والحواف، فالمخرج بيطلع نضيف من غير ما تحتاج تعديل بإيدك.

## بيعمل إيه

- يفصل الموضوع عن الخلفية ويرجّعلك PNG بخلفية شفافة على طول، أو الماسك لوحده.
- **مرحلة تصحيح زيادة** (`refine_foreground=True`): بتراجع الحواف تاني، وبتاخد وقت أطول شوية، بس بتفرق في الشعر.
- بيشتغل على صور 4K، مش بس 1024.
- فيه قص للفيديو جاهز جوه المكتبة (`segment_video`)، إطار ورا إطار، ويطلع فيديو بخلفية شفافة (webm) أو بخلفية بلون.
- دفعة صور في مرة واحدة (`model.inference([img1, img2])`)، والمكتبة بتقول متعديش 3 صور في الدفعة على كارت عادي.
- أوزان ONNX موجودة على نفس صفحة الموديل، لو عايز تشغله من غير PyTorch.
- محلي بالكامل، من غير مفتاح ولا حساب.

## ليه أحسن من u2net في الحواف والشعر

- **المرحلة التانية (CGM):** الموديل مش بيحاول يطلع الماسك مرة واحدة. بيطلع تقدير، ويحدد البكسلات اللي ثقته فيها قليلة (شعر رفيع، حواف شفافة، وبر)، ويبعت الجزء ده لشبكة تصحيح مخصوصة. u2net بيطلع ماسك واحد على طول، فالبكسلات المشكوك فيها بتطلع إما داخل أو خارج، وده اللي بيعمل الحواف المتقطعة والهالة.
- **تدريب على الشعر:** اتدرب على DIS5K ومعاه 22 ألف صورة سيجمنتيشن من عند الشركة، وبيقولوا صريح إن تحسين الشعر ومعالجة 4K هو اللي بيركزوا عليه.
- **دقة أعلى:** بيشتغل على دقة عالية بدون ما يحتاج تقسيم الصورة، فالشعر الطويل اللي بياخد نص الكادر بيطلع خصلة خصلة.
- **الثمن:** الأوزان 381 ميجا، ومحتاج كارت شاشة للسرعة. rembg أخف بكتير وأسرع، بس أقل في الحواف.

## التثبيت (لينكس وماك)

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -U pip

# المكتبة نفسها (بتنزّل torch و timm و huggingface_hub معاها)
pip install "git+https://github.com/PramaLLC/BEN2.git"
```

الأوزان بتنزل لوحدها أول مرة (381 ميجا تقريباً) من HuggingFace وتتخزن في `~/.cache/huggingface/`.

لو عايز تثبت من نسخة محلية من المستودع:

```bash
git clone https://github.com/PramaLLC/BEN2.git
cd BEN2
pip install -e .
```

## مثال شغال

```bash
# صورة واحدة → product.out.png جنب الأصل
python cutout.py product.jpg

# أو بالسكريبت وتحدد الناتج بنفسك
python cutout.py product.jpg product_cut.png

# فولدر كامل → shots_cutout/
python cutout.py shots/
```

## وصفات جاهزة

```bash
# 1) شعر أو فرو: شغّل مرحلة التصحيح
python cutout.py hair.jpg --refine

# 2) ماسك أبيض وأسود، للـ ControlNet أو للمونتاج
python cutout.py shot.jpg --mask

# 3) خلفية بيضا بدل الشفافية، لمنتج على صفحة
python cutout.py product.jpg --bg white

# 4) من غير كارت شاشة
python cutout.py shot.jpg --device cpu

# 5) صورة 4K
python cutout.py big.png --refine

# 6) من بايثون، لو هتدمجها في سكريبت تاني
python3 - <<'PY'
import torch
from PIL import Image
from ben2 import BEN_Base

device = "cuda" if torch.cuda.is_available() else "cpu"
model = BEN_Base.from_pretrained("PramaLLC/BEN2").to(device).eval()
img = Image.open("in.jpg")
fg = model.inference(img, refine_foreground=True)   # RGBA
fg.save("out.png")
PY

# 7) فيديو بخلفية شفافة
python3 - <<'PY'
import torch
from ben2 import BEN_Base

model = BEN_Base.from_pretrained("PramaLLC/BEN2").to("cuda" if torch.cuda.is_available() else "cpu").eval()
model.segment_video(
    video_path="clip.mp4",
    output_path="./",
    fps=0,                 # 0 = نفس معدل الفيديو الأصلي
    refine_foreground=False,
    batch=1,
    webm=True,             # True = خلفية شفافة، False = خلفية بلون
)
PY
```

## مكانه في الخط

```
script → voice → visuals → subtitles → assembly
                    ↑
               BEN2 هنا
```

- بعد توليد الصورة وقبل التركيب: افصل الموضوع عن الخلفية، وحط كل طبقة لوحدها.
- في مشهد فيه حركة: الموضوع في طبقة والخلفية في طبقة تانية، وتحرّك كل واحدة بسرعة مختلفة (parallax).
- في الفيديو: `segment_video` بيطلعلك الفيديو بخلفية شفافة مرة واحدة، وده بيوفر عليك لف إطارات + قص + تركيب.

## ملاحظات

- **كارت الشاشة:** الموديل بيستخدم fp16 تلقائياً لما يلاقي كارت، وعلى المعالج بيشتغل بـ float32 (الكود فيه مسار مخصوص للـ CPU). على كارت عادي متعديش 3 صور في الدفعة، المكتبة نفسها بتقول كده.
- **من غير كارت:** بيشتغل، بس الصورة بتاخد من عشرات الثواني لدقيقة تقريباً، و`--refine` بيضاعف الوقت. للفولدرات الكبيرة، الكارت بيفرق جداً.
- **4K:** بياخد ذاكرة أكتر بكتير من 1024. لو الكارت صغير، صغّر الصورة قبل القص أو اشتغل على 1080p.
- **أول تشغيل** بينزّل الأوزان، فبياخد وقت أطول من التشغيلات اللي بعده.
- المخرجات PNG دايمًا (RGBA). لو عايز JPG، حوّل بعد القص.
- الشركة بتبيع نسخة "commercial" وAPI على موقعها. انت مش محتاجهم: النسخة المفتوحة اللي هنا شغالة محلي بالكامل.

## الترخيص

**MIT.** ده اللي اتأكدت منه من المصدر نفسه:

- ملف `LICENSE` في المستودع: `MIT License` و`Copyright (c) 2025 Prama LLC`.
- كارت الموديل على HuggingFace فيه `license: mit`.
- `setup.py` بتاع المكتبة مصنّف نفسه `License :: OSI Approved :: MIT License`.

يعني الكود والأوزان الاتنين MIT: استخدام تجاري وتعديل وإعادة توزيع مسموح، بشرط ذكر حقوق النشر والنص.

المستودع: https://github.com/PramaLLC/BEN2
الموديل: https://huggingface.co/PramaLLC/BEN2
الورقة البحثية: https://arxiv.org/abs/2501.06230
