import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/accent_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';

/// Quick reactions shown when a message is held down.
const quickReactions = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

/// More emojis behind the "+" button.
const moreReactions = [
  '👍', '❤️', '😂', '😮', '😢', '🙏', '🔥', '🎉', '👏', '😍', '🤩', '😊', //
  '😅', '🤔', '😎', '🥳', '💯', '✅', '👌', '🙌', '💐', '🛍️', '📦', '🤝',
];

enum MessageAction { reply, copy, translate, forward, star, delete }

/// Long-press menu: reaction bar on top, the message itself, then actions.
/// Reactions are applied here; the chosen action is returned to the chat.
Future<MessageAction?> showMessageActions(BuildContext context, {required Message message, required Widget preview}) {
  // showGeneralDialog does not carry the chat's accent over by itself.
  final themes = InheritedTheme.capture(from: context, to: Navigator.of(context).context);
  return showGeneralDialog<MessageAction>(
    context: context,
    useRootNavigator: false, // over the chat only, not the chat list next to it
    barrierDismissible: true,
    barrierLabel: 'Close message menu',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (ctx, _, _) => themes.wrap(_ActionsOverlay(message: message, preview: preview)),
    transitionBuilder: (_, anim, _, child) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(
        scale: Tween(begin: 0.96, end: 1.0).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: child,
      ),
    ),
  );
}

class _ActionsOverlay extends StatelessWidget {
  const _ActionsOverlay({required this.message, required this.preview});
  final Message message;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final mine = message.fromMe;
    final canCopy = message.text.isNotEmpty && message.kind != MessageKind.document;
    void react(String? e) {
      s.setReaction(message, e);
      Navigator.pop(context);
    }

    return SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.pop(context),
        child: Center(
          child: SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  // reaction bar
                  GestureDetector(
                    onTap: () {}, // keep taps inside the bar from closing the menu
                    child: Material(
                      color: AppColors.surface,
                      elevation: 6,
                      shadowColor: Colors.black26,
                      borderRadius: BorderRadius.circular(32),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final e in quickReactions) _EmojiBtn(emoji: e, selected: message.myReaction == e, onTap: () => react(e)),
                            Semantics(
                              button: true,
                              label: tr('More reactions'),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () async {
                                  final e = await _pickMoreEmoji(context, message.myReaction);
                                  if (e != null) react(e);
                                },
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  margin: const EdgeInsetsDirectional.only(start: 2),
                                  decoration: BoxDecoration(color: AppColors.input, shape: BoxShape.circle),
                                  child: Icon(Icons.add_rounded, color: AppColors.ink2, size: 22),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.38),
                    child: SingleChildScrollView(
                      child: IgnorePointer(
                        child: Material(type: MaterialType.transparency, child: preview),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  // action list
                  Material(
                    color: AppColors.surface,
                    elevation: 6,
                    shadowColor: Colors.black26,
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: SizedBox(
                      width: 230,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (message.myReaction != null)
                            _ActionRow(icon: Icons.thumb_down_alt_outlined, label: tr('Remove reaction {0}', [message.myReaction]), onTap: () => react(null)),
                          _ActionRow(icon: Icons.reply_rounded, label: 'Reply', onTap: () => Navigator.pop(context, MessageAction.reply)),
                          if (canCopy) _ActionRow(icon: Icons.copy_rounded, label: 'Copy', onTap: () => Navigator.pop(context, MessageAction.copy)),
                          if (s.canTranslate(message))
                            _ActionRow(icon: Icons.translate_rounded, label: 'Translate', onTap: () => Navigator.pop(context, MessageAction.translate)),
                          _ActionRow(icon: Icons.shortcut_rounded, label: 'Forward', onTap: () => Navigator.pop(context, MessageAction.forward)),
                          _ActionRow(
                            icon: message.starred ? Icons.star_outline_rounded : Icons.star_rounded,
                            label: message.starred ? 'Unstar' : 'Star',
                            onTap: () => Navigator.pop(context, MessageAction.star),
                          ),
                          _ActionRow(
                            icon: Icons.delete_outline_rounded,
                            label: 'Delete',
                            color: AppColors.destructive,
                            last: true,
                            onTap: () => Navigator.pop(context, MessageAction.delete),
                          ),
                        ],
                      ),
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

class _EmojiBtn extends StatelessWidget {
  const _EmojiBtn({required this.emoji, required this.selected, required this.onTap});
  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: tr('React {0}', [emoji]),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: selected ? AccentScope.of(context).tint : Colors.transparent, shape: BoxShape.circle),
        child: Text(emoji, style: const TextStyle(fontSize: 24)),
      ),
    ),
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.label, required this.onTap, this.color, this.last = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AppColors.ink;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(tr(label), style: AppText.bodyMd.copyWith(color: color, fontSize: 15)),
            ),
            Icon(icon, size: 20, color: color),
          ],
        ),
      ),
    );
  }
}

Future<String?> _pickMoreEmoji(BuildContext context, String? current) {
  return showAppSheet<String>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Choose a reaction'), style: AppText.labelLg),
            const SizedBox(height: 12),
            GridView.extent(
              maxCrossAxisExtent: 64,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final e in moreReactions)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(ctx, e),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: e == current ? AccentScope.of(ctx).tint : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                      child: Text(e, style: const TextStyle(fontSize: 28)),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Wraps a bubble and shows its reactions as a small pill under it.
class Reactable extends StatelessWidget {
  const Reactable({super.key, required this.message, required this.child});
  final Message message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final emojis = [?message.customerReaction, ?message.myReaction];
    if (emojis.isEmpty) return child;
    final mine = message.fromMe;
    return Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        child,
        Transform.translate(
          offset: const Offset(0, -16),
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: mine ? 0 : 12, end: mine ? 12 : 0),
            child: GestureDetector(
              onTap: () => _showWhoReacted(context, message),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.bubbleBorder),
                  boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 1))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(emojis.toSet().join(), style: const TextStyle(fontSize: 15)),
                    if (emojis.length > 1) ...[
                      const SizedBox(width: 3),
                      Text('${emojis.length}', style: AppText.labelXs.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 0),
      ],
    );
  }
}

void _showWhoReacted(BuildContext context, Message m) {
  final s = context.read<AppState>();
  final customer = s.conversationById(m.conversationId)?.customer.name ?? 'Customer';
  showAppSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(tr('Reactions'), style: AppText.labelLg),
            ),
            const SizedBox(height: 6),
            if (m.myReaction != null)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AccentScope.of(ctx).tint,
                  child: Icon(Icons.storefront_rounded, color: AccentScope.of(ctx).primary),
                ),
                title: Text(tr('You')),
                subtitle: Text(tr('Tap to remove')),
                trailing: Text(m.myReaction!, style: const TextStyle(fontSize: 24)),
                onTap: () {
                  s.setReaction(m, null);
                  Navigator.pop(ctx);
                  showToast(context, 'Reaction removed', icon: Icons.thumb_down_alt_outlined);
                },
              ),
            if (m.customerReaction != null)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.input,
                  child: Icon(Icons.person_rounded, color: AppColors.ink2),
                ),
                title: Text(customer),
                trailing: Text(m.customerReaction!, style: const TextStyle(fontSize: 24)),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Quote block shown at the top of a reply bubble.
class ReplyQuote extends StatelessWidget {
  const ReplyQuote({super.key, required this.name, required this.text, required this.mine});
  final String name;
  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
    decoration: BoxDecoration(
      color: mine ? Colors.white.withValues(alpha: 0.16) : AppColors.input,
      borderRadius: BorderRadius.circular(10),
      border: BorderDirectional(start: BorderSide(color: mine ? Colors.white : AccentScope.of(context).primary, width: 3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: AppText.labelSm.copyWith(color: mine ? Colors.white : AccentScope.of(context).primary)),
        const SizedBox(height: 2),
        Text(
          text,
          textDirection: directionOf(text),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.bodyMd.copyWith(color: mine ? Colors.white70 : AppColors.ink2, fontSize: 13),
        ),
      ],
    ),
  );
}

/// "Replying to …" strip above the composer.
class ReplyBar extends StatelessWidget {
  const ReplyBar({super.key, required this.name, required this.text, required this.onClose});
  final String name;
  final String text;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.surface,
    padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 0),
    child: Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 4, 6),
      decoration: BoxDecoration(
        color: AppColors.input,
        borderRadius: BorderRadius.circular(12),
        border: BorderDirectional(start: BorderSide(color: AccentScope.of(context).primary, width: 3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Replying to {0}', [name]), style: AppText.labelSm.copyWith(color: AccentScope.of(context).primary)),
                const SizedBox(height: 2),
                Text(text, textDirection: directionOf(text), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.sub),
              ],
            ),
          ),
          IconButton(
            tooltip: tr('Cancel reply'),
            icon: Icon(Icons.close_rounded, size: 20, color: AppColors.ink3),
            onPressed: onClose,
          ),
        ],
      ),
    ),
  );
}

/// Pick a chat to forward to.
Future<String?> pickForwardTarget(BuildContext context, String fromConvId) {
  final s = context.read<AppState>();
  final chats = s.conversations.where((c) => c.id != fromConvId).toList();
  return showAppSheet<String>(
    context: context,
    scroll: false,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(tr('Forward to…'), style: AppText.labelLg),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final c in chats)
                    ListTile(
                      leading: c.isGroup
                          ? CircleAvatar(
                              backgroundColor: AccentScope.of(ctx).tint,
                              child: Icon(Icons.groups_rounded, color: AccentScope.of(ctx).primary),
                            )
                          : Avatar(initials: c.customer.initials, size: 40),
                      title: Text(c.customer.name),
                      subtitle: Text(c.isGroup ? tr('{0} members', [c.memberCount]) : leftToRight(c.customer.phone), style: AppText.sub),
                      trailing: Icon(Icons.send_rounded, color: AccentScope.of(ctx).primary, size: 20),
                      onTap: () => Navigator.pop(ctx, c.id),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
