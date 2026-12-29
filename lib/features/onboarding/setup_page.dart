import 'package:material_ui/material_ui.dart';

import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';

/// One step of signing up. On phones it fills the screen with the button at the bottom;
/// on tablets and unfolded phones it is a card in the middle, as high as what is in it.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.bar, required this.body, required this.button});

  final TopBar bar;

  /// A list, with `shrinkWrap: SetupPage.isCard(context)`, or a page that fills its height.
  final Widget body;
  final Widget button;

  static bool isCard(BuildContext context) {
    final window = MediaQuery.sizeOf(context);
    return window.width >= Breakpoints.rail && window.height >= Breakpoints.rail;
  }

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  /// What is typed, and the open keyboard, stay when folding the phone turns the card into a page.
  final _body = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final body = KeyedSubtree(key: _body, child: widget.body);
    if (!SetupPage.isCard(context)) {
      return Scaffold(
        appBar: widget.bar,
        body: PageWidth(child: body),
        bottomNavigationBar: BottomCta(child: widget.button),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.chatCanvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => Center(
            child: Padding(
              // With the keyboard open the card uses all the height that is left.
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: box.maxHeight < 520 ? 8 : 24),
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
      ),
    );
  }
}
