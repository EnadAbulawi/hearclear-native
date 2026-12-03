import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../l10n/strings.dart';
import '../../../native_bridge/audio_bridge.dart';
import '../controllers/listening_controller.dart';

class SafetyAction extends GetView<ListeningController> {
  const SafetyAction({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final state = controller.status.value.state;
    return switch (state) {
      SessionState.listening => IconButton(
        tooltip: label(context, 'Mute now', 'اكتم الصوت الآن'),
        color: Theme.of(context).colorScheme.error,
        onPressed: controller.mute,
        icon: const Icon(Icons.volume_off_rounded),
      ),
      SessionState.starting ||
      SessionState.muted ||
      SessionState.callPaused ||
      SessionState.callWaiting ||
      SessionState.paused => IconButton(
        tooltip: label(context, 'Stop listening', 'أوقف الاستماع'),
        color: Theme.of(context).colorScheme.error,
        onPressed: controller.stop,
        icon: const Icon(Icons.stop_rounded),
      ),
      SessionState.idle => const SizedBox.shrink(),
    };
  });
}
