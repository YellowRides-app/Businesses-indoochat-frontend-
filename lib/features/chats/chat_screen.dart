import 'dart:async';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/accent_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../data/translation_plan.dart';
import '../../state/app_state.dart';
import '../../state/appearance.dart';
import '../settings/chats_settings_screen.dart' show ChatWallpaper, ChatsSettingsScreen;
import '../calls/active_call_screen.dart';
import '../tools/catalog_screen.dart';
import '../tools/quick_replies_screen.dart';
import 'translation_sheets.dart';
import 'chat_media.dart';
import 'message_actions.dart';
import '../../core/media/media.dart';

/// A chat. When it has its own theme collection, its buttons, links and sheets use that accent.
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.conversationId});
  final String conversationId;

  @override
  Widget build(BuildContext context) {
    return AccentScope.themed(
      colors: context.watch<Appearance>().accentFor(conversationId),
      child: _ChatView(conversationId: conversationId),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({required this.conversationId});
  final String conversationId;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final Set<String> _showOriginal = {};
  late bool _loading;
  // Customer typing indicator: driven by the backend's typing events (Redis typing:{conv}) once connected.
  final bool _typing = false;
  int _lastCount = 0;
  Message? _replyTo;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    // Opened before: show its messages at once and refresh them behind.
    _loading = !s.hasMessages(widget.conversationId);
    s.openConversation(widget.conversationId).then((_) {
      if (mounted && _loading) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The list is built from the newest message up, so 0 is the bottom.
      if (_scroll.hasClients && _scroll.offset != 0) {
        _scroll.animateTo(0, duration: const Duration(milliseconds: 240), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    final s = context.read<AppState>();
    final f = s.sendText(widget.conversationId, text, replyTo: _replyTo);
    if (_replyTo != null) setState(() => _replyTo = null);
    _toBottom();
    await f;
  }

  /// Hold a message → reactions + Reply / Copy / Forward / Star / Delete.
  Future<void> _openActions(Message m) async {
    if (m.deleted) return;
    HapticFeedback.mediumImpact();
    final s = context.read<AppState>();
    final action = await showMessageActions(context, message: m, preview: _bubble(m, preview: true));
    if (!mounted || action == null) return;
    switch (action) {
      case MessageAction.reply:
        setState(() => _replyTo = m);
      case MessageAction.copy:
        await Clipboard.setData(ClipboardData(text: _shownText(s, m)));
        if (mounted) showToast(context, 'Message copied', icon: Icons.copy_rounded);
      case MessageAction.forward:
        final to = await pickForwardTarget(context, widget.conversationId);
        if (to == null || !mounted) return;
        await s.forwardMessage(m, to);
        if (mounted) showToast(context, tr('Forwarded to {0}', [s.conversationById(to)?.customer.name ?? tr('chat')]), icon: Icons.shortcut_rounded);
      case MessageAction.translate:
        await showTranslationSheet(context, m);
      case MessageAction.star:
        s.toggleStar(m);
        showToast(context, m.starred ? 'Message starred ⭐' : 'Removed from starred', icon: m.starred ? Icons.star_rounded : Icons.star_outline_rounded);
      case MessageAction.delete:
        final forEveryone = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text(tr('Delete message?')),
            actionsOverflowDirection: VerticalDirection.down,
            actionsOverflowButtonSpacing: 4,
            actions: [
              if (m.fromMe)
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(tr('Delete for everyone'), style: TextStyle(color: AppColors.destructive)),
                ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(tr('Delete for me'), style: TextStyle(color: AppColors.destructive)),
              ),
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Cancel'))),
            ],
          ),
        );
        if (forEveryone == null || !mounted) return;
        s.deleteMessage(m, forEveryone: forEveryone);
        showToast(context, 'Message deleted', icon: Icons.delete_outline_rounded);
    }
  }

  /// What the bubble says: the translation when there is one, unless the original was asked for.
  String _shownText(AppState s, Message m) => _showOriginal.contains(m.id) ? m.text : s.translationOf(m)?.text ?? m.text;

  Widget _bubble(Message m, {bool preview = false}) {
    final s = context.read<AppState>();
    final c = s.conversationById(widget.conversationId)!;
    return switch (m.kind) {
      MessageKind.product => _ProductBubble(message: m, conversationId: c.id),
      MessageKind.system => _SystemBubble(text: m.text),
      MessageKind.image || MessageKind.video || MessageKind.voice || MessageKind.document => MediaBubble(
        message: m,
        ticks: _Ticks(status: m.status, light: true),
      ),
      MessageKind.text => _TextBubble(
        message: m,
        text: _shownText(s, m),
        translation: s.translationOf(m),
        status: s.translationStatusOf(m),
        canTranslate: s.canTranslate(m),
        showOriginal: _showOriginal.contains(m.id),
        onToggleOriginal: () => setState(() {
          _showOriginal.contains(m.id) ? _showOriginal.remove(m.id) : _showOriginal.add(m.id);
        }),
        onTranslate: preview ? () {} : () => showTranslationSheet(context, m),
        onActions: preview ? () {} : () => _openActions(m),
      ),
    };
  }

  void _insertQuickReply(QuickReply r) {
    final s = context.read<AppState>();
    final name = s.conversationById(widget.conversationId)?.customer.name.split(' ').first ?? '';
    final text = r.text.replaceAll('{{customer_name}}', name);
    s.useQuickReply(r);
    _input.text = text;
    _input.selection = TextSelection.collapsed(offset: text.length);
  }

  void _pickProduct() {
    final s = context.read<AppState>();
    showAppSheet<void>(
      context: context,
      scroll: false,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, sc) => Column(
          children: [
            Text(tr('Share Catalog Product'), style: AppText.titleLg),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                controller: sc,
                children: [
                  for (final p in s.products.where((p) => p.visible))
                    ListTile(
                      leading: PhotoOrIcon(path: p.imagePath, icon: p.icon, bg: p.tint, size: 46, radius: 12),
                      title: Text(p.name, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                      subtitle: Text('${formatInr(p.price)} · ${p.availability}', style: AppText.labelXs),
                      trailing: Icon(Icons.send_rounded, color: AccentScope.of(ctx).primary),
                      onTap: () {
                        Navigator.pop(ctx);
                        s.sendProduct(widget.conversationId, p);
                        _toBottom();
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _attachSheet() {
    final options = <_AttachOption>[
      _AttachOption(icon: Icons.description_rounded, label: 'Document', color: AppColors.vivid(const Color(0xFF5E35B1)), onTap: () => _then(_pickDocument)),
      _AttachOption(icon: Icons.storefront_rounded, label: 'Catalog', color: AccentScope.of(context).primary, onTap: () => _then(_pickProduct)),
      _AttachOption(icon: Icons.bolt_rounded, label: 'Quick Replies', color: AppColors.vivid(const Color(0xFFEF6C00)), onTap: () => _then(_pickQuickReply)),
      _AttachOption(icon: Icons.location_on_rounded, label: 'Location', color: AppColors.vivid(const Color(0xFF2E7D32)), onTap: () => _then(_shareLocation)),
      _AttachOption(icon: Icons.person_rounded, label: 'Contact', color: AppColors.vivid(const Color(0xFF0277BD)), onTap: () => _then(_shareContact)),
      _AttachOption(icon: Icons.poll_rounded, label: 'Poll', color: AppColors.vivid(const Color(0xFF00897B)), onTap: () => _then(_createPoll)),
      _AttachOption(icon: Icons.event_rounded, label: 'Event', color: AppColors.vivid(const Color(0xFFD81B60)), onTap: () => _then(_pickEvent)),
    ];
    showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: LayoutBuilder(
            builder: (_, box) => Wrap(
              runSpacing: 6,
              children: [for (final o in options) SizedBox(width: box.maxWidth / 4, child: o)],
            ),
          ),
        ),
      ),
    );
  }

  /// Close the attach sheet, then open the chosen action.
  void _then(VoidCallback action) {
    Navigator.pop(context);
    action();
  }

  void _sendAndScroll(String text) {
    context.read<AppState>().sendText(widget.conversationId, text);
    _toBottom();
  }

  Future<T?> _listSheet<T>(String title, List<Widget> Function(BuildContext ctx) items) {
    return showAppSheet<T>(
      context: context,
      scroll: false,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(tr(title), style: AppText.titleLg),
              ),
              Flexible(child: ListView(shrinkWrap: true, children: items(ctx))),
            ],
          ),
        ),
      ),
    );
  }

  void _pickDocument() {
    _listSheet<void>(
      'Share Document',
      (ctx) => [
        ListTile(
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AccentScope.of(ctx).tint, borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.folder_open_rounded, color: AccentScope.of(ctx).primary),
          ),
          title: Text(
            tr('Browse files on this phone'),
            style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600, color: AccentScope.of(ctx).primary),
          ),
          subtitle: Text(tr('PDF, Word, Excel, images…'), style: AppText.labelXs),
          onTap: () async {
            Navigator.pop(ctx);
            final f = await FilePicker.pickFile();
            if (f == null || f.path == null || !mounted) return;
            final kb = ((await f.length()) ?? 0) / 1024;
            if (!mounted) return;
            final size = kb > 1024 ? '${(kb / 1024).toStringAsFixed(1)} MB' : '${kb.round()} KB';
            context.read<AppState>().sendMedia(
              widget.conversationId,
              MessageKind.document,
              f.path!,
              caption: '${f.name}\n$size · ${(f.extension ?? 'file').toUpperCase()}',
            );
            _toBottom();
          },
        ),
      ],
    );
  }

  void _pickQuickReply() {
    final s = context.read<AppState>();
    _listSheet<void>(
      'Quick Replies',
      (ctx) => [
        for (final r in s.quickReplies)
          ListTile(
            leading: Icon(Icons.bolt_rounded, color: AppColors.vivid(const Color(0xFFEF6C00))),
            title: Text('/${r.shortcut}', style: AppText.mono.copyWith(color: AccentScope.of(ctx).primary)),
            subtitle: Text(r.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.labelXs),
            onTap: () {
              Navigator.pop(ctx);
              _insertQuickReply(r);
            },
          ),
        ListTile(
          leading: Icon(Icons.settings_rounded, color: AppColors.ink3),
          title: Text(tr('Manage quick replies'), style: AppText.labelMd.copyWith(color: AccentScope.of(ctx).primary)),
          onTap: () {
            Navigator.pop(ctx);
            openPage(context, const QuickRepliesScreen());
          },
        ),
      ],
    );
  }

  void _shareLocation() {
    final p = context.read<AppState>().profile;
    _sendAndScroll('📍 Store location: ${p?.name ?? 'Our store'}\n${p?.address ?? ''}');
    showToast(context, 'Store location shared', icon: Icons.location_on_rounded);
  }

  void _shareContact() {
    final p = context.read<AppState>().profile;
    _sendAndScroll('👤 Contact card: ${p?.name ?? 'Business'}\n📞 ${p?.phone ?? ''}');
    showToast(context, 'Business contact shared', icon: Icons.person_rounded);
  }

  Future<void> _createPoll() async {
    final q = TextEditingController();
    final opts = [TextEditingController(), TextEditingController()];
    final ok = await showAppSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Create Poll'), style: AppText.titleLg),
                const SizedBox(height: 12),
                const FieldLabel('Question'),
                ScrollSafeField(
                  child: TextField(
                    controller: q,
                    decoration: InputDecoration(hintText: tr('Ask your customers something')),
                  ),
                ),
                const SizedBox(height: 12),
                const FieldLabel('Options'),
                for (var i = 0; i < opts.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ScrollSafeField(
                      child: TextField(
                        controller: opts[i],
                        decoration: InputDecoration(hintText: tr('Option {0}', [i + 1])),
                      ),
                    ),
                  ),
                if (opts.length < 5)
                  TextButton.icon(
                    onPressed: () => setSheet(() => opts.add(TextEditingController())),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(tr('Add option')),
                  ),
                const SizedBox(height: 8),
                PrimaryButton(label: 'Send Poll', icon: Icons.send_rounded, onPressed: () => Navigator.pop(ctx, true)),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final choices = opts.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
    if (q.text.trim().isEmpty || choices.length < 2) {
      showToast(context, 'A poll needs a question and 2 options');
      return;
    }
    _sendAndScroll('📊 Poll: ${q.text.trim()}\n${choices.map((c) => '○ $c').join('\n')}');
  }

  void _pickEvent() {
    final s = context.read<AppState>();
    _listSheet<void>(
      'Share Event',
      (ctx) => [
        if (s.upcomingEvents.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(tr('No events yet'), style: AppText.sub),
          ),
        for (final e in s.upcomingEvents)
          ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: AppColors.soft(const Color(0xFFFCE4EC)), borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.event_rounded, color: AppColors.vivid(const Color(0xFFD81B60))),
            ),
            title: Text(e.title, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
            subtitle: Text([e.when, if (e.place != null) e.place!].join(' · '), style: AppText.labelXs),
            trailing: Icon(Icons.send_rounded, color: AccentScope.of(ctx).primary),
            onTap: () {
              Navigator.pop(ctx);
              _sendAndScroll(s.eventInviteText(e));
            },
          ),
      ],
    );
  }

  void _moreMenu(Conversation c) {
    showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(tr('View Catalog')),
              onTap: () {
                Navigator.pop(ctx);
                openPage(context, CatalogScreen(sendToConversationId: c.id));
              },
            ),
            ListTile(
              leading: const Icon(Icons.translate_rounded),
              title: Text(tr('Chat Translation Language')),
              onTap: () {
                Navigator.pop(ctx);
                showTargetLanguagePicker(context, c.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.bolt_rounded),
              title: Text(tr('Manage Quick Replies')),
              onTap: () {
                Navigator.pop(ctx);
                openPage(context, const QuickRepliesScreen());
              },
            ),
            ListTile(
              leading: Icon(c.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined),
              title: Text(c.pinned ? tr('Unpin Chat') : tr('Pin Chat')),
              onTap: () {
                Navigator.pop(ctx);
                context.read<AppState>().toggle(() => c.pinned = !c.pinned);
              },
            ),
            ListTile(
              leading: const Icon(Icons.wallpaper_rounded),
              title: Text(tr('Chat theme')),
              subtitle: Text(tr('Theme, wallpaper, bubble style'), style: AppText.labelXs),
              onTap: () {
                Navigator.pop(ctx);
                openPage(context, ChatsSettingsScreen(conversationId: c.id, chatName: c.customer.name));
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = s.conversationById(widget.conversationId);
    if (c == null) return Scaffold(body: Center(child: Text(tr('Chat not found'))));
    final msgs = s.messages[c.id] ?? const <Message>[];
    if (msgs.length != _lastCount) {
      _lastCount = msgs.length;
      _toBottom();
    }
    final target = s.targetLanguageFor(c.id);
    final isTranslated = c.customer.language != target;
    final tight = context.keyboardFillsWindow;
    // Only this and the input follow the typing; the messages stay as they are.
    final quickReplies = ValueListenableBuilder(
      valueListenable: _input,
      builder: (_, v, _) => v.text.startsWith('/')
          ? _QuickReplyPanel(query: v.text, matches: s.matchingQuickReplies(v.text), onPick: _insertQuickReply, tight: tight)
          : const SizedBox.shrink(),
    );
    final replyBar = _replyTo == null
        ? null
        : ReplyBar(name: _replyTo!.fromMe ? 'yourself' : c.customer.name, text: s.messageSummary(_replyTo!), onClose: () => setState(() => _replyTo = null));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: _ChatAppBar(
        conversation: c,
        subtitle: c.isGroup
            ? tr('{0} members', [c.memberCount])
            : _typing
            ? 'typing…'
            : isTranslated
            ? tr('online · {0} ↔ {1}', [c.customer.language, target])
            : 'online',
        onCall: () => openFullScreen(context, ActiveCallScreen(conversationId: c.id)),
        onMore: () => _moreMenu(c),
      ),
      body: Column(
        children: [
          const Divider(),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ChatWallpaper(
                    conversationId: c.id,
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        // From the newest message up: a long chat opens at the bottom without building the rest.
                        // shrinkWrap keeps a short chat at the top.
                        : Align(
                            alignment: Alignment.topCenter,
                            child: ListView.builder(
                              reverse: true,
                              shrinkWrap: true,
                              controller: _scroll,
                              padding: EdgeInsetsDirectional.fromSTEB(
                                12 + MediaQuery.paddingOf(context).left,
                                14,
                                12 + MediaQuery.paddingOf(context).right,
                                14,
                              ),
                              itemCount: msgs.length + (_typing ? 1 : 0),
                              // A new message moves every other one down a place: keep each row with its own message.
                              findChildIndexCallback: (key) {
                                final at = msgs.indexWhere((m) => m.id == (key as ValueKey<String>).value);
                                return at < 0 ? null : msgs.length - 1 - at + (_typing ? 1 : 0);
                              },
                              itemBuilder: (_, i) {
                                if (_typing && i == 0) return const _TypingBubble(key: ValueKey('typing'));
                                final m = msgs[msgs.length - 1 - i + (_typing ? 1 : 0)];
                                final key = ValueKey(m.id);
                                if (m.kind == MessageKind.system) return KeyedSubtree(key: key, child: _bubble(m));
                                // text bubbles handle their own long-press (translation pill keeps its own)
                                final bubble = m.kind == MessageKind.text ? _bubble(m) : GestureDetector(onLongPress: () => _openActions(m), child: _bubble(m));
                                return Reactable(key: key, message: m, child: bubble);
                              },
                            ),
                          ),
                  ),
                ),
                // No room above the input: these lie over the messages.
                if (tight && replyBar != null)
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: SingleChildScrollView(child: replyBar),
                    ),
                  ),
                if (tight)
                  Positioned.fill(
                    child: Align(alignment: Alignment.bottomCenter, child: quickReplies),
                  ),
              ],
            ),
          ),
          if (!tight) ...[quickReplies, ?replyBar],
          ValueListenableBuilder(
            key: const ValueKey('composer'), // keeps the cursor when the rows above it change
            valueListenable: _input,
            builder: (_, _, _) => _Composer(
              controller: _input,
              tight: tight,
              onAttach: _attachSheet,
              onCatalog: _pickProduct,
              onSend: _send,
              onVoice: (path, secs) {
                s.sendMedia(c.id, MessageKind.voice, path, durationSec: secs);
                _toBottom();
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── pieces ─────────────────────────────

class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ChatAppBar({required this.conversation, required this.subtitle, required this.onCall, required this.onMore});
  final Conversation conversation;
  final String subtitle;
  final VoidCallback onCall;
  final VoidCallback onMore;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: context.keyboardFillsWindow
            ? const SizedBox(width: double.infinity)
            : SizedBox(
                height: context.short ? 52 : 64,
                child: Row(
                  children: [
                    const SizedBox(width: 10),
                    const BackBtn(),
                    const SizedBox(width: 10),
                    conversation.isGroup
                        ? PhotoOrIcon(path: conversation.photoPath, icon: Icons.groups_rounded, size: 42)
                        : Avatar(initials: conversation.customer.initials, size: 42, online: true, highlighted: true),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            conversation.customer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            tr(subtitle),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.labelXs.copyWith(color: AppColors.onlineText, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    CircleIconBtn(icon: Icons.call_outlined, onTap: onCall, tooltip: 'Voice call'),
                    const SizedBox(width: 8),
                    CircleIconBtn(icon: Icons.more_horiz_rounded, onTap: onMore, tooltip: 'More options'),
                    const SizedBox(width: 12),
                  ],
                ),
              ),
      ),
    );
  }
}

class _TextBubble extends StatelessWidget {
  const _TextBubble({
    required this.message,
    required this.text,
    required this.translation,
    required this.status,
    required this.canTranslate,
    required this.showOriginal,
    required this.onToggleOriginal,
    required this.onTranslate,
    required this.onActions,
  });
  final Message message;
  final String text;
  final Translation? translation;
  final TranslationStatus? status;
  final bool canTranslate;
  final bool showOriginal;
  final VoidCallback onToggleOriginal;
  final VoidCallback onTranslate;
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final mine = message.fromMe;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onLongPress: onActions,
            onTap: canTranslate && translation == null ? onTranslate : null,
            child: Container(
              constraints: BoxConstraints(maxWidth: math.min((MediaQuery.sizeOf(context).width - MediaQuery.paddingOf(context).horizontal) * 0.78, 520)),
              padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 12, 8),
              decoration: BoxDecoration(
                color: mine ? Appearance.instance.bubbleFor(message.conversationId) : AppColors.bubbleIn,
                borderRadius: BorderRadiusDirectional.only(
                  topStart: const Radius.circular(18),
                  topEnd: const Radius.circular(18),
                  bottomStart: Radius.circular(mine ? 18 : 6),
                  bottomEnd: Radius.circular(mine ? 6 : 18),
                ),
                border: mine ? null : Border.all(color: AppColors.bubbleBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (message.forwarded)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shortcut_rounded, size: 14, color: mine ? Colors.white70 : AppColors.ink3),
                            const SizedBox(width: 4),
                            Text(
                              tr('Forwarded'),
                              style: AppText.labelXs.copyWith(color: mine ? Colors.white70 : AppColors.ink3, fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (message.replyToText != null) ReplyQuote(name: message.replyToName ?? '', text: message.replyToText!, mine: mine),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: message.deleted
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.block_rounded, size: 16, color: mine ? Colors.white70 : AppColors.ink3),
                              const SizedBox(width: 6),
                              Text(
                                text,
                                style: AppText.bodyMd.copyWith(color: mine ? Colors.white70 : AppColors.ink3, fontStyle: FontStyle.italic),
                              ),
                            ],
                          )
                        : Text(
                            text,
                            textDirection: directionOf(text),
                            style: AppText.bodyLg.copyWith(color: mine ? Colors.white : AppColors.ink, fontSize: 15.5, height: 1.35),
                          ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (message.starred) ...[Icon(Icons.star_rounded, size: 13, color: mine ? Colors.white70 : AppColors.ink3), const SizedBox(width: 4)],
                      Text(tr(message.time), style: AppText.labelXs.copyWith(color: mine ? Colors.white70 : AppColors.ink3)),
                      if (mine) ...[const SizedBox(width: 4), _Ticks(status: message.status, light: true)],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (canTranslate) ...[
            const SizedBox(height: 6),
            _TranslationPill(
              translation: translation,
              status: status,
              showOriginal: showOriginal,
              onToggleOriginal: onToggleOriginal,
              onTranslate: onTranslate,
            ),
          ],
        ],
      ),
    );
  }
}

/// Under a message in another language: "Translate", then "Translated from Urdu · Show original".
class _TranslationPill extends StatelessWidget {
  const _TranslationPill({
    required this.translation,
    required this.status,
    required this.showOriginal,
    required this.onToggleOriginal,
    required this.onTranslate,
  });
  final Translation? translation;
  final TranslationStatus? status;
  final bool showOriginal;
  final VoidCallback onToggleOriginal;
  final VoidCallback onTranslate;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.translationText;
    final (icon, text, action) = switch (status) {
      _ when translation != null => (
        Icons.g_translate_rounded,
        tr('Translated from {0}', [tr(translation!.from)]),
        showOriginal ? 'Show translation' : 'Show original',
      ),
      TranslationStatus.working => (Icons.g_translate_rounded, 'Translating…', null),
      TranslationStatus.failed => (Icons.error_outline_rounded, "Couldn't translate this message", 'Try again'),
      TranslationStatus.unsupported => (Icons.g_translate_rounded, "This language can't be translated yet", null),
      null => (Icons.g_translate_rounded, 'Translate', null),
    };
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: translation != null ? onToggleOriginal : onTranslate,
        onLongPress: onTranslate,
        child: Container(
          constraints: BoxConstraints(maxWidth: math.min((MediaQuery.sizeOf(context).width - MediaQuery.paddingOf(context).horizontal) * 0.84, 520)),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.translationBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.translationBorder),
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 2,
            children: [
              Icon(icon, size: 14, color: color),
              Text(
                tr(text),
                style: AppText.labelMd.copyWith(color: color, fontWeight: FontWeight.w500, fontSize: 12.5),
              ),
              if (action != null)
                Text(
                  '· ${tr(action)}',
                  style: AppText.labelMd.copyWith(color: color, fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ticks extends StatelessWidget {
  const _Ticks({required this.status, this.light = false});
  final MessageStatus status;
  final bool light;
  @override
  Widget build(BuildContext context) {
    final color = light ? Colors.white70 : AccentScope.of(context).primary;
    return switch (status) {
      MessageStatus.sending => Icon(Icons.schedule_rounded, size: 14, color: color),
      MessageStatus.sent => Icon(Icons.done_rounded, size: 15, color: color),
      MessageStatus.delivered => Icon(Icons.done_all_rounded, size: 15, color: color),
      MessageStatus.read => Icon(Icons.done_all_rounded, size: 15, color: light ? const Color(0xFFFFD48A) : AccentScope.of(context).primary),
    };
  }
}

class _ProductBubble extends StatelessWidget {
  const _ProductBubble({required this.message, required this.conversationId});
  final Message message;
  final String conversationId;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final p = s.productById(message.productId);
    if (p == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 260,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.bubbleBorder),
              boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 3))],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 108,
                  color: AppColors.soft(p.tint).withValues(alpha: 0.7),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: PhotoOrIcon(path: p.imagePath, icon: p.icon, bg: Colors.transparent, size: 260, radius: 0, iconSize: 64),
                      ),
                      PositionedDirectional(
                        start: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: const Color(0xD90E161A), borderRadius: BorderRadius.circular(8)),
                          child: Text(
                            p.inStock && !p.isService ? tr('In Stock · {0} left', [p.stock]) : p.availability,
                            style: AppText.labelSm.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: AppText.labelLg.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            formatInr(p.price),
                            style: AppText.titleLg.copyWith(color: AccentScope.of(context).primary, fontWeight: FontWeight.w800),
                          ),
                          if (p.mrp != null) ...[
                            const SizedBox(width: 6),
                            Text(
                              formatInr(p.mrp!),
                              style: AppText.labelMd.copyWith(color: AppColors.ink3, decoration: TextDecoration.lineThrough),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      if (!p.isService)
                        Text(tr('SKU: {0}{1}', [p.sku, p.sizes.isNotEmpty ? ' · ${p.sizes.join(', ')}' : '']), style: AppText.labelXs.copyWith(fontSize: 12)),
                    ],
                  ),
                ),
                const Divider(),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => openPage(context, CatalogScreen(sendToConversationId: conversationId)),
                          child: Text(
                            tr('View Catalog'),
                            style: AppText.labelMd.copyWith(color: AccentScope.of(context).primary, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      VerticalDivider(width: 1, color: AppColors.border),
                      Expanded(
                        child: TextButton(
                          onPressed: () => _createOrder(context, p),
                          child: Text(
                            tr('Create Order'),
                            style: AppText.labelMd.copyWith(color: AccentScope.of(context).primary, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr(message.time), style: AppText.labelXs),
              const SizedBox(width: 4),
              _Ticks(status: message.status),
            ],
          ),
        ],
      ),
    );
  }

  void _createOrder(BuildContext context, Product p) {
    final s = context.read<AppState>();
    final c = s.conversationById(conversationId);
    final order = '#ORD-${883 + s.conversations.indexOf(c!)}';
    s.sendText(conversationId, 'Order $order noted: ${p.name} · ${formatInr(p.price)}. We will confirm delivery details shortly.');
    c.orderRef = order;
    c.orderProductId = p.id;
    showToast(context, tr('Order {0} created & sent', [order]));
  }
}

class _SystemBubble extends StatelessWidget {
  const _SystemBubble({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
    child: Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: AppColors.soft(const Color(0xFFFFF8D6)), borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bedtime_outlined, size: 15, color: AppColors.vivid(const Color(0xFF8A6D00))),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                tr(text),
                textAlign: TextAlign.center,
                style: AppText.labelXs.copyWith(color: AppColors.vivid(const Color(0xFF6B5500)), fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble({super.key});
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.bubbleBorder),
      ),
      child: Text(tr('typing…'), style: AppText.labelMd.copyWith(color: AppColors.ink3)),
    ),
  );
}

class _QuickReplyPanel extends StatelessWidget {
  const _QuickReplyPanel({required this.query, required this.matches, required this.onPick, required this.tight});
  final String query;
  final List<QuickReply> matches;
  final ValueChanged<QuickReply> onPick;

  /// Hardly any room: only the replies, without the title.
  final bool tight;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.fromLTRB(12, 0, 12, tight ? 0 : 8),
      constraints: const BoxConstraints(maxHeight: 230),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!tight) ...[
            Container(
              color: AppColors.soft(const Color(0xFFF3F6F7)),
              padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 4, 6),
              child: Row(
                children: [
                  Icon(Icons.bolt_rounded, size: 17, color: AccentScope.of(context).primary),
                  const SizedBox(width: 6),
                  Expanded(child: SmallCaps(tr('Quick replies matching {0}', [query.toUpperCase()]), color: AppColors.ink2)),
                  TextButton(
                    onPressed: () => openPage(context, const QuickRepliesScreen()),
                    child: Text(
                      tr('Manage'),
                      style: AppText.labelMd.copyWith(color: AccentScope.of(context).primary, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
          ],
          if (matches.isEmpty)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(tr('No shortcut matches'), style: AppText.sub),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: matches.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final r = matches[i];
                  return InkWell(
                    onTap: () => onPick(r),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('/${r.shortcut}', style: AppText.mono.copyWith(color: AccentScope.of(context).primary)),
                          const SizedBox(height: 2),
                          Text(
                            r.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.labelXs.copyWith(color: AppColors.ink2, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer({
    required this.controller,
    required this.tight,
    required this.onAttach,
    required this.onCatalog,
    required this.onSend,
    required this.onVoice,
  });
  final TextEditingController controller;

  /// Hardly any room above the keyboard: a long message scrolls inside a lower box.
  final bool tight;
  final VoidCallback onAttach;
  final VoidCallback onCatalog;
  final VoidCallback onSend;
  final void Function(String path, int seconds) onVoice;

  @override
  State<_Composer> createState() => _ComposerState();
}

/// Text input + hold-the-mic voice notes (real microphone recording).
class _ComposerState extends State<_Composer> {
  final _recorder = VoiceRecorder();
  bool _recording = false;
  int _secs = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    final ok = await _recorder.start();
    if (!mounted) return;
    if (!ok) {
      showToast(context, 'Allow microphone access to record voice notes', icon: Icons.mic_off_rounded);
      return;
    }
    setState(() {
      _recording = true;
      _secs = 0;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => setState(() => _secs = _recorder.elapsedSec));
  }

  Future<void> _stopRecording({bool send = true}) async {
    _timer?.cancel();
    if (!_recording) return;
    setState(() => _recording = false);
    if (!send) {
      await _recorder.cancel();
      if (mounted) showToast(context, 'Voice note cancelled', icon: Icons.delete_outline_rounded);
      return;
    }
    final res = await _recorder.stop();
    if (!mounted) return;
    if (res == null) {
      showToast(context, 'Hold the mic to record a voice note', icon: Icons.mic_rounded);
    } else {
      widget.onVoice(res.$1, res.$2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final onAttach = widget.onAttach;
    final onCatalog = widget.onCatalog;
    final onSend = widget.onSend;
    final hasText = controller.text.trim().isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(10, widget.tight ? 4 : 8, 10, widget.tight ? 4 : 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            CircleIconBtn(icon: Icons.add_rounded, onTap: onAttach, tooltip: 'Attach file'),
            const SizedBox(width: 8),
            CircleIconBtn(icon: Icons.storefront_outlined, onTap: onCatalog, tooltip: 'Share catalog product'),
            const SizedBox(width: 8),
            if (_recording)
              Expanded(
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(color: AppColors.oosBg, borderRadius: BorderRadius.circular(26)),
                  child: Row(
                    children: [
                      Icon(Icons.fiber_manual_record_rounded, color: AppColors.destructive, size: 16),
                      const SizedBox(width: 8),
                      Text(formatDuration(_secs), style: AppText.labelLg.copyWith(color: AppColors.destructive)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(tr('Release to send'), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: AppText.labelXs),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: widget.tight ? 2 : 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  style: AppText.bodyMd.copyWith(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: tr('Message or type / ...'),
                    hintMaxLines: 1,
                    prefixIcon: controller.text.isEmpty
                        ? Padding(
                            padding: const EdgeInsetsDirectional.only(start: 14, end: 6),
                            child: Text(
                              '/',
                              style: AppText.titleLg.copyWith(color: AccentScope.of(context).primary, fontStyle: FontStyle.italic),
                            ),
                          )
                        : null,
                    prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: BorderSide(color: AccentScope.of(context).primary, width: 1.4),
                    ),
                  ),
                ),
              ),
            const SizedBox(width: 8),
            if (hasText)
              CircleIconBtn(icon: Icons.send_rounded, bg: AccentScope.of(context).primary, fg: Colors.white, size: 46, tooltip: 'Send', onTap: onSend)
            else
              // No tooltip here: a Tooltip would swallow the long-press.
              Semantics(
                button: true,
                label: tr('Hold to record voice note'),
                child: GestureDetector(
                  onLongPressStart: (_) => _startRecording(),
                  onLongPressEnd: (_) => _stopRecording(),
                  child: CircleIconBtn(
                    icon: Icons.mic_rounded,
                    bg: _recording ? AppColors.destructive : AccentScope.of(context).primary,
                    fg: Colors.white,
                    size: 46,
                    onTap: () => showToast(context, 'Hold the mic to record a voice note', icon: Icons.mic_rounded),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AttachOption extends StatelessWidget {
  const _AttachOption({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 6),
          Text(tr(label), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.labelMd.copyWith(fontSize: 12.5)),
        ],
      ),
    ),
  );
}
