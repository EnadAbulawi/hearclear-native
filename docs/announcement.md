# HearClear Native · منشورات جاهزة

## LinkedIn · العربية

طوّرت **HearClear Native**، تطبيق أندرويد يساعد ضعاف السمع على متابعة الكلام القريب. الفكرة بسيطة. بتقرّب الهاتف من الشخص اللي بحكي، والتطبيق بيلتقط الصوت ويعالجه على الهاتف ويبعثه للسماعة اللي اخترتها.

اشتغلت على ثلاث نقاط مهمة في التجربة. تخفيف الضوضاء محليًا باستخدام RNNoise، والتحقق من مخرج الصوت قبل البث، وتسهيل استئناف الاستماع بعد الانقطاع. أضفت كمان واجهة عربية افتراضية، وكتمًا سريعًا، وتنبيهًا اهتزازيًا عند فصل السماعة.

الواجهة بـFlutter وDart. محرك الصوت الأصلي بـKotlin، ومعالجة RNNoise بـC عبر JNI. التطبيق يعمل دون إنترنت ودون تسجيل صوت الميكروفون.

اختبرت التقاط الصوت ومعالجة الضوضاء على هاتف OPPO. اختبار جودة البث المسموع والتأخير على سماعة Starkey الفعلية هو الخطوة القادمة.

كود المشروع وصور الواجهة

https://github.com/EnadAbulawi/hearclear-native

إذا عندك تجربة مع ASHA أو توجيه الصوت لسماعات طبية على أندرويد، بيسعدني أسمع ملاحظاتك.

#Accessibility #Android #Flutter #AudioDSP

## LinkedIn · English

I built **HearClear Native**, an Android listening utility for nearby speech. Place the phone close to a conversation partner. It processes the microphone audio locally and sends it to the selected hearing aid or headphones.

The app suppresses noise on-device, verifies the actual Android output before playback, and lets the user resume after interruptions with one tap. It also includes Arabic RTL by default, an emergency mute, and a short vibration when the selected output disconnects.

The UI uses Flutter and Dart. Kotlin handles the native audio path, with Xiph RNNoise in C via JNI. The app works offline and saves no microphone recordings.

I bench-tested capture and noise processing on an OPPO handset. Audible streaming and latency on the intended Starkey hearing aid are the next validation steps.

Source and screenshots

https://github.com/EnadAbulawi/hearclear-native

I'd welcome feedback from anyone who has worked with ASHA or Android hearing-device routing.

#Accessibility #Android #Flutter #AudioDSP

## نسخة قصيرة · Short posts

**العربية**

HearClear Native تطبيق أندرويد للاستماع للصوت القريب عبر سماعة متوافقة. معالجة الصوت محلية، مع واجهة عربية، تخفيف ضوضاء، كتم سريع واستئناف بضغطة. بنيته بـFlutter وKotlin وRNNoise.

https://github.com/EnadAbulawi/hearclear-native

**English**

HearClear Native turns an Android phone into an assistive microphone for nearby speech. On-device denoising, Arabic RTL, and quick mute and resume. Built with Flutter, Kotlin, and RNNoise.

https://github.com/EnadAbulawi/hearclear-native

## الصورة · Cover

ارفِق [غطاء المنشور](social/hearclear-native-cover.png) مع أي من النصوص أعلاه.

**النص البديل**

غلاف HearClear Native للاستماع دون إنترنت على أندرويد، مع رسم لهاتف وسماعة خلف الأذن وموجة صوتية.

**Alt text**

HearClear Native cover for offline listening on Android, with an illustration of a phone, a behind-the-ear hearing device, and a sound wave.
