import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Dark clock and battery, for app bars that let a light page show through.
/// Left alone, Flutter takes a transparent bar for black and draws them white.
const darkStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);

/// The status bar of every page that does not ask for another one. Without it
/// a light page keeps the white clock of the coloured page seen before.
Widget withDarkStatusBar(BuildContext context, Widget? child) =>
    AnnotatedRegion<SystemUiOverlayStyle>(
      value: darkStatusBar,
      child: child ?? const SizedBox.shrink(),
    );
