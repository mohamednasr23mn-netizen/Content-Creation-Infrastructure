# Templates: قوالب تشغيل جاهزة

سكريبتات صغيرة، كل واحد بيعمل مهمة واحدة كاملة. تنسخ الملف، تغيّر اسم الملف اللي جواه في أول سطر، وتشغله بأمر واحد. كل قالب فيه تعليقات بالعربي فوق بتقول المطلوب منه وإزاي تشغله.

## جدول القوالب

| القالب | بيعمل إيه | الأمر | محتاج إيه |
| --- | --- | --- | --- |
| [audio_to_srt.sh](audio_to_srt.sh) | يحوّل صوت أو فيديو لملف ترجمة SRT | `bash audio_to_srt.sh input.mp3` | `pip install faster-whisper` |
| [burn_subtitles.sh](burn_subtitles.sh) | يحرق ملف الترجمة على الفيديو | `bash burn_subtitles.sh video.mp4 subs.srt` | FFmpeg |
| [image_to_video_camera.sh](image_to_video_camera.sh) | يحوّل صورة لفيديو بحركة كاميرا بطيئة (زوم أو بان) | `bash image_to_video_camera.sh image.jpg` | FFmpeg |
| [clean_audio.sh](clean_audio.sh) | ينضّف الصوت من الضوضاء ويوحّد مستواه | `bash clean_audio.sh recording.m4a` | FFmpeg |
| [generate_images_batch.sh](generate_images_batch.sh) | يولّد صور دفعة واحدة من ملف برومبتات | `bash generate_images_batch.sh prompts.txt` | Stable Diffusion WebUI شغال بـ `--api` |

## خط سير كامل (مثال)

```bash
# 1) نضّف الصوت
bash clean_audio.sh voice.m4a

# 2) حوّل الصوت لترجمة
bash audio_to_srt.sh voice_clean.wav

# 3) راجع الترجمة بإيدك وعدّلها

# 4) اعمل صورة وحوّلها لفيديو بحركة
bash image_to_video_camera.sh cover.jpg

# 5) ركّب الصوت على الفيديو، وبعدها احرق الترجمة
ffmpeg -y -i cover_motion.mp4 -i voice_clean.wav -shortest -c:v copy -c:a aac voice_video.mp4
bash burn_subtitles.sh voice_video.mp4 voice_clean.srt
```

## ملاحظات سريعة

- كل القوالب بتشتغل بأمر `bash`، مش محتاجة صلاحية تنفيذ (chmod).
- لو مسار فيه مسافات، حطّه بين علامتي تنصيص.
- ملف prompts.txt في قالب الصور: برومبت في كل سطر، والسطور اللي بتبدأ بـ `#` بتتجاهل.
- كل قالب بيطبع في الآخر اسم الملف الناتج، فمش هتتوه.
