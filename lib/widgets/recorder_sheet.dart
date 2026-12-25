import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../utils/colors/colors.dart';
import 'voice_recorder_widget.dart';

/// Lets the child record its own voice and compare it with the [animal].
Future<void> showRecorderSheet(BuildContext context, Animal animal) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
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
    );
