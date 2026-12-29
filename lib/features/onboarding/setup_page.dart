import 'package:material_ui/material_ui.dart';

import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';

/// One step of signing up. Phones: fills the screen, with the button at the bottom.
/// Unfolded phones: a plain page with everything in a column in the middle. Tablets: that column is a card.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.bar, required this.body, required this.button});

  final TopBar bar;

  /// A list, with `shrinkWrap: SetupPage.isWide(context)`, or a page that fills its height.
  final Widget body;
  final Widget button;

  /// Everything in the middle of the window.
  static bool isWide(BuildContext context) {
    final window = MediaQuery.sizeOf(context);
    return window.width >= Breakpoints.rail && window.height >= Breakpoints.rail;
  }

  /// Room enough around the column for a card, also with the keyboard open.
  static bool isCard(BuildContext context) => isWide(context) && MediaQuery.sizeOf(context).height >= 720;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  /// What is typed, and the open keyboard, stay when folding the phone changes the layout.
  final _body = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final body = KeyedSubtree(key: _body, child: widget.body);
    if (!SetupPage.isWide(context)) {
      return Scaffold(
        appBar: widget.bar,
        body: PageWidth(child: body),
        bottomNavigationBar: BottomCta(child: widget.button),
      );
    }
    if (!SetupPage.isCard(context)) {
      return Scaffold(
        appBar: widget.bar,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: body),
                  Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), child: widget.button),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.chatCanvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520, maxHeight: 860),
              child: Material(
                color: AppColors.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                  side: BorderSide(color: AppColors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    widget.bar,
                    Flexible(child: body),
                    BottomCta(child: widget.button),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
