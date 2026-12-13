# Real_ESRGAN: تكبير الصور والفيديو من غير ما تبوظ

موديل تكبير (upscaling) مدرّب على صور حقيقية فيها تشويش وضغط، مش على صور نظيفة. يعني بيكبّر الصورة وينضّفها في نفس الوقت، بدل ما التكبير العادي يطلعها مكسّرة وحوافها متدرجة.

## بيعمل إيه

- يكبّر الصورة 2x أو 3x أو 4x، أو أي مقاس تحبه بـ `--outscale` (بيتكبر 4x الأول وبعدين يتصغّر بالمقاس اللي انت عايزه).
- بيشيل التشويش وآثار ضغط JPEG اللي بتبان لما تكبّر صورة صغيرة.
- بيشتغل على الفيديو كمان، إطار ورا إطار (`inference_realesrgan_video.py`).
- فيه نسخة جاهزة اسمها `realesrgan-ncnn-vulkan` بتشتغل من غير بايثون ولا PyTorch خالص.
- `--face_enhance` بيحسّن الوشوش لوحدها (بـ GFPGAN).
- `--tile` بيقسّم الصورة لمربعات صغيرة، فتقدر تشتغل على كارت شاشته 4 جيجا.

## ليه مهم في خط الإنتاج

الصور اللي بتطلع من ComfyUI أو أي مولّد صور بتكون 1024 أو 1536 بكسل. على شاشة كبيرة أو في زوم بطيء، ده مش كفاية: التفاصيل بتبان ناعمة والزوم بيكشف البكسلات. Real-ESRGAN بيكبّر الستيل قبل ما تدخل على الحركة، فالزوم والتحريك (Ken Burns) يطلعوا نضيفين. وكمان بينضّف الصور القديمة أو الصور اللي جاية من screenshots.

## التثبيت (لينكس وماك)

الطريقة الرسمية ببايثون (محتاجة Python 3.7+ و PyTorch):

```bash
git clone https://github.com/xinntao/Real-ESRGAN.git
cd Real-ESRGAN
pip install basicsr
pip install facexlib
pip install gfpgan
pip install -r requirements.txt
python setup.py develop

# نزّل الموديل الأساسي في مجلد weights
wget https://github.com/xinntao/Real-ESRGAN/releases/download/v0.1.0/RealESRGAN_x4plus.pth -P weights
```

الطريقة التانية: ملف تنفيذي جاهز، من غير بايثون ولا CUDA. نزّل نسخة لينكس أو ماك من صفحة الإصدارات:

```bash
# https://github.com/xinntao/Real-ESRGAN/releases (realesrgan-ncnn-vulkan)
unzip realesrgan-ncnn-vulkan-*-ubuntu.zip
chmod +x realesrgan-ncnn-vulkan
./realesrgan-ncnn-vulkan -i input.jpg -o output.png -n realesrgan-x4plus
```

الملف التنفيذي شغال على أي كارت Intel أو AMD أو Nvidia بشرط يكون فيه Vulkan. مش محتاج CUDA.

## مثال شغال

```bash
# صورة واحدة: تكبير 4x
python inference_realesrgan.py -n RealESRGAN_x4plus -i inputs -o results

# نفس الحاجة بالمقاس اللي انت عايزه: من 1080p لـ 4K
python inference_realesrgan.py -n RealESRGAN_x4plus -i still.png -o out --outscale 2

# أو بالسكريبت الجاهز في نفس المجلد
bash upscale.sh still.png
```

## وصفات جاهزة

```bash
# 1) ستيل معماري أو مشهد طبيعي: الموديل الأساسي، تكبير 2x
python inference_realesrgan.py -n RealESRGAN_x4plus -i shots/ -o shots_2x --outscale 2

# 2) كارت شاشته صغيرة: قسّم لمربعات
python inference_realesrgan.py -n RealESRGAN_x4plus -i big.png -o out --tile 256

# 3) رسم أو أنيمي: الموديل المخصوص للأنيمي
python inference_realesrgan.py -n RealESRGAN_x4plus_anime_6B -i frame.png -o out

# 4) صورة فيها وشوش: حسّن الوش كمان
python inference_realesrgan.py -n RealESRGAN_x4plus -i portrait.jpg -o out --face_enhance

# 5) موديل صغير وسريع للمشاهد العامة
python inference_realesrgan.py -n realesr-general-x4v3 -i scene.jpg -o out

# 6) فيديو: إطارات من ffmpeg، تكبير، وبعدين تركيب
mkdir frames out_frames
ffmpeg -i clip.mp4 frames/%06d.png
python inference_realesrgan_video.py -n realesr-animevideov3 -i frames -o out_frames -s 2
ffmpeg -framerate 24 -i out_frames/%06d.png -i clip.mp4 -map 0:v -map 1:a? -c:a copy -c:v libx264 -crf 18 upscaled.mp4
```

## مكانه في الخط

```
script → voice → visuals → subtitles → assembly
                    ↑
             Real_ESRGAN هنا
```

- بعد توليد الصور (ComfyUI أو غيره) وقبل أي حركة كاميرا: كبّر الستيل الأول.
- في الفيديو: كبّر المشهد قبل تركيب الطبقات والترجمة، عشان الترجمة تنزل على النسخة النهائية الحادة.
- لو بتعمل زوم على صورة واحدة، كبّرها لـ 4K وبعدها اتحرك عليها.

## ملاحظات

- **محتاج GPU عملياً.** على CPU بيشتغل برضه، بس البطيء بيبقى بطيء جداً: دقايق للصورة، وساعات للفيديو. لو عندك كارت مدمج بس، النسخة `ncnn-vulkan` أسرع من نسخة PyTorch على CPU.
- التكبير مش بيخترع تفاصيل مش موجودة. صورة معمّاة أو مضغوطة جداً هتطلع أنضف بس مش هتبقى صورة جديدة.
- المخرجات PNG افتراضياً، وده الأحسن لو هتكمل شغل عليها. لو عايز JPG استخدم `--ext jpg`.
- النسخة التنفيذية بتشتغل على الصور والفيديو (بإطارات)، بس مش بتدعم كل خيارات سكريبت بايثون زي `--outscale`.
- كله مجاني ومن غير مفاتيح ولا حسابات.

## الترخيص

BSD-3-Clause. ترخيص مفتوح ومتسامح، بيسمح بالاستخدام التجاري والتعديل وإعادة التوزيع بشرط ذكر حقوق النشر والنص. المستودع: https://github.com/xinntao/Real-ESRGAN

الموديلات بتنزّل من نفس المستودع (صفحة Releases). ولو استخدمت `--face_enhance`، ده بيشغّل GFPGAN، وترخيصه Apache-2.0.
