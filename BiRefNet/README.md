# BiRefNet: قص الموضوع بدقة الحواف والشعر

موديل بيفصل الموضوع عن الخلفية، ومتعمول مخصوص للمهمة دي (Dichotomous Image Segmentation). بيشتغل على دقة 1024×1024، وبيقرأ الصورة في اتجاهين ويرجع يقارنهم ببعض، فالنتيجة على الشعر والفرو والحواف الرفيعة أدق بكتير من u2net اللي rembg بيستخدمه افتراضياً.

## بيعمل إيه

- يفصل الموضوع عن الخلفية ويرجّعلك PNG بخلفية شفافة، أو الماسك لوحده لو انت محتاجه.
- بيشتغل على دقة 1024×1024، وفيه نسخة `BiRefNet_HR` على 2048×2048، ونسخة `BiRefNet_dynamic` بتتعامل مع أي مقاس.
- نسخ جاهزة لكل حالة: `BiRefNet` للاستخدام العام، `BiRefNet-portrait` للبورتريه، `BiRefNet-matting` للحواف الناعمة زي الشعر.
- دفعة كاملة على فولدر صور بالسكريبت اللي في نفس المجلد (`cutout.py`).
- بيطلع الماسك كمان، وده اللي تحتاجه لو هتستخدمه في ControlNet أو تحط عليه خلفية في المونتاج.
- بيشتغل من بايثون بسطرين، محلي بالكامل، من غير مفتاح ولا حساب.

## ليه أحسن من u2net في الحواف والشعر

- **الدقة:** u2net بياخد الصورة على حوالي 320×320. BiRefNet بياخدها 1024×1024، يعني عشر أضعاف البكسلات تقريباً. شعر رفيع أو وبر فرو بيتحول لخط رمادي واحد في الأولى، وفي التانية بيتقري كخصلات منفصلة.
- **القراءة في اتجاهين:** الموديل بيطلع تقدير مبدئي، وبعدين بيستخدم الصورة الأصلية كمرجع في اتجاهين (من الموضوع للخلفية والعكس) ويصحح على الأساس ده. التصحيح ده هو اللي بيرجّع الحواف الحقيقية بدل الهالة اللي بتفضل حوالين الموضوع.
- **تدريب على الشعر:** جزء من تدريبه على بيانات ماتنج للبشر (P3M-10k و humans)، فالشعر والبورتريه من الحاجات اللي بيتصرف فيها أحسن من موديلات الخلفية العامة.
- **الثمن:** أبطأ وأتقل. الأوزان 444 ميجا، ومحتاج كارت شاشة عشان تشتغل بسرعة معقولة. rembg أخف وأسرع بكتير، بس حوافه أقل نضافة.

## التثبيت (لينكس وماك)

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -U pip

# مكتبات الموديل (فيها torch و torchvision و timm وغيرهم)
pip install -r https://raw.githubusercontent.com/ZhengPeng7/BiRefNet/main/requirements.txt

# transformers عشان تحمّل الأوزان من HuggingFace بسطر واحد
pip install transformers
```

الأوزان بتنزل لوحدها أول مرة (444 ميجا تقريباً) وتتخزن في `~/.cache/huggingface/`، فمش محتاج تنزلها بإيدك. لو السيرفر من غير إنترنت وقت التشغيل، شغّل أي صورة مرة واحدة وانت متصل عشان الكاش يتملى.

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
# 1) ماسك أبيض وأسود، للـ ControlNet أو للمونتاج
python cutout.py shot.jpg --mask

# 2) خلفية بيضا بدل الشفافية، لمنتج على صفحة
python cutout.py product.jpg --bg white

# 3) بورتريه: النسخة المخصوصة للوشوش
python cutout.py portrait.jpg --model ZhengPeng7/BiRefNet-portrait

# 4) شعر أو فرو: نسخة الماتنج
python cutout.py hair.jpg --model ZhengPeng7/BiRefNet-matting

# 5) صورة كبيرة 2K أو 4K: النسخة HR
python cutout.py big.png --model ZhengPeng7/BiRefNet_HR

# 6) من غير كارت شاشة، على المعالج
python cutout.py shot.jpg --device cpu

# 7) من بايثون، لو هتدمجها في سكريبت تاني
python3 - <<'PY'
from PIL import Image
from torchvision import transforms
from transformers import AutoModelForImageSegmentation
import torch

model = AutoModelForImageSegmentation.from_pretrained(
    "ZhengPeng7/BiRefNet", trust_remote_code=True
).eval()
img = Image.open("in.jpg").convert("RGB")
tf = transforms.Compose([
    transforms.Resize((1024, 1024)),
    transforms.ToTensor(),
    transforms.Normalize([0.485, 0.456, 0.406], [0.229, 0.224, 0.225]),
])
with torch.no_grad():
    pred = model(tf(img).unsqueeze(0))[-1].sigmoid().cpu()[0].squeeze()
mask = transforms.ToPILImage()(pred).resize(img.size)
img.putalpha(mask)
img.save("out.png")
PY

# 8) لو عندك rembg متثبت أصلاً: نفس الموديل متاح جواه من غير تثبيت جديد
MODEL=birefnet-general bash ../rembg/cutout.sh shots/
```

## مكانه في الخط

```
script → voice → visuals → subtitles → assembly
                    ↑
              BiRefNet هنا
```

- بعد توليد الصورة وقبل التركيب: افصل الموضوع عن الخلفية، وحط كل طبقة لوحدها.
- في مشهد فيه حركة: الموضوع في طبقة والخلفية في طبقة تانية، وتحرّك كل واحدة بسرعة مختلفة (parallax).
- لو هتحط الموضوع على خلفية تانية، خد الماسك (`--mask`) واستخدمه في التركيب بدل ما تعتمد على الشفافية بس.

## ملاحظات

- **كارت الشاشة:** استهلاك الذاكرة حوالي 5.5 جيجا على 1024×1024. بنسخة fp16 بينزل لحوالي 3.45 جيجا وبيوصل 17 إطار في الثانية على 4090، والفرق في الجودة مش محسوس. السكريبت بيستخدم fp16 لوحده لما يلاقي كارت (`--half` بيجبره).
- **من غير كارت:** بيشتغل على المعالج برضه، بس الصورة بتاخد من عشرات الثواني لدقيقة تقريباً، والفولدر الكبير ياخد وقت. خليك على `--device cpu` لو عندك كارت مش متوافق أو على ماك قديم.
- **ماك:** لو حصل خطأ على MPS، شغّل بـ `--device cpu`. بعض العمليات في الموديل مش متدعومة على MPS في كل إصدارات torch.
- **أول تشغيل** بينزّل الأوزان، فبياخد وقت أطول من التشغيلات اللي بعده.
- **متلخبطش بينه وبين RMBG-2.0:** الموديل ده (`briaai/RMBG-2.0`) اتدرب بنفس طريقة BiRefNet، لكن أوزانه **مش للاستخدام التجاري**. اللي في المجلد ده هو BiRefNet الأصلي بترخيص MIT.
- فيه نسخة أحدث اسمها BiRefNet-V2 في مستودع تاني للمؤلف نفسه، بس اللي هنا هو المستودع المستقر اللي معظم الأدوات بتستخدمه.
- المخرجات PNG افتراضياً. لو عايز صورة على خلفية بلون، استخدم `--bg`.

## الترخيص

**MIT.** ده اللي اتأكدت منه من المصدر نفسه:

- ملف `LICENSE` في المستودع: `MIT License` و`Copyright (c) 2024 ZhengPeng`.
- كارت الموديل على HuggingFace فيه `license: mit`.

يعني الكود والأوزان الاتنين MIT: استخدام تجاري وتعديل وإعادة توزيع مسموح، بشرط ذكر حقوق النشر والنص.

المستودع: https://github.com/ZhengPeng7/BiRefNet
الموديل: https://huggingface.co/ZhengPeng7/BiRefNet
الورقة البحثية: https://arxiv.org/abs/2401.03407
