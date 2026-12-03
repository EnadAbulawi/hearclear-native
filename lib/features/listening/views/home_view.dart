import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/screen_layout.dart';
import '../../../l10n/strings.dart';
import '../../../native_bridge/audio_bridge.dart';
import '../controllers/listening_controller.dart';
import '../models/listening_settings.dart';
import 'tuning_views.dart';

class HomeView extends GetView<ListeningController> {
  const HomeView({super.key, required this.devices});
  final VoidCallback devices;

  @override
  Widget build(BuildContext context) => Obx(() {
    final status = controller.status.value;
    final audio = controller.audio;
    final active = status.state != SessionState.idle;
    final paused = status.state == SessionState.paused;
    final callHold =
        status.state == SessionState.callPaused ||
        status.state == SessionState.callWaiting;
    final muted = status.state == SessionState.muted;
    final canMute = status.state == SessionState.listening || muted;
    final error = controller.error.value ?? status.error;
    final selected = controller.selected.value;
    final device =
        status.route ??
        status.outputs.firstWhereOrNull((item) => item.id == selected);
    final outputAvailable = paused
        ? status.resumeOutputAvailable
        : device != null;
    final colors = Theme.of(context).colorScheme;
    return ScreenLayout(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(HearingTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    active ? Icons.graphic_eq_rounded : Icons.hearing_rounded,
                    color: colors.onPrimaryContainer,
                    size: 32,
                  ),
                  const Spacer(),
                  Icon(
                    !outputAvailable
                        ? Icons.link_off_rounded
                        : Icons.link_rounded,
                    color: colors.onPrimaryContainer,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  translated(context, status.state.name),
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(color: colors.onPrimaryContainer),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                (paused || callHold ? status.resumeOutputName : device?.name) ??
                    label(
                      context,
                      'Choose an audio output to begin.',
                      'اختر مخرج صوت للبدء.',
                    ),
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: colors.onPrimaryContainer),
              ),
              const SizedBox(height: 20),
              if (!active)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.busy.value
                        ? null
                        : (device == null ? devices : controller.start),
                    icon: Icon(
                      device == null
                          ? Icons.headphones_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      device == null
                          ? label(context, 'Choose output', 'اختر المخرج')
                          : label(context, 'Start listening', 'ابدأ الاستماع'),
                    ),
                  ),
                )
              else if (paused)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: status.resumeReady && !controller.busy.value
                        ? controller.resume
                        : null,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      label(context, 'Resume listening', 'استأنف الاستماع'),
                    ),
                  ),
                )
              else if (!callHold)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.mute,
                    style: FilledButton.styleFrom(
                      backgroundColor: muted ? colors.primary : colors.error,
                      foregroundColor: muted
                          ? colors.onPrimary
                          : colors.onError,
                    ),
                    icon: Icon(
                      muted
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                    ),
                    label: Text(
                      muted
                          ? label(context, 'Unmute output', 'إلغاء كتم الصوت')
                          : label(context, 'Mute now', 'اكتم الصوت الآن'),
                    ),
                  ),
                ),
              if (paused && !status.resumeOutputAvailable)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    label(
                      context,
                      'Reconnect the headphones. If Resume is still unavailable, stop and select the output under Devices.',
                      'أعد توصيل السماعة. إذا بقي الاستئناف غير متاح، أوقف الجلسة واختر المخرج من الأجهزة.',
                    ),
                  ),
                ),
              if (active)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: TextButton.icon(
                    onPressed: controller.stop,
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(
                      label(context, 'Stop listening', 'أوقف الاستماع'),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (status.cellularSupported &&
            (!status.cellularPermission ||
                active && !status.cellularMonitoring))
          ListTile(
            leading: const Icon(Icons.phone_outlined),
            title: Text(
              label(
                context,
                'Cellular call detection',
                'اكتشاف مكالمات الشريحة',
              ),
            ),
            subtitle: Text(
              label(
                context,
                'Pausing at the first ring is not guaranteed while cellular monitoring is unavailable.',
                'التعليق من أول رنّة غير مضمون ما دام رصد مكالمات الشريحة غير متاح.',
              ),
            ),
            onTap: status.cellularPermission
                ? null
                : controller.requestCallPermission,
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: ListTile(
                leading: Icon(Icons.info_outline_rounded, color: colors.error),
                title: Text(translated(context, error)),
                onTap: error == 'micDenied' ? controller.appSettings : null,
              ),
            ),
          ),
        if (canMute) ...[
          const SizedBox(height: 18),
          Text(label(context, 'Microphone activity', 'نشاط الميكروفون')),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: status.peak('inputPeak'),
            semanticsLabel: label(
              context,
              'Microphone activity',
              'نشاط الميكروفون',
            ),
          ),
        ],
        SectionTitle(label(context, 'Listening controls', 'التحكم بالاستماع')),
        const SizedBox(height: 6),
        ParameterControl(
          AudioParameter.level,
          settings: audio,
          caption: label(context, 'Volume', 'مستوى الصوت'),
        ),
        ParameterControl(
          AudioParameter.noise,
          settings: audio,
          caption: label(context, 'Background noise', 'ضوضاء الخلفية'),
          enabled: audio.mode != ListeningMode.fast && !controller.bypass.value,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.tune_rounded),
          title: Text(label(context, 'Listening mode', 'وضع الاستماع')),
          subtitle: Text(translated(context, audio.mode.name)),
          trailing: const Icon(Icons.navigate_next_rounded),
          onTap: () => openScreen(context, const ModesView()),
        ),
      ],
    );
  });
}
