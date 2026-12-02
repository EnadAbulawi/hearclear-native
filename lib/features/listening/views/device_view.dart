import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/screen_layout.dart';
import '../../../l10n/strings.dart';
import '../../../native_bridge/audio_bridge.dart';
import '../controllers/listening_controller.dart';
import 'safety_action.dart';

class DeviceView extends GetView<ListeningController> {
  const DeviceView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final status = controller.status.value;
    final selected = controller.selected.value;
    final idle = status.state == SessionState.idle;
    return ScreenLayout(
      children: [
        Text(
          label(
            context,
            'Connect or pair your hearing aid or headphones in Android, then select the output here.',
            'صِل سماعتك الطبية أو سماعة الرأس أو اربطها في أندرويد، ثم اختر المخرج هنا.',
          ),
        ),
        SectionTitle(label(context, 'Available outputs', 'المخارج المتاحة')),
        if (status.outputs.isEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.headset_off_outlined),
            title: Text(
              label(
                context,
                'No compatible output detected',
                'لم يُكتشف مخرج متوافق',
              ),
            ),
          )
        else
          RadioGroup<int>(
            groupValue: selected,
            onChanged: (value) {
              if (idle) controller.chooseOutput(value);
            },
            child: Column(
              children: [
                for (final device in status.outputs)
                  RadioListTile<int>(
                    enabled: idle,
                    value: device.id,
                    title: Text(device.name),
                    subtitle: Text(translated(context, device.type)),
                  ),
              ],
            ),
          ),
        SectionTitle(label(context, 'Active routes', 'المسارات النشطة')),
        RouteTile(
          icon: Icons.hearing_rounded,
          title: label(context, 'Output', 'المخرج'),
          device: status.route,
        ),
        RouteTile(
          icon: Icons.mic_none_rounded,
          title: label(context, 'Microphone', 'الميكروفون'),
          device: status.mic,
        ),
        if (status.error case final error?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(translated(context, error)),
          ),
        TextButton.icon(
          onPressed: () => openScreen(context, const DiagnosticsView()),
          icon: const Icon(Icons.monitor_heart_outlined),
          label: Text(label(context, 'Audio diagnostics', 'تشخيص الصوت')),
        ),
      ],
    );
  });
}

class RouteTile extends StatelessWidget {
  const RouteTile({
    super.key,
    required this.icon,
    required this.title,
    this.device,
  });
  final IconData icon;
  final String title;
  final AudioDevice? device;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(
      device == null
          ? label(context, 'Inactive', 'غير نشط')
          : '${device!.name} · ${translated(context, device!.type)}',
    ),
  );
}

class DiagnosticsView extends GetView<ListeningController> {
  const DiagnosticsView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(label(context, 'Audio diagnostics', 'تشخيص الصوت')),
      actions: const [SafetyAction()],
    ),
    body: Obx(() {
      final status = controller.status.value;
      final data = status.stats;
      final cpu = controller.cpu.value;
      String stat(String key, [String suffix = '']) {
        final value = data[key];
        return value == null
            ? '—'
            : '${value is double ? value.toStringAsFixed(2) : value}$suffix';
      }

      final rows = <(String, String)>[
        (label(context, 'Engine', 'المحرك'), status.engine ?? '—'),
        (label(context, 'Sample rate', 'معدل العينات'), stat('rate', ' Hz')),
        (
          label(context, 'Capture buffer', 'مخزن الالتقاط'),
          stat('inputFrames', ' frames'),
        ),
        (
          label(context, 'Playback buffer', 'مخزن التشغيل'),
          stat('outputFrames', ' frames'),
        ),
        (
          label(context, 'Processing block', 'كتلة المعالجة'),
          stat('blockFrames', ' frames'),
        ),
        (
          label(
            context,
            'Mean DSP time per block',
            'متوسط زمن المعالجة لكل كتلة',
          ),
          stat('processingUs', ' μs'),
        ),
        (
          label(
            context,
            'Playback queue capacity (estimate)',
            'سعة قائمة التشغيل المقدّرة',
          ),
          stat('queuedCapacityMs', ' ms'),
        ),
        (
          label(
            context,
            'Bluetooth / acoustic latency',
            'تأخير البلوتوث والصوت',
          ),
          label(
            context,
            'Requires physical measurement',
            'يتطلب قياسًا فعليًا',
          ),
        ),
        (
          label(
            context,
            'CPU use (one core = 100%)',
            'استخدام المعالج (نواة واحدة = ١٠٠٪)',
          ),
          cpu == null ? '—' : '${cpu.toStringAsFixed(1)}%',
        ),
        (
          label(context, 'Managed heap in use', 'الذاكرة المُدارة المستخدمة'),
          status.heapBytes == null
              ? '—'
              : '${(status.heapBytes! / 1048576).toStringAsFixed(1)} MiB',
        ),
        (
          label(context, 'Playback underruns', 'مرات فراغ مخزن التشغيل'),
          stat('underruns'),
        ),
        (
          label(
            context,
            'Partial or dropped writes',
            'عمليات كتابة جزئية أو مفقودة',
          ),
          stat('dropouts'),
        ),
        (
          label(context, 'Clipped input samples', 'عينات الإدخال المقصوصة'),
          stat('clipped'),
        ),
        (
          label(context, 'Peak-limited samples', 'العينات المحدودة عند الذروة'),
          stat('limited'),
        ),
        (
          label(context, 'Low-latency path', 'مسار منخفض التأخير'),
          data['lowLatency'] == null
              ? '—'
              : data['lowLatency'] == true
              ? label(context, 'Active', 'نشط')
              : label(context, 'Unavailable', 'غير متاح'),
        ),
        (
          label(context, 'Offline noise suppression', 'عزل الضوضاء دون اتصال'),
          translated(context, data['ai']?.toString() ?? '—'),
        ),
        (
          label(context, 'RNNoise buffer delay', 'تأخير مخزن RNNoise'),
          stat('aiBufferMs', ' ms'),
        ),
        (
          label(
            context,
            'RNNoise missed deadlines',
            'الإطارات المتأخرة في RNNoise',
          ),
          stat('noiseMisses'),
        ),
      ];
      return ScreenLayout(
        children: [
          RouteTile(
            icon: Icons.hearing,
            title: label(context, 'Routed output', 'مخرج الصوت الفعلي'),
            device: status.route,
          ),
          RouteTile(
            icon: Icons.mic_none,
            title: label(context, 'Routed microphone', 'الميكروفون الفعلي'),
            device: status.mic,
          ),
          for (final (key, value) in rows)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(key),
              subtitle: Text(value),
            ),
          OutlinedButton.icon(
            icon: const Icon(Icons.save_alt_rounded),
            label: Text(
              label(context, 'Export diagnostics', 'صدّر ملف التشخيص'),
            ),
            onPressed: () async {
              final saved = await controller.export();
              if (!context.mounted) return;
              final error = controller.error.value;
              if (saved || error == 'exportFailed') {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      saved
                          ? label(
                              context,
                              'Diagnostics saved',
                              'حُفظ ملف التشخيص',
                            )
                          : translated(context, error!),
                    ),
                  ),
                );
              }
            },
          ),
        ],
      );
    }),
  );
}
