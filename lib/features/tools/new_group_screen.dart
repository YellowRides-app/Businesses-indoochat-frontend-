import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import '../../core/media/media.dart';
import '../chats/chat_screen.dart';

class NewGroupScreen extends StatefulWidget {
  const NewGroupScreen({super.key, this.community = false});
  final bool community;
  @override
  State<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends State<NewGroupScreen> {
  late final _name = TextEditingController();
  bool _announce = true;
  final Set<String> _members = {};
  String? _photo;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showToast(context, 'Give the group a name', icon: Icons.error_outline_rounded);
      return;
    }
    setState(() => _creating = true);
    final s = context.read<AppState>();
    final id = await s.createGroup(name: name, memberIds: _members.toList(), photoPath: _photo, announceOnly: _announce);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: id)));
    showToast(
      context,
      _members.isEmpty ? tr('"{0}" created · add members any time', [name]) : tr('"{0}" created with {1} members', [name, _members.length]),
      icon: Icons.groups_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final customers = context.watch<AppState>().customerChats.map((c) => c.customer).toList();
    return Scaffold(
      appBar: TopBar(
        title: widget.community ? 'Business Community' : 'New Group / Community',
        actions: [
          TextButton(
            onPressed: _name.text.trim().isEmpty || _creating ? null : _create,
            child: Text(tr('Create'), style: AppText.labelLg.copyWith(color: AppColors.primary)),
          ),
        ],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () async {
                    final c = await choosePhoto(context, title: 'Group photo', canRemove: _photo != null);
                    if (c != null) setState(() => _photo = c.removed ? null : c.path);
                  },
                  child: Tooltip(
                    message: tr('Add group photo'),
                    child: PhotoOrIcon(path: _photo, icon: Icons.add_a_photo_outlined, size: 64, iconSize: 26),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FieldLabel('Group Name'),
                      ScrollSafeField(
                        child: TextField(
                          controller: _name,
                          style: AppText.bodyLg.copyWith(fontSize: 15),
                          decoration: InputDecoration(hintText: widget.community ? tr('Community name') : tr('Group name')),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SectionCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.campaign_outlined, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Announcement-Only Mode'), style: AppText.labelLg.copyWith(fontSize: 15)),
                        Text(tr('Only admins can send messages'), style: AppText.sub),
                      ],
                    ),
                  ),
                  Toggle(value: _announce, onChanged: (v) => setState(() => _announce = v)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SmallCaps(tr('Add customers ({0} selected)', [_members.length])),
            const SizedBox(height: 8),
            SectionCard(
              child: Column(
                children: [
                  for (final c in customers)
                    InkWell(
                      onTap: () => setState(() => _members.contains(c.id) ? _members.remove(c.id) : _members.add(c.id)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            Avatar(initials: c.initials, size: 42),
                            const SizedBox(width: 12),
                            Expanded(child: Text(c.name, style: AppText.labelLg.copyWith(fontSize: 15))),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: _members.contains(c.id) ? AppColors.primary : Colors.transparent,
                                shape: BoxShape.circle,
                                border: Border.all(color: _members.contains(c.id) ? AppColors.primary : AppColors.ink3, width: 2),
                              ),
                              child: _members.contains(c.id) ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(
          label: widget.community ? 'Create Community' : 'Create Business Group',
          loading: _creating,
          onPressed: _name.text.trim().isEmpty ? null : _create,
        ),
      ),
    );
  }
}
