# Audio: كلام وتفريغ وتنظيف صوت

كل حاجة صوتية في مكان واحد: تحويل النص لكلام (TTS)، تفريغ الصوت لنص، وتنظيف الصوت من الضوضاء. كل الأدوات بتشتغل على جهازك، فالصوت بتاعك مبيطلعش على أي سيرفر بره.

## الأدوات

| الأداة | الترخيص | بتعمل إيه | التثبيت |
| --- | --- | --- | --- |
| [Piper](https://github.com/OHF-Voice/piper1-gpl) | GPL-3.0 | تحويل النص لكلام بصوت طبيعي وسريع، خفيف ويشتغل على أي جهاز | `pip install piper-tts` |
| [Coqui TTS](https://github.com/coqui-ai/TTS) | MPL-2.0 | تحويل النص لكلام متقدم، وبيقلد صوت من عينة قصيرة | `pip install TTS` |
| [Whisper](https://github.com/openai/whisper) | MIT | تفريغ أي صوت أو فيديو لنص بدقة عالية | `pip install -U openai-whisper` |
| [faster-whisper](https://github.com/SYSTRAN/faster-whisper) | MIT | نفس التفريغ بس أسرع وأخف على الرام، مناسب للملفات الطويلة | `pip install faster-whisper` |
| [FFmpeg](https://ffmpeg.org/) | LGPL-2.1 (أو GPL-2.0 حسب نسخة البناء) | تنظيف الصوت، توحيد المستوى، تحويل الصيغ، وقص المقاطع | `sudo apt install ffmpeg` |
| [RNNoise](https://github.com/xiph/rnnoise) | BSD-3-Clause | إزالة ضوضاء الخلفية من التسجيل | بناء من المصدر، أو استخدام فلتر arnndn في FFmpeg |

## إزاي تبدأ

1. للنص لكلام: Piper أسرع وأسهل، وCoqui TTS لو عايز أصوات أكتر أو تقليد صوت.
2. للتفريغ: faster-whisper لو عايز سرعة، Whisper لو عايز أقصى دقة.
3. نضّف الصوت قبل أي مونتاج: قص الصمت، شيل الضوضاء، وحّد المستوى. الترتيب ده بيفرق أكتر من أي فلتر تاني.
4. لو هتولّد كلام، اخرج WAV مش MP3 عشان الجودة تفضل كويسة لحد المونتاج.
