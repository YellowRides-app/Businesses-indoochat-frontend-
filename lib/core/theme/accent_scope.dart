import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_theme.dart';

/// Gives everything below it another accent than the app's (a chat with its own theme collection).
///
/// Shared widgets read their accent with [AccentScope.of], which is the app accent outside a scope.
/// Bottom sheets and dialogs opened from inside keep the accent (it is an [InheritedTheme]);
/// pages pushed from inside go back to the app accent.
class AccentScope extends InheritedTheme {
  const AccentScope({super.key, required this.colors, required super.child});
  final AccentColors colors;

  static AccentColors of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AccentScope>()?.colors ?? AccentColors.app;

  /// [child] with [colors] as accent, Material widgets (text fields, text buttons, spinners) included.
  static Widget themed({required AccentColors colors, required Widget child}) => AccentScope(
    colors: colors,
    child: Theme(
      data: AppTheme.current(primary: colors.primary),
      child: child,
    ),
  );

  @override
  bool updateShouldNotify(AccentScope old) => old.colors != colors;

  @override
  Widget wrap(BuildContext context, Widget child) => AccentScope(colors: colors, child: child);
}
