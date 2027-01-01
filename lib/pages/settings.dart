import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/paper_rows.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/pages/language_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/providers/settings_provider.dart';
import 'package:animal_sounds_flutter/services/app_language.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/services/notification_service.dart';
import 'package:animal_sounds_flutter/utils/system_bars.dart';
import 'package:animal_sounds_flutter/widgets/link_failed_message.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:app_settings/app_settings.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _version = '';

  // Notification state
  bool _dailyReminderEnabled = false;
  TimeOfDay _dailyReminderTime = const TimeOfDay(hour: 10, minute: 0);
  bool _streakReminderEnabled = false;
  final NotificationService _notificationService = NotificationService();

  /// Whether the phone lets notifications through. Without that no reminder
  /// counts as on, whatever was saved.
  bool _allowed = true;

  /// What a parent switched on while it did not; done once it does.
  bool _wantsDaily = false, _wantsStreak = false;

  late final AppLifecycleListener _lifecycle =
      AppLifecycleListener(onResume: _lookAgain);

  @override
  void initState() {
    super.initState();
    _getAppVersion();
    _loadNotificationPrefs();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _getAppVersion() async {
    final PackageInfo packageInfo = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _version = '${packageInfo.version} (${packageInfo.buildNumber})';
    });
  }

  Future<void> _loadNotificationPrefs() async {
    final dailyEnabled = await _notificationService.isDailyReminderEnabled();
    final dailyTime = await _notificationService.getDailyReminderTime();
    final streakEnabled = await _notificationService.isStreakReminderEnabled();
    final allowed = await _notificationService.areAllowed();
    if (!mounted) return;
    setState(() {
      _allowed = allowed;
      _dailyReminderEnabled = dailyEnabled;
      _dailyReminderTime = dailyTime;
      _streakReminderEnabled = streakEnabled;
    });
  }

  /// The parent may come back from the settings of the phone.
  Future<void> _lookAgain() async {
    await _loadNotificationPrefs();
    if (!mounted || !_allowed) return;
    if (_wantsDaily) await _onDailyReminderToggled(true);
    if (mounted && _wantsStreak) await _onStreakReminderToggled(true);
  }

  /// Asks for the permission if it is missing. False when it is refused.
  Future<bool> _mayRemind() async {
    final allowed = await _notificationService.requestPermission();
    if (mounted) setState(() => _allowed = allowed);
    return allowed;
  }

  Future<void> _onDailyReminderToggled(bool value) async {
    if (value && !await _mayRemind()) {
      _wantsDaily = true;
      return;
    }
    if (!mounted) return;
    setState(() {
      _dailyReminderEnabled = value;
      _wantsDaily = false;
    });
    if (value) {
      await _notificationService.scheduleDailyReminder(_dailyReminderTime);
    } else {
      await _notificationService.cancelDailyReminder();
    }
  }

  Future<void> _onStreakReminderToggled(bool value) async {
    if (value && !await _mayRemind()) {
      _wantsStreak = true;
      return;
    }
    if (!mounted) return;
    setState(() {
      _streakReminderEnabled = value;
      _wantsStreak = false;
    });
    if (value) {
      await _notificationService.scheduleStreakReminder();
    } else {
      await _notificationService.cancelStreakReminder();
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dailyReminderTime,
      builder: (_, window) => SystemBars(onDark: true, child: window!),
    );
    if (picked != null) {
      setState(() => _dailyReminderTime = picked);
      if (_dailyReminderEnabled) {
        await _notificationService.scheduleDailyReminder(picked);
      }
    }
  }

  void _openVolume() {
    AppSettings.openAppSettingsPanel(AppSettingsPanelType.volume);
  }

  IconData _volumeIcon(double level) {
    if (level <= 0.0) return Icons.volume_off_rounded;
    if (level < 0.4) return Icons.volume_down_rounded;
    return Icons.volume_up_rounded;
  }

  /// Parent-gated restore; finding nothing only reports it (never revokes).
  Future<void> _restorePurchases(BuildContext context) async {
    final passed = await ParentGateWidget.showAsDialog(context);
    if (!passed || !context.mounted) return;
    await restorePurchases(context);
  }

  /// Parent-gated: a child who cannot read would not find the way back.
  Future<void> _chooseLanguage() async {
    final passed = await ParentGateWidget.showAsDialog(context);
    if (!passed || !mounted) return;
    await Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => const LanguagePage()));
  }

  /// Parent-gated, because the page opens outside the app.
  Future<void> _openPrivacyPolicy() async {
    final passed = await ParentGateWidget.showAsDialog(context);
    if (!passed) return;
    const url = ExternalLinks.privacyPolicyUrl;
    if (await ExternalLinks.open(url) || !mounted) return;
    showLinkFailedMessage(context, url);
  }

  @override
  Widget build(BuildContext context) => PaperPage(
        title: 'settings'.tr(),
        child: PaperScroll(children: [
          PaperHeading('sound_settings'.tr()),
          PaperRows(seed: 3, children: [
            PaperRow(
              Icons.speaker_rounded,
              color: Tones.plankDark,
              title: 'system_volume'.tr(),
              text: 'adjust_system_volume'.tr(),
              onTap: _openVolume,
            ),
            _buildLoudness(context.watch<SettingsProvider>()),
            PaperSwitch(
              Icons.record_voice_over_rounded,
              color: Tones.pawDark,
              title: 'read_names'.tr(),
              text: 'read_names_desc'.tr(),
              value: context.watch<SettingsProvider>().readNames,
              onChanged: (value) =>
                  context.read<SettingsProvider>().readNames = value,
            ),
          ]),
          const SizedBox(height: 24),
          PaperHeading('language_settings'.tr()),
          PaperRows(seed: 6, children: [
            PaperRow(
              // Whoever cannot read the page finds it by this sign.
              Icons.language_rounded,
              color: const Color(0xFF1F5F96),
              title: AppLanguage.nameOf(context.locale),
              onTap: _chooseLanguage,
            ),
          ]),
          const SizedBox(height: 24),
          PaperHeading('notifications'.tr()),
          _buildReminders(context),
          const SizedBox(height: 24),
          PaperHeading('purchases'.tr()),
          PaperRows(seed: 5, children: [
            if (!context.watch<PurchaseProvider>().adsRemoved)
              PaperRow(
                Icons.block_rounded,
                color: Tones.leafDark,
                title: 'remove_ads'.tr(),
                onTap: () => openRemoveAds(context, source: 'settings'),
              ),
            PaperRow(
              Icons.restore_rounded,
              title: 'restore_purchases'.tr(),
              end: const SizedBox.shrink(),
              onTap: () => _restorePurchases(context),
            ),
          ]),
          const SizedBox(height: 24),
          PaperHeading('app_info'.tr()),
          PaperRows(seed: 8, children: [
            PaperRow(
              Icons.info_rounded,
              title: 'version'.tr(),
              end: Text(_version, style: readText(16)),
            ),
            PaperRow(
              Icons.code_rounded,
              title: 'developer'.tr(),
              end: Text('DevOrk', style: readText(16)),
            ),
            PaperRow(
              Icons.privacy_tip_rounded,
              title: 'privacy_policy'.tr(),
              onTap: _openPrivacyPolicy,
            ),
          ]),
        ]),
      );

  Widget _buildReminders(BuildContext context) {
    final daily = _dailyReminderEnabled && _allowed;
    final wanted = _dailyReminderEnabled ||
        _streakReminderEnabled ||
        _wantsDaily ||
        _wantsStreak;
    final words = daily ? Tones.bark : PaperRow.resting;
    return PaperRows(seed: 4, children: [
      if (!_allowed && wanted)
        PaperRow(
          Icons.notifications_off_rounded,
          color: Tones.berryDark,
          title: 'notifications_off'.tr(),
          onTap: () => AppSettings.openAppSettings(
              type: AppSettingsType.notification),
        ),
      PaperSwitch(
        Icons.notifications_active_rounded,
        color: Tones.pawDark,
        title: 'daily_reminder'.tr(),
        text: 'daily_reminder_desc'.tr(),
        value: daily,
        onChanged: _onDailyReminderToggled,
      ),
      PaperRow(
        Icons.schedule_rounded,
        color: words,
        words: words,
        title: 'reminder_time'.tr(),
        text: 'reminder_time_desc'.tr(),
        // Large letters would leave no width for the title.
        end: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 76),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _dailyReminderTime.format(context),
              style: inkText(17,
                  color: daily ? Tones.leafDark : words),
            ),
          ),
        ),
        onTap: daily ? _pickReminderTime : null,
      ),
      PaperSwitch(
        Icons.local_fire_department_rounded,
        color: Tones.berryDark,
        title: 'streak_reminder'.tr(),
        text: 'streak_reminder_desc'.tr(),
        value: _streakReminderEnabled && _allowed,
        onChanged: _onStreakReminderToggled,
      ),
    ]);
  }

  /// How loud the app is, apart from the volume of the phone.
  Widget _buildLoudness(SettingsProvider settings) {
    final level = settings.getAnimalSoundLevel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text('app_sound_level'.tr(), style: inkText(17))),
              const SizedBox(width: 8),
              Text('${(level * 100).round()}%',
                  style: inkText(17, color: Tones.leafDark)),
            ],
          ),
          Row(
            children: [
              Icon(_volumeIcon(level), size: 26, color: Tones.leafDark),
              Expanded(
                child: Slider(
                  value: level,
                  onChanged: (value) => settings.setAnimalSoundLevel = value,
                ),
              ),
              const Icon(Icons.volume_up_rounded,
                  size: 26, color: Tones.leafDark),
            ],
          ),
        ],
      ),
    );
  }
}
