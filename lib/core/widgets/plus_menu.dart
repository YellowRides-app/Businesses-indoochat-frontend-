import 'package:material_ui/material_ui.dart';

import '../l10n/app_language.dart';
import '../layout/adaptive.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

/// The round "+" in a tab's header: opens a menu under itself, and the page of the chosen entry.
class PlusMenuButton extends StatelessWidget {
  const PlusMenuButton({super.key, required this.items});
  final List<(IconData, String, Widget Function())> items;

  Future<void> _open(BuildContext context) async {
    // Under the button, wherever the list pane is in the window. Asked again whenever the window
    // changes size, so an open menu stays with its "+" while the phone is folded or turned.
    var last = RelativeRect.fill;
    RelativeRect underButton(BuildContext _, BoxConstraints _) {
      if (!context.mounted) return last;
      final button = context.findRenderObject()! as RenderBox;
      final overlay = Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
      return last = RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(button.size.bottomLeft(const Offset(0, 6)), ancestor: overlay),
          button.localToGlobal(button.size.bottomRight(const Offset(0, 6)), ancestor: overlay),
        ),
        Offset.zero & overlay.size,
      );
    }

    final i = await showMenu<int>(
      context: context,
      positionBuilder: underButton,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.border),
      ),
      items: [
        for (var i = 0; i < items.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: 46,
            child: Row(
              children: [
                Icon(items[i].$1, color: AppColors.primary, size: 21),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(tr(items[i].$2), style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
      ],
    );
    if (i == null || !context.mounted) return;
    openPage(context, items[i].$3());
  }

  @override
  Widget build(BuildContext context) =>
      CircleIconBtn(icon: Icons.add_rounded, tooltip: 'Business quick actions', bg: AppColors.primary, fg: Colors.white, onTap: () => _open(context));
}
