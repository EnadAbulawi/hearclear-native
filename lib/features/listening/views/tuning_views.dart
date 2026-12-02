import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/screen_layout.dart';
import '../../../l10n/strings.dart';
import '../controllers/listening_controller.dart';
import '../models/listening_settings.dart';
import 'safety_action.dart';

class ParameterControl extends GetView<ListeningController> {
  const ParameterControl(
    this.parameter, {
    super.key,
    required this.settings,
    required this.caption,
    this.enabled = true,
    this.suffix = '%',
  });
  final AudioParameter parameter;
  final AudioSettings settings;
  final String caption, suffix;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final value = settings[parameter];
    final display = suffix == '%'
        ? '${(value * 100).round()}%'
        : '${value.toStringAsFixed(suffix == ' ms' || suffix == ' dB' ? 0 : 1)}$suffix';
    return ValueSlider(
      label: caption,
      value: value,
      min: parameter.min,
      max: parameter.max,
      display: display,
      onChanged: enabled
          ? (value) => controller.tune({parameter.name: value})
          : null,
    );
  }
}

class ModesView extends GetView<ListeningController> {
  const ModesView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(label(context, 'Listening modes', 'أوضاع الاستماع')),
      actions: const [SafetyAction()],
    ),
    body: Obx(() {
      final audio = controller.audio;
      return ScreenLayout(
        children: [
          RadioGroup<ListeningMode>(
            groupValue: audio.mode,
            onChanged: (mode) {
              if (mode != null) controller.setAudio(audio.withMode(mode));
            },
            child: Column(
              children: [
                for (final mode in ListeningMode.values)
                  RadioListTile(
                    value: mode,
                    title: Text(translated(context, mode.name)),
                    subtitle: Text(switch (mode) {
                      ListeningMode.fast => label(
                        context,
                        'Minimal processing for quicker audio.',
                        'معالجة خفيفة لاستجابة أسرع.',
                      ),
                      ListeningMode.balanced => label(
                        context,
                        'Moderate speech and noise processing.',
                        'معالجة معتدلة للكلام والضوضاء.',
                      ),
                      ListeningMode.clarity => label(
                        context,
                        'Stronger speech shaping and noise reduction.',
                        'تحسين أقوى للكلام وتقليل الضوضاء.',
                      ),
                    }),
                  ),
              ],
            ),
          ),
          SectionTitle(label(context, 'Environment', 'البيئة')),
          DropdownButtonFormField<EnvironmentPreset>(
            key: ValueKey(audio.preset),
            initialValue: audio.preset,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [
              for (final preset in EnvironmentPreset.values)
                DropdownMenuItem(
                  value: preset,
                  child: Text(translated(context, preset.name)),
                ),
            ],
            onChanged: (value) {
              if (value != null) controller.setAudio(audio.withPreset(value));
            },
          ),
          const SizedBox(height: 12),
          Text(
            label(
              context,
              'Presets are adjustable listening settings. Restart listening to change the noise-processing buffer.',
              'الإعدادات المسبقة قابلة للتعديل. أعد بدء الاستماع لتغيير مخزن معالجة الضوضاء.',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              label(
                context,
                'Compare without enhancement',
                'المقارنة دون تحسين',
              ),
            ),
            subtitle: Text(
              label(
                context,
                'Keep volume limits and peak protection active.',
                'تبقى حدود مستوى الصوت وحماية الذروة نشطة.',
              ),
            ),
            value: controller.bypass.value,
            onChanged: controller.compare,
          ),
        ],
      );
    }),
  );
}

class EqualizerView extends GetView<ListeningController> {
  const EqualizerView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final tuning = controller.audio;
    final enabled =
        tuning.mode != ListeningMode.fast && !controller.bypass.value;
    return ScreenLayout(
      children: [
        if (!enabled)
          Text(
            label(
              context,
              'Equalizer settings take effect with enhancement enabled in Balanced or Enhanced clarity.',
              'تُطبّق إعدادات الموازن عند تفعيل التحسين في وضع متوازن أو وضوح محسّن.',
            ),
          ),
        ParameterControl(
          AudioParameter.bass,
          settings: tuning,
          enabled: enabled,
          suffix: ' dB',
          caption: label(context, 'Bass · 280 Hz', 'الجهير · 280 هرتز'),
        ),
        ParameterControl(
          AudioParameter.mid,
          settings: tuning,
          enabled: enabled,
          suffix: ' dB',
          caption: label(
            context,
            'Midrange · 1.2 kHz',
            'المتوسط · 1.2 كيلوهرتز',
          ),
        ),
        ParameterControl(
          AudioParameter.treble,
          settings: tuning,
          enabled: enabled,
          suffix: ' dB',
          caption: label(context, 'Treble · 3.8 kHz', 'الحدة · 3.8 كيلوهرتز'),
        ),
        ParameterControl(
          AudioParameter.bandwidth,
          settings: tuning,
          enabled: enabled,
          suffix: ' Q',
          caption: label(context, 'Band width', 'عرض النطاق'),
        ),
        SectionTitle(label(context, 'Speech', 'الكلام')),
        ParameterControl(
          AudioParameter.speech,
          settings: tuning,
          enabled: enabled,
          caption: label(context, 'Speech enhancement', 'تحسين الكلام'),
        ),
        OutlinedButton.icon(
          onPressed: () => controller.tune({
            'bass': 0,
            'mid': 0,
            'treble': 0,
            'bandwidth': 1,
            'speech': .35,
          }),
          icon: const Icon(Icons.restart_alt_rounded),
          label: Text(label(context, 'Reset equalizer', 'إعادة ضبط الموازن')),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => openScreen(context, const ModesView()),
          child: Text(
            label(
              context,
              'Choose an environment preset',
              'اختر إعدادًا مسبقًا للبيئة',
            ),
          ),
        ),
      ],
    );
  });
}

class AdvancedView extends GetView<ListeningController> {
  const AdvancedView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(label(context, 'Advanced audio', 'الصوت المتقدم')),
      actions: const [SafetyAction()],
    ),
    body: Obx(() {
      final tuning = controller.audio;
      final enabled =
          tuning.mode != ListeningMode.fast && !controller.bypass.value;
      return ScreenLayout(
        children: [
          ParameterControl(
            AudioParameter.gainLimit,
            settings: tuning,
            caption: label(
              context,
              'Maximum listening volume',
              'الحد الأقصى لمستوى الاستماع',
            ),
          ),
          ParameterControl(
            AudioParameter.ai,
            settings: tuning,
            enabled: enabled,
            caption: label(
              context,
              'Offline RNNoise strength',
              'قوة عزل الضوضاء دون اتصال',
            ),
          ),
          Text(
            label(
              context,
              'An RNNoise session requires a 48 kHz stream. Restart listening after enabling it.',
              'تحتاج جلسة RNNoise إلى مسار بتردد 48 كيلوهرتز. أعد بدء الاستماع بعد تفعيلها.',
            ),
          ),
          SectionTitle(label(context, 'Compression', 'الضغط الديناميكي')),
          ParameterControl(
            AudioParameter.threshold,
            settings: tuning,
            enabled: enabled,
            suffix: ' dB',
            caption: label(context, 'Threshold', 'العتبة'),
          ),
          ParameterControl(
            AudioParameter.ratio,
            settings: tuning,
            enabled: enabled,
            suffix: '×',
            caption: label(context, 'Ratio', 'النسبة'),
          ),
          ParameterControl(
            AudioParameter.attack,
            settings: tuning,
            enabled: enabled,
            suffix: ' ms',
            caption: label(context, 'Attack', 'سرعة الاستجابة'),
          ),
          ParameterControl(
            AudioParameter.release,
            settings: tuning,
            enabled: enabled,
            suffix: ' ms',
            caption: label(context, 'Release', 'زمن التحرير'),
          ),
          SwitchListTile(
            title: Text(
              label(context, 'Bounded automatic gain', 'كسب تلقائي محدود'),
            ),
            value: tuning.automaticGain,
            onChanged: enabled
                ? (value) => controller.tune({'automaticGain': value})
                : null,
          ),
          SwitchListTile(
            title: Text(
              label(context, 'Low-pass filter', 'مرشح الترددات المنخفضة'),
            ),
            value: tuning.lowPass,
            onChanged: enabled
                ? (value) => controller.tune({'lowPass': value})
                : null,
          ),
        ],
      );
    }),
  );
}
