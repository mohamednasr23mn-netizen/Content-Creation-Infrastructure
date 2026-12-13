# Visuals: صور

كل حاجة ليها علاقة بالصور: توليد صور من وصف نصي، إزالة الخلفية، ومعالجة الصور بالكود. الأدوات مفتوحة المصدر وبتشتغل على جهازك، من غير كريدت ولا اشتراك.

## الأدوات

| الأداة | الترخيص | بتعمل إيه | التثبيت |
| --- | --- | --- | --- |
| [Stable Diffusion WebUI](https://github.com/AUTOMATIC1111/stable-diffusion-webui) | AGPL-3.0 | توليد صور من وصف نصي بواجهة سهلة، وأسهل واحدة للمبتدئ | `./webui.sh` على لينكس/ماك أو `webui-user.bat` على ويندوز |
| [ComfyUI](https://github.com/Comfy-Org/ComfyUI) | GPL-3.0 | توليد صور بسلسلة خطوات مرتبة ومرئية، تحكم أدق في كل خطوة | `git clone` بعدين `pip install -r requirements.txt` |
| [rembg](https://github.com/danielgatis/rembg) | MIT | إزالة خلفية أي صورة بأمر واحد | `pip install "rembg[cpu,cli]"` |
| [ImageMagick](https://imagemagick.org/) | ImageMagick License (مبنية على Apache-2.0) | قص، تغيير مقاس، ضغط، وتحويل دفعات صور من التيرمنال | `sudo apt install imagemagick` |
| [Pillow](https://python-pillow.org/) | MIT-CMU | معالجة الصور من بايثون: قص، كتابة نص، تحويل صيغ | `pip install Pillow` |

## إزاي تبدأ

1. لو مبتدئ في التوليد: ابدأ بـ Stable Diffusion WebUI، وفيه نماذج كتير مجانية على Hugging Face.
2. لو عايز تسلسل ثابت تكرره: ComfyUI أحسن، بتعمل workflow مرة وتعيد استخدامه.
3. لإزالة الخلفية: rembg على الصورة، وبعدها حط خلفيتك بـ ImageMagick أو Pillow.
4. التوليد محتاج كارت شاشة بكارت رسومات قوي. لو جهازك ضعيف، اشتغل على صور أقل دقة أو استخدم سيرفر GPU بالساعة.
