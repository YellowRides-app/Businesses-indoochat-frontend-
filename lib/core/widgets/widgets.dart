import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_language.dart';
import '../layout/adaptive.dart';
import '../theme/accent_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// 38px circular icon button used in app bars (back, call, more…).
class CircleIconBtn extends StatelessWidget {
  const CircleIconBtn({super.key, this.icon, this.drawing, this.onTap, this.size = 40, this.bg, this.fg, this.tooltip, this.badge});

  final IconData? icon;

  /// Instead of [icon]: a picture that takes its size and colour from the icon theme.
  final Widget? drawing;
  final VoidCallback? onTap;
  final double size;
  final Color? bg;
  final Color? fg;
  final String? tooltip;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final bg = this.bg ?? AppColors.input;
    final fg = this.fg ?? AppColors.ink;
    final btn = Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: drawing == null
              ? Icon(icon, size: size * 0.52, color: fg)
              : IconTheme(
                  data: IconThemeData(size: size * 0.52, color: fg),
                  child: Center(child: drawing),
                ),
        ),
      ),
    );
    final w = badge == null
        ? btn
        : Stack(
            clipBehavior: Clip.none,
            children: [
              btn,
              PositionedDirectional(end: -2, top: -2, child: badge!),
            ],
          );
    return tooltip == null ? w : Tooltip(message: tr(tooltip!), child: w);
  }
}

class BackBtn extends StatelessWidget {
  const BackBtn({super.key, this.icon = Icons.arrow_back_rounded});
  final IconData icon;
  @override
  Widget build(BuildContext context) => TabPanes.isBasePage(context)
      ? const SizedBox.shrink() // its list is right next to it
      : CircleIconBtn(icon: icon, tooltip: 'Back', onTap: () => Navigator.of(context).maybePop());
}

/// White clock and battery on the screens that are always dark (calls, camera, scanner).
class DarkScreen extends StatelessWidget {
  const DarkScreen({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: AppColors.callBg),
    child: child,
  );
}

/// Standard top bar: back button + centered/left title + actions,
/// with a hairline border bottom.
class TopBar extends StatelessWidget implements PreferredSizeWidget {
  const TopBar({super.key, required this.title, this.leading, this.actions = const [], this.center = false, this.showBack = true, this.subtitle, this.color});

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final bool center;
  final bool showBack;

  /// Same colour as the page, for a bar without a line under it.
  final Color? color;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        border: color != null ? null : Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: context.keyboardFillsWindow
            ? const SizedBox(width: double.infinity)
            : SizedBox(
                // Flip cover screen, phone on its side: a lower bar leaves more room for the page.
                height: context.short ? 48 : 60,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      if (leading != null) leading! else if (showBack) const BackBtn(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              tr(title),
                              style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (subtitle != null) Text(tr(subtitle!), style: AppText.labelXs),
                          ],
                        ),
                      ),
                      if (center && actions.isEmpty) SizedBox(width: showBack || leading != null ? 52 : 12),
                      ...actions.expand((a) => [const SizedBox(width: 8), a]),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

/// Large left-aligned title used on the 5 main tabs ("Inbox", "Tools"…).
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, this.actions = const [], this.search});
  final String title;

  /// Search box in the title row: saves a line on short windows (Flip cover screen, phone on its side).
  final Widget? search;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final heading = Text(
      tr(title),
      style: AppText.titleXl.copyWith(fontSize: context.short ? 23 : 26, fontWeight: FontWeight.w800),
    );
    return Padding(
      padding: context.short ? const EdgeInsets.fromLTRB(16, 6, 16, 4) : const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: LayoutBuilder(
        builder: (context, box) {
          // Too narrow for title, search and buttons in one row (list pane of a phone on its
          // side): the search box gets the room, the rail already shows which tab this is.
          final withTitle = search == null || box.maxWidth - actions.length * 50 >= 200;
          return Row(
            children: [
              if (search != null) ...[
                if (withTitle) ...[
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.25),
                    child: FittedBox(fit: BoxFit.scaleDown, child: heading),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(child: SizedBox(height: 40, child: search)),
              ] else
                Expanded(
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: heading),
                ),
              ...actions.expand((a) => [const SizedBox(width: 10), a]),
            ],
          );
        },
      ),
    );
  }
}

/// Gradient pill CTA (52px, radius 24) with a soft shadow in the accent.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.destructive = false});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: enabled ? 1 : 0.6,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: destructive ? LinearGradient(colors: [AppColors.destructive, Color(0xFFC62828)]) : AccentScope.of(context).ctaGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: enabled ? AccentScope.of(context).ctaShadow : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: loading
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 8)],
                        Flexible(
                          child: Text(
                            tr(label),
                            overflow: TextOverflow.ellipsis,
                            style: AppText.labelLg.copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom-anchored CTA area with hairline top border.
class BottomCta extends StatelessWidget {
  const BottomCta({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    // Stays above the keyboard, except where that would leave no room for the field being typed in.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height;
    final lift = height - keyboard > 380 ? keyboard : 0.0;
    final gap = Breakpoints.isShort(height) ? 8.0 : 12.0;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(16, gap, 16, gap + lift),
      child: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child),
        ),
      ),
    );
  }
}

class OutlineBtn extends StatelessWidget {
  const OutlineBtn({super.key, required this.label, required this.onTap, this.icon, this.color});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AccentScope.of(context).primary;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, color: color, size: 20), const SizedBox(width: 8)],
              Flexible(
                child: Text(
                  tr(label),
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelLg.copyWith(color: color, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Initials avatar (ZK, AR…) with optional online dot.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.initials, this.size = 48, this.online = false, this.highlighted = false, this.bg, this.fg});
  final String initials;
  final double size;
  final bool online;
  final bool highlighted;
  final Color? bg;
  final Color? fg;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: bg ?? (highlighted ? AccentScope.of(context).tint : AppColors.input),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: AppText.labelLg.copyWith(fontSize: size * 0.34, color: fg ?? (highlighted ? AccentScope.of(context).deep : AppColors.ink)),
            ),
          ),
          if (online)
            PositionedDirectional(
              end: size * 0.02,
              bottom: size * 0.04,
              child: Container(
                width: size * 0.24,
                height: size * 0.24,
                decoration: BoxDecoration(
                  color: AppColors.online,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small coloured chip (In Stock, order ref, status…).
class LabelChip extends StatelessWidget {
  const LabelChip({super.key, required this.text, required this.fg, required this.bg, this.dot = false, this.onTap});

  final String text;
  final Color fg;
  final Color bg;
  final bool dot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: dot ? 10 : 8, vertical: dot ? 5 : 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                tr(text),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.labelMd.copyWith(color: fg, fontSize: dot ? 13 : 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Filter pill used in inbox / catalog / broadcast.
class FilterPill extends StatelessWidget {
  const FilterPill({super.key, required this.label, required this.selected, required this.onTap, this.dotColor, this.compact = false});
  final String label;
  final bool compact;
  final bool selected;
  final VoidCallback onTap;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AccentScope.of(context).tint : AppColors.input,
      shape: StadiumBorder(side: BorderSide(color: selected ? AccentScope.of(context).tint : AppColors.border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  tr(label),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelMd.copyWith(
                    color: selected ? AccentScope.of(context).deep : AppColors.ink2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, this.onChanged, this.controller, this.autofocus = false, this.compact = false});
  final String hint;

  /// Smaller icon space, for the narrow box in a title row.
  final bool compact;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      autofocus: autofocus,
      style: AppText.bodyMd.copyWith(fontSize: 15),
      decoration: InputDecoration(
        hintText: tr(hint),
        prefixIcon: Icon(Icons.search_rounded, color: AppColors.ink3, size: compact ? 20 : null),
        prefixIconConstraints: compact ? const BoxConstraints(minWidth: 36, minHeight: 40) : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: AccentScope.of(context).primary, width: 1.5),
        ),
      ),
    );
  }
}

/// iOS-style toggle (green when on) matching the Stitch designs.
class Toggle extends StatelessWidget {
  const Toggle({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      button: true,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: 50,
          height: 30,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: value ? AppColors.toggleOn : AppColors.soft(const Color(0xFFCBD6DA)), borderRadius: BorderRadius.circular(20)),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 3, offset: Offset(0, 1))],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded bordered card container.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.child, this.padding = EdgeInsets.zero, this.color});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    // A Material, so taps on rows inside show their ripple.
    return Material(
      color: color ?? AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Row: tinted icon square + title/subtitle + chevron.
class NavRow extends StatelessWidget {
  const NavRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.iconBg,
    this.iconColor,
    this.showDivider = true,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconBg;
  final Color? iconColor;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final iconBg = this.iconBg ?? AppColors.input;
    final iconColor = this.iconColor ?? AppColors.ink2;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: context.short ? 7 : 12),
        decoration: BoxDecoration(
          border: showDivider ? Border(bottom: BorderSide(color: AppColors.border)) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(title), style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w600, fontSize: 15.5)),
                  if (subtitle != null) ...[const SizedBox(height: 2), Text(tr(subtitle!), style: AppText.sub)],
                ],
              ),
            ),
            trailing ?? Icon(Icons.chevron_right_rounded, color: AppColors.ink3),
          ],
        ),
      ),
    );
  }
}

/// Labelled form field ("Business Name *").
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6, top: 4),
    child: Text(
      tr(text),
      style: AppText.labelXs.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink2),
    ),
  );
}

/// Heading above a card on a tab ("Status", "Grow your business").
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: context.short ? const EdgeInsets.fromLTRB(16, 10, 16, 6) : const EdgeInsets.fromLTRB(16, 18, 16, 10),
    child: Text(
      tr(text),
      style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700, fontSize: context.short ? 16 : null),
    ),
  );
}

class SmallCaps extends StatelessWidget {
  const SmallCaps(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AppColors.ink3;
    return Text(
      tr(text).toUpperCase(),
      style: AppText.labelSm.copyWith(color: color, letterSpacing: capsSpacing(tr(text), 0.8), fontSize: 11.5),
    );
  }
}

String formatInr(double v) {
  final s = v.toStringAsFixed(0);
  // Indian grouping: 1,23,456
  if (s.length <= 3) return '₹$s';
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '₹${parts.join(',')},$last3';
}

OverlayEntry? _toast;

/// Short message above the bottom bar. Drawn over the whole app, so it stays on screen
/// when the page that showed it closes, and shows once when two panes are open.
void showToast(BuildContext context, String message, {IconData icon = Icons.check_circle_rounded}) {
  final overlay = appNavigatorKey.currentState?.overlay ?? Overlay.of(context, rootOverlay: true);
  _toast?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Toast(
      message: message,
      icon: icon,
      onDone: () {
        if (_toast != entry) return;
        _toast = null;
        entry.remove();
      },
    ),
  );
  _toast = entry;
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({required this.message, required this.icon, required this.onDone});
  final String message;
  final IconData icon;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 180))..forward();
  late final Timer _hide = Timer(const Duration(milliseconds: 2000), () async {
    await _c.reverse();
    if (mounted) widget.onDone();
  });

  @override
  void initState() {
    super.initState();
    _hide; // start the clock
  }

  @override
  void dispose() {
    _hide.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Positioned(
      left: 16 + media.padding.left,
      right: 16 + media.padding.right,
      bottom: 88 + math.max(media.viewInsets.bottom, media.padding.bottom),
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _c,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Semantics(
                liveRegion: true,
                child: Material(
                  color: AppColors.dark ? const Color(0xFF22323A) : AppColors.ink,
                  elevation: 6,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Icon(widget.icon, color: AppColors.saffronGold, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(tr(widget.message), style: AppText.labelMd.copyWith(color: Colors.white)),
                        ),
                      ],
                    ),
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

/// Wrap a [TextField] that sits inside a scrolling form.
///
/// On iOS a finger (or simulator mouse) that rests on an unfocused text field
/// before dragging is taken by the field, so the page would not scroll. While
/// the field is not being edited this lets drags scroll the page and a tap
/// opens the field for typing; once focused it behaves like a normal field.
class ScrollSafeField extends StatefulWidget {
  const ScrollSafeField({super.key, required this.child});
  final Widget child;

  @override
  State<ScrollSafeField> createState() => _ScrollSafeFieldState();
}

class _ScrollSafeFieldState extends State<ScrollSafeField> {
  final _scope = FocusNode(skipTraversal: true, canRequestFocus: false);
  bool _editing = false;

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  void _open() {
    final target = _scope.descendants.where((n) => n.canRequestFocus).firstOrNull;
    target?.requestFocus();
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _scope,
    onFocusChange: (v) => setState(() => _editing = v),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _editing ? null : _open,
      child: IgnorePointer(ignoring: !_editing, child: widget.child),
    ),
  );
}

/// Dialog with a box to type in. Where the keyboard fills the window (Flip cover screen) only a small
/// title and the box are shown; the buttons come back when the keyboard closes.
class TypingDialog extends StatelessWidget {
  const TypingDialog({super.key, required this.title, this.note, required this.content, required this.actions});
  final String title;

  /// Explanation above the box.
  final String? note;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final tight = context.keyboardFillsWindow;
    return AlertDialog(
      scrollable: true,
      insetPadding: tight ? const EdgeInsets.symmetric(horizontal: 24, vertical: 2) : null,
      titlePadding: tight ? const EdgeInsets.fromLTRB(16, 6, 16, 0) : null,
      contentPadding: tight ? const EdgeInsets.fromLTRB(16, 4, 16, 6) : null,
      title: Text(
        title,
        maxLines: tight ? 1 : null,
        overflow: tight ? TextOverflow.ellipsis : null,
        style: tight ? AppText.labelMd.copyWith(color: AppColors.ink) : null,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (note != null && !tight) ...[Text(note!, style: AppText.sub), const SizedBox(height: 12)],
          KeyedSubtree(key: const ValueKey('box'), child: content),
        ],
      ),
      actions: tight ? null : actions,
    );
  }
}
