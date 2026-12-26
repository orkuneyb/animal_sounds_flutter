import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Lets the page lie under the bars of the phone, as Android 15 does by
/// itself. Up to Android 9 it changes nothing: there the lower bar has the
/// colour of wood, see `android:navigationBarColor` in styles.xml.
Future<void> drawBehindSystemBars() =>
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

/// The status bar and the navigation bar as [child] needs them: a dark clock
/// and battery, and buttons that can be seen on the ground of the page, which
/// lies under them.
///
/// Left alone, Flutter takes a transparent app bar for black and draws the
/// clock white, and Android puts a white bar under the buttons.
class SystemBars extends StatelessWidget {
  const SystemBars({super.key, this.onDark = false, required this.child});

  /// White buttons, for dark wood or earth under them and for a page that is
  /// dimmed behind a window. Nearly every page has a light ground.
  final bool onDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Asked for so that a change of the bars builds this anew. What it says is
    // of no use here: in a window the bar is already taken off.
    MediaQuery.viewPaddingOf(context);
    final under = View.of(context).viewPadding.bottom > 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Also beside itself: a window does not reach down to the bar.
      sized: false,
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        // A page that ends above the bar leaves it to Android and its wood.
        systemNavigationBarColor: under ? Colors.transparent : null,
        systemNavigationBarIconBrightness: 
            under && !onDark ? Brightness.dark : Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: child,
    );
  }
}

/// The bars of every page that does not ask for others. Without it a light
/// page keeps the white clock of the page seen before.
Widget withSystemBars(BuildContext context, Widget? child) =>
    SystemBars(child: child ?? const SizedBox.shrink());
