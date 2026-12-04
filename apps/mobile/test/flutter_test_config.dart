import 'dart:async';

import 'package:lifeos_mobile/theme/theme_controller.dart';
import 'package:lifeos_mobile/theme/tokens.dart';

/// Most widget tests describe the Classic look (its copy and its light/dark
/// switch), so they start in Classic. Look tests (test/looks_test.dart) pick
/// Beast Mode or Level Up themselves; the app default stays Beast Mode.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  ThemeController.defaultLook = Look.classic;
  await testMain();
}
