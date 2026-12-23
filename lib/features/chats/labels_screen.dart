import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import 'chat_screen.dart';
import '../../core/media/media.dart';

/// Inbox "+" → Labels. Create labels, see how many chats each holds, and
/// open one to add or remove chats. Labels live only here (not on chat rows).
class LabelsScreen extends StatelessWidget {
  const LabelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final labels = s.labels;
    return Scaffold(
      appBar: TopBar(
        title: 'Labels',
        actions: [
          CircleIconBtn(icon: Icons.add_rounded, tooltip: 'Create label', bg: AppColors.primary, fg: Colors.white, onTap: () => showLabelEditor(context)),
        ],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _HowLabelsWork(),
            const SizedBox(height: 18),
            SmallCaps('Your labels (${labels.length})'),
            const SizedBox(height: 8),
            if (labels.isEmpty)
              SectionCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Icon(Icons.label_outline_rounded, color: AppColors.ink3, size: 32),
                    const SizedBox(height: 8),
                    Text('No labels yet', style: AppText.labelLg.copyWith(fontSize: 15)),
                    const SizedBox(height: 12),
                    OutlineBtn(label: 'Create your first label', icon: Icons.add_rounded, onTap: () => showLabelEditor(context)),
                  ],
                ),
              )
            else
              SectionCard(
                child: Column(
                  children: [for (var i = 0; i < labels.length; i++) _LabelRow(label: labels[i], last: i == labels.length - 1)],
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(label: 'Create Label', icon: Icons.add_rounded, onPressed: () => showLabelEditor(context)),
      ),
    );
  }
}

class _LabelRow extends StatelessWidget {
  const _LabelRow({required this.label, required this.last});
  final ChatLabel label;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final n = label.conversationIds.length;
    return InkWell(
      onTap: () => openPage(context, LabelDetailScreen(labelId: label.id)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: label.color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(Icons.label_rounded, color: label.color, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label.name, style: AppText.labelLg.copyWith(fontSize: 15)),
                  Text(n == 0 ? 'No chats yet' : '$n chat${n == 1 ? '' : 's'}', style: AppText.sub),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Label options',
              icon: Icon(Icons.more_vert_rounded, color: AppColors.ink3),
              onSelected: (v) => switch (v) {
                'edit' => showLabelEditor(context, existing: label),
                'delete' => confirmDeleteLabel(context, label),
                _ => null,
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit name & colour')),
                PopupMenuItem(value: 'delete', child: Text('Delete label')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Short guide shown at the top of the Labels screen.
class _HowLabelsWork extends StatelessWidget {
  const _HowLabelsWork();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (Icons.add_circle_outline_rounded, 'Create a label', 'Give it a name like "Follow Up" and pick a colour.'),
      (Icons.playlist_add_rounded, 'Add chats to it', 'Open the label and tap "Add chats" to choose customers or groups.'),
      (Icons.filter_list_rounded, 'Find chats fast', 'Open a label any time to see only the chats in it.'),
    ];
    return SectionCard(
      color: AppColors.primaryWash,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text('How labels work', style: AppText.labelLg.copyWith(fontSize: 15)),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(steps[i].$1, color: AppColors.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[i].$2,
                          style: AppText.labelMd.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(steps[i].$3, style: AppText.labelXs.copyWith(fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One label: its chats, with Add chats / remove / edit / delete.
class LabelDetailScreen extends StatelessWidget {
  const LabelDetailScreen({super.key, required this.labelId});
  final String labelId;

  Future<void> _addChats(BuildContext context, ChatLabel label) async {
    final s = context.read<AppState>();
    final picked = Set<String>.of(label.conversationIds);
    final ok = await showAppSheet<bool>(
      context: context,
      scroll: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  child: Text('Choose chats for "${label.name}"', style: AppText.titleLg),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text('${picked.length} selected', style: AppText.sub),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final c in s.conversations)
                        CheckboxListTile(
                          value: picked.contains(c.id),
                          activeColor: label.color,
                          controlAffinity: ListTileControlAffinity.trailing,
                          onChanged: (_) => setSheet(() => picked.contains(c.id) ? picked.remove(c.id) : picked.add(c.id)),
                          secondary: _ChatAvatar(c: c),
                          title: Text(c.customer.name, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                          subtitle: Text(c.isGroup ? 'Group · ${c.memberCount} members' : c.customer.phone, style: AppText.labelXs),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: PrimaryButton(label: 'Save', onPressed: () => Navigator.pop(ctx, true)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) {
      await s.setLabelChats(label.id, picked.toList());
      if (context.mounted) showToast(context, '"${label.name}" now has ${picked.length} chat${picked.length == 1 ? '' : 's'}', icon: Icons.label_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final label = s.labelById(labelId);
    if (label == null) return const Scaffold(body: SizedBox.shrink());
    final chats = s.conversations.where((c) => label.conversationIds.contains(c.id)).toList();

    return Scaffold(
      appBar: TopBar(
        title: label.name,
        actions: [
          CircleIconBtn(
            icon: Icons.edit_outlined,
            tooltip: 'Edit label',
            onTap: () => showLabelEditor(context, existing: label),
          ),
          CircleIconBtn(
            icon: Icons.delete_outline_rounded,
            tooltip: 'Delete label',
            onTap: () async {
              if (await confirmDeleteLabel(context, label) && context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  LabelChip(text: label.name, fg: label.color, bg: label.color.withValues(alpha: 0.12), dot: true),
                  const SizedBox(width: 10),
                  Text('${chats.length} chat${chats.length == 1 ? '' : 's'}', style: AppText.sub),
                ],
              ),
            ),
            const Divider(),
            if (chats.isEmpty)
              Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(Icons.forum_outlined, color: label.color, size: 36),
                    const SizedBox(height: 10),
                    Text('No chats in this label yet', style: AppText.labelLg.copyWith(fontSize: 15)),
                    const SizedBox(height: 4),
                    Text('Tap "Add chats" to choose customers or groups.', style: AppText.sub, textAlign: TextAlign.center),
                  ],
                ),
              ),
            for (final c in chats)
              ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                leading: _ChatAvatar(c: c),
                title: Text(c.customer.name, style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w700, fontSize: 15.5)),
                subtitle: Text(
                  s.previewTranslation(c)?.text ?? c.preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelXs.copyWith(fontSize: 13),
                ),
                onTap: () => openPage(context, ChatScreen(conversationId: c.id)),
                trailing: IconButton(
                  tooltip: 'Remove from label',
                  icon: Icon(Icons.remove_circle_outline_rounded, color: AppColors.ink3),
                  onPressed: () {
                    s.setLabelChats(label.id, label.conversationIds.where((id) => id != c.id).toList());
                    showToast(context, '${c.customer.name} removed from "${label.name}"');
                  },
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(label: 'Add chats', icon: Icons.playlist_add_rounded, onPressed: () => _addChats(context, label)),
      ),
    );
  }
}

class _ChatAvatar extends StatelessWidget {
  const _ChatAvatar({required this.c});
  final Conversation c;
  @override
  Widget build(BuildContext context) =>
      c.isGroup ? PhotoOrIcon(path: c.photoPath, icon: Icons.groups_rounded, size: 40) : Avatar(initials: c.customer.initials, size: 40);
}

/// Create (no [existing]) or edit a label: name + colour, with a live preview.
Future<void> showLabelEditor(BuildContext context, {ChatLabel? existing}) async {
  final s = context.read<AppState>();
  final name = TextEditingController(text: existing?.name ?? '');
  var color = existing?.color ?? labelPalette[0];
  final saved = await showAppSheet<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(existing == null ? 'Create Label' : 'Edit Label', style: AppText.titleLg),
              const SizedBox(height: 14),
              const FieldLabel('Label name'),
              ScrollSafeField(
                child: TextField(
                  controller: name,
                  autofocus: existing == null,
                  maxLength: 24,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'e.g. Follow Up', counterText: ''),
                  onChanged: (_) => setSheet(() {}),
                ),
              ),
              const SizedBox(height: 14),
              const FieldLabel('Colour'),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final c in labelPalette)
                    GestureDetector(
                      onTap: () => setSheet(() => color = c),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(color: c == color ? AppColors.ink : Colors.transparent, width: 2.5),
                        ),
                        child: c == color ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('Preview  ', style: AppText.sub),
                  LabelChip(text: name.text.trim().isEmpty ? 'Label name' : name.text.trim(), fg: color, bg: color.withValues(alpha: 0.12), dot: true),
                ],
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: existing == null ? 'Create Label' : 'Save Changes',
                onPressed: name.text.trim().isEmpty ? null : () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (saved != true) return;
  final label = existing == null
      ? ChatLabel(id: s.newId('lbl'), name: name.text.trim(), color: color)
      : ChatLabel(id: existing.id, name: name.text.trim(), color: color, conversationIds: existing.conversationIds);
  await s.saveLabel(label);
  if (context.mounted) showToast(context, existing == null ? 'Label "${label.name}" created' : 'Label updated', icon: Icons.label_rounded);
}

/// Asks before deleting; returns true if the label was deleted.
Future<bool> confirmDeleteLabel(BuildContext context, ChatLabel label) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Delete "${label.name}"?'),
      content: const Text('The label is removed. The chats in it are not deleted.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text('Delete', style: TextStyle(color: AppColors.destructive)),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;
  await context.read<AppState>().deleteLabel(label.id);
  if (context.mounted) showToast(context, 'Label "${label.name}" deleted', icon: Icons.delete_outline_rounded);
  return true;
}
