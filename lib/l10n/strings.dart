import 'package:flutter/widgets.dart';

String label(BuildContext context, String english, String arabic) =>
    Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;

String translated(BuildContext context, String key) {
  final pair = _strings[key];
  return pair == null ? key : label(context, pair.$1, pair.$2);
}

const _strings = <String, (String, String)>{
  'idle': ('Ready to listen', 'جاهز للاستماع'),
  'starting': ('Checking audio routes', 'جارٍ التحقق من مسار الصوت'),
  'listening': ('Listening', 'الاستماع نشط'),
  'muted': ('Output muted', 'الصوت مكتوم'),
  'paused': ('Listening paused', 'الاستماع متوقف مؤقتًا'),
  'callPaused': (
    'Listening paused during the call',
    'الاستماع متوقف أثناء المكالمة',
  ),
  'callWaiting': (
    'Checking the hearing aid after the call',
    'جارٍ التحقق من السماعة بعد المكالمة',
  ),
  'callRouteUnverified': (
    'Could not verify the Starkey output. Listening remains paused.',
    'تعذّر التحقق من مخرج Starkey. الاستماع ما زال متوقفًا.',
  ),
  'callFocusUnavailable': (
    'Audio is not ready after the call. Resume when available.',
    'الصوت غير جاهز بعد المكالمة. استأنف الاستماع عند توفره.',
  ),
  'fast': ('Fast', 'سريع'),
  'balanced': ('Balanced', 'متوازن'),
  'clarity': ('Enhanced clarity', 'وضوح محسّن'),
  'home': ('Home', 'المنزل'),
  'conversation': ('Conversation', 'محادثة'),
  'restaurant': ('Restaurant', 'مطعم'),
  'street': ('Street', 'الشارع'),
  'television': ('Television', 'التلفاز'),
  'meeting': ('Meeting', 'اجتماع'),
  'custom': ('Custom', 'مخصص'),
  'hearingAid': ('Android hearing-aid route', 'مسار سماعة طبية في أندرويد'),
  'ble': ('Bluetooth LE headset', 'سماعة بلوتوث منخفض الطاقة'),
  'a2dp': ('Bluetooth A2DP', 'بلوتوث A2DP'),
  'wired': ('Wired headphones', 'سماعة سلكية'),
  'usb': ('USB audio', 'صوت عبر USB'),
  'phoneMic': ('Built-in microphone', 'ميكروفون الهاتف'),
  'noOutput': (
    'Connect and select a hearing aid or headphones.',
    'صِل سماعة طبية أو سماعة رأس ثم اخترها.',
  ),
  'micDenied': (
    'Allow microphone access in Android app settings to listen.',
    'اسمح باستخدام الميكروفون في إعدادات أندرويد للاستماع.',
  ),
  'micUnavailable': (
    'The built-in microphone could not capture audio. Check microphone privacy and close other recording apps.',
    'تعذّر التقاط الصوت من ميكروفون الهاتف. تحقق من خصوصية الميكروفون وأغلق تطبيقات التسجيل الأخرى.',
  ),
  'unsupportedRoute': (
    'Android did not route both audio streams to the requested devices.',
    'لم يوجّه أندرويد الصوت إلى الأجهزة المطلوبة.',
  ),
  'initialization': (
    'Android could not open the audio streams.',
    'تعذّر على أندرويد فتح مسارات الصوت.',
  ),
  'buffer': (
    'The audio stream reported a buffer error. Start a new session.',
    'حدث خطأ في مخزن الصوت المؤقت. ابدأ جلسة جديدة.',
  ),
  'backgroundRestricted': (
    'Open the app to start microphone listening.',
    'افتح التطبيق لبدء الاستماع عبر الميكروفون.',
  ),
  'routeLost': (
    'The audio route changed. Resume once the approved output is ready.',
    'تغيّر مسار الصوت. استأنف الاستماع عند جاهزية المخرج المحدد.',
  ),
  'outputDisconnected': (
    'The selected headphones disconnected. Listening is paused.',
    'انقطع اتصال السماعة المحددة. الاستماع متوقف مؤقتًا.',
  ),
  'interrupted': (
    'Listening paused because a call or another app took audio focus.',
    'توقّف الاستماع مؤقتًا بسبب مكالمة أو استخدام تطبيق آخر للصوت.',
  ),
  'bridge': (
    'The Android audio service is unavailable.',
    'خدمة الصوت في أندرويد غير متاحة.',
  ),
  'storage': ('The settings could not be saved.', 'تعذّر حفظ الإعدادات.'),
  'exportFailed': (
    'The diagnostics file could not be saved.',
    'تعذّر حفظ ملف التشخيص.',
  ),
  'busy': (
    'An Android request is already open.',
    'يوجد طلب أندرويد مفتوح بالفعل.',
  ),
  'rnnoise': ('RNNoise', 'RNNoise'),
  'bypass': ('Bypassed', 'متجاوز'),
  'failed': (
    'Model unavailable. Local DSP continues.',
    'النموذج غير متاح. المعالجة المحلية مستمرة.',
  ),
  'rateUnsupported': (
    'Unavailable at this sample rate',
    'غير متاح بمعدل العينات الحالي',
  ),
  'restartRequired': (
    'Restart listening to enable RNNoise',
    'أعد بدء الاستماع لتفعيل RNNoise',
  ),
};
