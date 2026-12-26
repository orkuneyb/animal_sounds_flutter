import 'dart:async';
import 'dart:math';

import 'package:animal_sounds_flutter/models/achievement.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/utils/system_bars.dart';
import 'package:animal_sounds_flutter/widgets/medal.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

/// Shows the achievement unlock celebration dialog.
/// Auto-dismisses after 3 seconds or can be tapped to dismiss.
void showAchievementUnlockDialog(
  BuildContext context,
  Achievement achievement,
) {
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel:
        MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (context, animation, secondaryAnimation) {
      // Without a Material the texts get the yellow lines of a missing style.
      return SystemBars(
        onDark: true,
        child: Material(
          type: MaterialType.transparency,
          child: _AchievementUnlockDialog(achievement: achievement),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.elasticOut,
        reverseCurve: Curves.easeInBack,
      );
      return ScaleTransition(
        scale: curved,
        child: FadeTransition(
          opacity: animation,
          child: child,
        ),
      );
    },
  );
}

class _AchievementUnlockDialog extends StatefulWidget {
  final Achievement achievement;

  const _AchievementUnlockDialog({required this.achievement});

  @override
  State<_AchievementUnlockDialog> createState() =>
      _AchievementUnlockDialogState();
}

class _AchievementUnlockDialogState extends State<_AchievementUnlockDialog>
    with TickerProviderStateMixin {
  late final AnimationController _confettiController;
  late final AnimationController _iconBounceController;
  late final List<_ConfettiParticle> _particles;
  final Random _random = Random();
  Timer? _autoDismiss;
  bool _dismissed = false;

  /// Closes the dialog exactly once. A second tap or the auto-dismiss timer
  /// firing during the exit animation must not pop the page underneath.
  void _dismiss() {
    if (_dismissed || !mounted) return;
    if (ModalRoute.of(context)?.isCurrent != true) {
      // Another celebration is on top; close this one after it has gone.
      _autoDismiss?.cancel();
      _autoDismiss = Timer(const Duration(milliseconds: 600), _dismiss);
      return;
    }
    _dismissed = true;
    _autoDismiss?.cancel();
    Navigator.of(context).pop();
  }

  @override
  void initState() {
    super.initState();

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..forward();

    _iconBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _particles = List.generate(20, (_) => _ConfettiParticle(_random));

    // Auto-dismiss after 3 seconds.
    _autoDismiss = Timer(const Duration(seconds: 3), _dismiss);
  }

  @override
  void dispose() {
    _autoDismiss?.cancel();
    _confettiController.dispose();
    _iconBounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _dismiss,
      behavior: HitTestBehavior.opaque,
      // A screen reader closes it with the barrier, which has a word for that.
      excludeFromSemantics: true,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Confetti particles
            AnimatedBuilder(
              animation: _confettiController,
              builder: (context, _) {
                return CustomPaint(
                  size: const Size(320, 400),
                  painter: _ConfettiPainter(
                    particles: _particles,
                    progress: _confettiController.value,
                  ),
                );
              },
            ),

            // On a low screen it shrinks instead of being cut.
            Padding(
              padding: const EdgeInsets.all(16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(width: 290, child: _buildSheet()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSheet() {
    final badge = widget.achievement;
    return PaperSheet(
      seed: 5,
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: CurvedAnimation(
              parent: _iconBounceController,
              curve: Curves.elasticOut,
            ),
            child: Medal(badge, size: 92, won: true),
          ),
          const SizedBox(height: 14),
          Text('achievement_unlocked'.tr(),
              textAlign: TextAlign.center, style: readText(16)),
          const SizedBox(height: 6),
          Text(badge.title.tr(),
              textAlign: TextAlign.center, style: inkText(24)),
          const SizedBox(height: 6),
          Text(badge.description.tr(args: ['${badge.maxProgress}']),
              textAlign: TextAlign.center, style: readText(16)),
          const SizedBox(height: 14),
          Text('achievement_great_job'.tr(),
              textAlign: TextAlign.center,
              style: inkText(20, color: Tones.leafDark)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Confetti painting
// ---------------------------------------------------------------------------

class _ConfettiParticle {
  final double startX; // 0..1 horizontal start
  final double startY; // 0..0.2 vertical start
  final double speed; // fall speed multiplier
  final double wobble; // horizontal wobble amplitude
  final double size;
  final Color color;
  final bool isStar;

  _ConfettiParticle(Random random)
      : startX = random.nextDouble(),
        startY = random.nextDouble() * 0.15,
        speed = 0.5 + random.nextDouble() * 0.8,
        wobble = 0.02 + random.nextDouble() * 0.06,
        size = 4 + random.nextDouble() * 6,
        color = _confettiColors[random.nextInt(_confettiColors.length)],
        isStar = random.nextBool();

  static const List<Color> _confettiColors = [
    Color(0xFFFF6B6B),
    Color(0xFFFFD93D),
    Color(0xFF6BCB77),
    Color(0xFF4D96FF),
    Color(0xFFFF9E80),
    Color(0xFFB388FF),
    Color(0xFF80DEEA),
    Color(0xFFFF80AB),
  ];
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final x = size.width * p.startX +
          sin(progress * pi * 4 * p.speed) * size.width * p.wobble;
      final y = size.height * p.startY + progress * size.height * p.speed;
      final opacity = (1.0 - progress).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = p.color.withValues(alpha: opacity * 0.85)
        ..style = PaintingStyle.fill;

      if (p.isStar) {
        _drawStar(canvas, Offset(x, y), p.size, paint);
      } else {
        canvas.drawCircle(Offset(x, y), p.size / 2, paint);
      }
    }
  }

  void _drawStar(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path();
    const points = 5;
    final outerR = size / 2;
    final innerR = outerR * 0.4;

    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = (pi / points) * i - pi / 2;
      final x = center.dx + r * cos(angle);
      final y = center.dy + r * sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
