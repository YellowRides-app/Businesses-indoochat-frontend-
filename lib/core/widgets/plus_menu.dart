import 'package:material_ui/material_ui.dart';

import '../l10n/app_language.dart';
import '../layout/adaptive.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

/// The round "+" in a tab's header: opens a menu under itself, and the page of the chosen entry.
class PlusMenuButton extends StatelessWidget {
  const PlusMenuButton({super.key, required this.items});

  /// Icon, name and page. The menu gives the icon its size and colour.
  final List<(Widget, String, Widget Function())> items;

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

    // Flip cover screen, phone on its side: two columns, so every entry is visible without scrolling.
    final short = Breakpoints.isShort(MediaQuery.sizeOf(context).height);
    closeKeyboard();
    final i = await showMenu<int>(
      context: context,
      positionBuilder: underButton,
      constraints: short ? const BoxConstraints.tightFor(width: 376) : null,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.border),
      ),
      items: short
          ? [
              for (var i = 0; i < items.length; i += 2) _MenuRow([for (var k = i; k < i + 2 && k < items.length; k++) (k, items[k].$1, items[k].$2)]),
            ]
          : [
              for (var i = 0; i < items.length; i++)
                PopupMenuItem<int>(
                  value: i,
                  height: 46,
                  child: Row(
                    children: [
                      IconTheme(
                        data: IconThemeData(color: AppColors.primary, size: 21),
                        child: items[i].$1,
                      ),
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

/// Two entries of the menu next to each other.
class _MenuRow extends PopupMenuEntry<int> {
  const _MenuRow(this.entries);
  final List<(int, Widget, String)> entries;

  @override
  double get height => 44;

  @override
  bool represents(int? value) => entries.any((e) => e.$1 == value);

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.height,
    child: Row(
      children: [
        for (final (value, icon, label) in widget.entries)
          Expanded(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: () => Navigator.pop(context, value),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
                  child: Row(
                    children: [
                      IconTheme(
                        data: IconThemeData(color: AppColors.primary, size: 20),
                        child: icon,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tr(label),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600, fontSize: 13.5, height: 1.2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (widget.entries.length == 1) const Expanded(child: SizedBox()),
      ],
    ),
  );
}
