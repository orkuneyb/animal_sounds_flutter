import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../utils/system_bars.dart';
import 'voice_recorder_widget.dart';

/// Lets the child record its own voice and compare it with the [animal].
Future<void> showRecorderSheet(BuildContext context, Animal animal) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SystemBars(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            // The recorder would otherwise stretch over the whole screen.
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 440),
              child: SingleChildScrollView(
                child: VoiceRecorderWidget(
                  animalSoundPath: animal.soundPath,
                  animalName: animal.name.tr(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
