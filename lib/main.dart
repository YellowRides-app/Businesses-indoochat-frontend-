import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';

import 'app.dart';
import 'core/l10n/app_language.dart';
import 'core/theme/app_theme.dart';
import 'state/appearance.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Touch / mouse-drag events can arrive unevenly (simulator panels, some phones).
  // Resampling lines them up with each screen frame, so dragging a list moves it
  // smoothly instead of in small jumps.
  GestureBinding.instance.resamplingEnabled = true;
  AppText.preload();
  // Settings → Conversation Experience (theme, chat colour, wallpaper) saved on this phone.
  await Appearance.instance.load(WidgetsBinding.instance.platformDispatcher.platformBrightness);
  // Settings → App Language.
  await AppLocale.instance.load(WidgetsBinding.instance.platformDispatcher.locale);
  runApp(const IndooChatBusinessApp());
}
