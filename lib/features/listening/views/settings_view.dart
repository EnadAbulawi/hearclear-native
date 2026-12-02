import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/widgets/screen_layout.dart';
import '../../../l10n/strings.dart';
import '../controllers/listening_controller.dart';
import 'device_view.dart';
import 'safety_action.dart';
import 'tuning_views.dart';

class SettingsView extends GetView<ListeningController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final values = controller.preferences.value;
    return ScreenLayout(
      children: [
        DropdownButtonFormField<bool>(
          key: ValueKey(values.arabic),
          initialValue: values.arabic,
          decoration: InputDecoration(
            labelText: label(context, 'Language', 'اللغة'),
            border: const OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: false, child: Text('English')),
            DropdownMenuItem(value: true, child: Text('العربية')),
          ],
          onChanged: (value) =>
              controller.setPreferences({'arabic': value == true}),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<ThemeMode>(
          key: ValueKey(values.theme),
          initialValue: values.theme,
          decoration: InputDecoration(
            labelText: label(context, 'Appearance', 'المظهر'),
            border: const OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem(
              value: ThemeMode.system,
              child: Text(label(context, 'System', 'النظام')),
            ),
            DropdownMenuItem(
              value: ThemeMode.light,
              child: Text(label(context, 'Light', 'فاتح')),
            ),
            DropdownMenuItem(
              value: ThemeMode.dark,
              child: Text(label(context, 'Dark', 'داكن')),
            ),
          ],
          onChanged: (value) =>
              controller.setPreferences({'theme': value?.name}),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(label(context, 'Larger text', 'نص أكبر')),
          value: values.largeText,
          onChanged: (value) => controller.setPreferences({'largeText': value}),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            label(
              context,
              'Listen with screen locked',
              'الاستماع مع قفل الشاشة',
            ),
          ),
          subtitle: Text(
            label(
              context,
              'Keep listening when the app is in the background.',
              'استمر بالاستماع أثناء وجود التطبيق في الخلفية.',
            ),
          ),
          value: values.background,
          onChanged: (value) =>
              controller.setPreferences({'background': value}),
        ),
        Obx(
          () => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.battery_saver_outlined),
            title: Text(
              label(
                context,
                'Android battery optimization',
                'تحسين البطارية في أندرويد',
              ),
            ),
            subtitle: Text(
              controller.status.value.batteryExempt
                  ? label(
                      context,
                      'HearClear is exempt from Android battery optimization.',
                      'HearClear مستثنى من تحسين البطارية في أندرويد.',
                    )
                  : label(
                      context,
                      'If listening stops when locked, allow HearClear in Android battery settings.',
                      'إذا توقّف الاستماع عند قفل الشاشة، اسمح لـ HearClear في إعدادات البطارية.',
                    ),
            ),
            onTap: controller.batterySettings,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.settings_applications_outlined),
          title: Text(
            label(
              context,
              'App info and background activity',
              'معلومات التطبيق والنشاط في الخلفية',
            ),
          ),
          subtitle: Text(
            label(
              context,
              'On OPPO, open Battery usage and allow background activity if available.',
              'على OPPO، افتح استخدام البطارية واسمح بالنشاط في الخلفية إذا ظهر الخيار.',
            ),
          ),
          onTap: controller.appSettings,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            label(context, 'Remember preferred output', 'تذكّر المخرج المفضل'),
          ),
          subtitle: Text(
            label(
              context,
              'Preselect the output when it reconnects. Tap Start to listen.',
              'يُحدَّد المخرج عند إعادة اتصاله. اضغط ابدأ للاستماع.',
            ),
          ),
          value: values.rememberOutput,
          onChanged: controller.rememberOutput,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.notifications_outlined),
          title: Text(
            label(
              context,
              'Enable listening notification',
              'فعّل إشعار الاستماع',
            ),
          ),
          onTap: controller.notificationPermission,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.person_outline),
          title: Text(label(context, 'Hearing profiles', 'ملفات الاستماع')),
          onTap: () => openScreen(context, const ProfilesView()),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.tune_rounded),
          title: Text(label(context, 'Advanced audio', 'الصوت المتقدم')),
          onTap: () => openScreen(context, const AdvancedView()),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.monitor_heart_outlined),
          title: Text(label(context, 'Diagnostics', 'التشخيص')),
          onTap: () => openScreen(context, const DiagnosticsView()),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.info_outline_rounded),
          title: Text(
            label(
              context,
              'About, privacy and safety',
              'حول التطبيق والخصوصية والسلامة',
            ),
          ),
          onTap: () => openScreen(context, const AboutView()),
        ),
        OutlinedButton(
          onPressed: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(
                  label(
                    context,
                    'Reset app settings?',
                    'إعادة ضبط إعدادات التطبيق؟',
                  ),
                ),
                content: Text(
                  label(
                    context,
                    'Listening will stop and saved profiles will be deleted.',
                    'سيتوقف الاستماع وتُحذف الملفات المحفوظة.',
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(
                      MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(label(context, 'Reset', 'إعادة ضبط')),
                  ),
                ],
              ),
            );
            if (confirmed == true) await controller.reset();
          },
          child: Text(label(context, 'Reset settings', 'إعادة ضبط الإعدادات')),
        ),
      ],
    );
  });
}

class ProfilesView extends GetView<ListeningController> {
  const ProfilesView({super.key});

  Future<void> _save(BuildContext context) async {
    var name = '';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          label(context, 'Save hearing profile', 'احفظ ملف الاستماع'),
        ),
        content: TextField(
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(
            labelText: label(context, 'Profile name', 'اسم الملف'),
          ),
          onChanged: (value) => name = value,
          onSubmitted: (_) => Navigator.pop(context, true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(label(context, 'Save', 'حفظ')),
          ),
        ],
      ),
    );
    if (accepted == true) controller.saveProfile(name);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(label(context, 'Hearing profiles', 'ملفات الاستماع')),
      actions: const [SafetyAction()],
    ),
    body: Obx(
      () => ScreenLayout(
        children: [
          Text(
            label(
              context,
              'Save the current listening mode, audio controls and selected output as a local profile.',
              'احفظ وضع الاستماع الحالي والتحكم بالصوت والمخرج المحدد في ملف محلي.',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _save(context),
            icon: const Icon(Icons.add_rounded),
            label: Text(
              label(
                context,
                'Save current controls',
                'احفظ عناصر التحكم الحالية',
              ),
            ),
          ),
          for (final profile in controller.preferences.value.profiles)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(profile.name),
              subtitle: Text(translated(context, profile.audio.mode.name)),
              onTap: () {
                controller.loadProfile(profile);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      label(context, 'Profile loaded', 'تم تحميل الملف'),
                    ),
                  ),
                );
              },
              trailing: IconButton(
                onPressed: () => controller.deleteProfile(profile),
                tooltip: label(context, 'Delete profile', 'احذف الملف'),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ),
        ],
      ),
    ),
  );
}

class AboutView extends StatelessWidget {
  const AboutView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(label(context, 'About', 'حول التطبيق')),
      actions: const [SafetyAction()],
    ),
    body: ScreenLayout(
      children: [
        const SectionTitle('HearClear Native'),
        Text(
          label(
            context,
            'Version 1.1.1 · Android listening utility',
            'الإصدار ١٫١٫١ · أداة استماع لأندرويد',
          ),
        ),
        SectionTitle(label(context, 'Privacy', 'الخصوصية')),
        Text(
          label(
            context,
            'Audio is processed on this phone. The app does not record or upload microphone audio. Profiles stay on this phone.',
            'يُعالَج الصوت على هذا الهاتف. لا يسجّل التطبيق صوت الميكروفون أو يرفعه، وتبقى الملفات على هذا الهاتف.',
          ),
        ),
        SectionTitle(label(context, 'Hearing safety', 'سلامة السمع')),
        Text(
          label(
            context,
            'Begin with the phone and hearing aid volume low. A digital limiter cannot measure acoustic output. Before daily use, have a hearing-care professional verify the acoustic output on your hearing aid.',
            'ابدأ بمستوى صوت منخفض على الهاتف والسماعة الطبية. لا يستطيع محدد الذروة الرقمي قياس الصوت الخارج من السماعة. قبل الاستخدام اليومي، اطلب من اختصاصي السمع التحقق من الخرج الصوتي لسماعتك.',
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'HearClear Native',
          ),
          child: Text(
            label(context, 'Open-source licenses', 'تراخيص المصادر المفتوحة'),
          ),
        ),
      ],
    ),
  );
}

void registerDenoiserLicense() {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'android/app/src/main/cpp/vendor/rnnoise/COPYING',
    );
    yield LicenseEntryWithLineBreaks(const ['Xiph.Org RNNoise'], license);
  });
}
