import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/backend_trace.dart';
import '../../state/app_state.dart';
import 'accounts_sheet.dart';
import 'backend_trace_screen.dart';

// ───────────────────────────── shared pieces ─────────────────────────────

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children, this.footer});
  final String title;
  final List<Widget> children;
  final String? footer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SmallCaps(title),
        const SizedBox(height: 8),
        SectionCard(child: Column(children: children)),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(tr(footer!), style: AppText.labelXs.copyWith(fontSize: 12)),
          ),
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.title, this.subtitle, this.icon, this.trailing, this.onTap, this.color, this.last = false});
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? color;
  final bool last;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (icon != null) ...[Icon(icon, color: color ?? AppColors.ink2, size: 22), const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(title), style: AppText.labelLg.copyWith(fontSize: 15, color: color ?? AppColors.ink)),
                if (subtitle != null) ...[const SizedBox(height: 2), Text(tr(subtitle!), style: AppText.sub)],
              ],
            ),
          ),
          trailing ?? (onTap != null ? Icon(Icons.chevron_right_rounded, color: AppColors.ink3) : const SizedBox.shrink()),
        ],
      ),
    ),
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.title, required this.value, required this.onChanged, this.subtitle, this.last = false});
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool last;
  @override
  Widget build(BuildContext context) => _Row(
    title: title,
    subtitle: subtitle,
    last: last,
    onTap: () => onChanged(!value),
    trailing: Toggle(value: value, onChanged: onChanged),
  );
}

/// A row showing the current choice; tapping opens a radio list.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.title, required this.value, required this.options, required this.onPick, this.last = false});
  final String title;
  final String value;
  final List<String> options;
  final ValueChanged<String> onPick;
  final bool last;

  @override
  Widget build(BuildContext context) => _Row(
    title: title,
    subtitle: value,
    last: last,
    onTap: () async {
      final v = await pickOne(context, title: title, options: options, current: value);
      if (v != null) onPick(v);
    },
  );
}

Future<String?> pickOne(BuildContext context, {required String title, required List<String> options, required String current}) {
  return showAppSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Text(tr(title), style: AppText.titleLg),
          ),
          for (final o in options)
            ListTile(
              title: Text(tr(o)),
              trailing: Icon(
                o == current ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: o == current ? AppColors.primary : AppColors.ink3,
              ),
              onTap: () => Navigator.pop(ctx, o),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

void _saved(BuildContext context, String what) {
  BackendTrace.instance.log('PUT /business/settings', BackendStore.postgres, 'UPDATE business_settings · $what');
  showToast(context, tr('{0} updated', [what]));
}

// ───────────────────────────── Account ─────────────────────────────

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _setPin(BuildContext context) async {
    final s = context.read<AppState>();
    final pin = await showDialog<String>(context: context, builder: (_) => const _PinDialog());
    if (pin == null || !context.mounted) return;
    s.updateSettings(() => s.twoStepPin = pin);
    _saved(context, '2-step PIN');
  }

  Future<void> _changeNumber(BuildContext context) async {
    final s = context.read<AppState>();
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Change business number')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Your chats, catalog and settings move to the new number.'), style: AppText.sub),
            const SizedBox(height: 12),
            ScrollSafeField(
              child: TextField(
                controller: c,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(hintText: tr('+91 98xxx xxxxx')),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Change'))),
        ],
      ),
    );
    final number = c.text.trim();
    if (ok != true || !context.mounted) return;
    if (number.replaceAll(RegExp(r'\D'), '').length < 10) {
      showToast(context, 'Enter a full phone number', icon: Icons.error_outline_rounded);
      return;
    }
    s.updateSettings(() {
      s.phone = number;
      s.profile?.phone = number;
    });
    _saved(context, 'Business number');
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(tr('Delete business account?')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('This removes your business profile, catalog, quick replies and chat history. Type DELETE to confirm.'), style: AppText.sub),
              const SizedBox(height: 12),
              ScrollSafeField(
                child: TextField(
                  controller: c,
                  onChanged: (_) => set(() {}),
                  decoration: InputDecoration(hintText: tr('DELETE')),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'))),
            TextButton(
              onPressed: c.text.trim() == 'DELETE' ? () => Navigator.pop(ctx, true) : null,
              child: Text(tr('Delete'), style: TextStyle(color: AppColors.destructive)),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    BackendTrace.instance.log('DELETE /business/account', BackendStore.postgres, 'Schedule account deletion');
    logOut(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final pinOn = s.twoStepPin != null;
    return Scaffold(
      appBar: const TopBar(title: 'Account'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _Group(
              title: 'Security',
              footer: 'With 2-step PIN on, the PIN is asked when this number is registered on a new phone.',
              children: [
                _Row(
                  icon: Icons.pin_outlined,
                  title: '2-Step PIN',
                  subtitle: pinOn ? tr('On · {0}', ['•' * 6]) : 'Off',
                  trailing: Toggle(
                    value: pinOn,
                    onChanged: (v) {
                      if (v) {
                        _setPin(context);
                      } else {
                        s.updateSettings(() => s.twoStepPin = null);
                        _saved(context, '2-step PIN turned off ·');
                      }
                    },
                  ),
                ),
                if (pinOn) _Row(icon: Icons.password_rounded, title: 'Change PIN', onTap: () => _setPin(context)),
                _Row(
                  icon: Icons.alternate_email_rounded,
                  title: 'Recovery email',
                  subtitle: s.recoveryEmail.isEmpty ? 'Not added' : s.recoveryEmail,
                  last: true,
                  onTap: () async {
                    final c = TextEditingController(text: s.recoveryEmail);
                    final v = await showDialog<String>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(tr('Recovery email')),
                        content: ScrollSafeField(
                          child: TextField(
                            controller: c,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(hintText: tr('name@business.com')),
                          ),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Cancel'))),
                          TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(tr('Save'))),
                        ],
                      ),
                    );
                    if (v == null || !context.mounted) return;
                    if (v.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
                      showToast(context, 'That email does not look right', icon: Icons.error_outline_rounded);
                      return;
                    }
                    s.updateSettings(() => s.recoveryEmail = v);
                    _saved(context, 'Recovery email');
                  },
                ),
              ],
            ),
            _Group(
              title: 'Account',
              children: [
                _Row(icon: Icons.phone_iphone_rounded, title: 'Business number', subtitle: s.profile?.phone ?? s.phone, onTap: () => _changeNumber(context)),
                _Row(
                  icon: Icons.verified_outlined,
                  title: 'Business verification',
                  subtitle: (s.profile?.verified ?? false) ? 'Verified business · blue tick active' : 'Not verified yet',
                  trailing: (s.profile?.verified ?? false) ? Icon(Icons.verified_rounded, color: AppColors.primary) : null,
                ),
                _Row(
                  icon: Icons.description_outlined,
                  title: 'Request account info',
                  subtitle: 'Get a report of your account settings',
                  last: true,
                  onTap: () {
                    BackendTrace.instance.log('POST /business/account/report', BackendStore.postgres, 'Queue account report');
                    showToast(context, 'Report requested · ready within 3 days', icon: Icons.description_outlined);
                  },
                ),
              ],
            ),
            _Group(
              title: 'Danger zone',
              children: [
                _Row(
                  icon: Icons.delete_forever_outlined,
                  title: 'Delete business account',
                  color: AppColors.destructive,
                  last: true,
                  onTap: () => _deleteAccount(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Enter a 6-digit PIN twice.
class _PinDialog extends StatefulWidget {
  const _PinDialog();
  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _c = TextEditingController();
  String? _first;
  String? _error;

  void _next() {
    final v = _c.text;
    if (v.length != 6) return setState(() => _error = 'PIN must be 6 digits');
    if (_first == null) {
      setState(() {
        _first = v;
        _error = null;
        _c.clear();
      });
    } else if (v == _first) {
      Navigator.pop(context, v);
    } else {
      setState(() {
        _first = null;
        _error = 'PINs did not match · try again';
        _c.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(_first == null ? tr('Create a 6-digit PIN') : tr('Confirm your PIN')),
    content: ScrollSafeField(
      child: TextField(
        controller: _c,
        autofocus: true,
        obscureText: true,
        maxLength: 6,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: AppText.titleXl.copyWith(letterSpacing: 10),
        decoration: InputDecoration(counterText: '', errorText: _error),
        onChanged: (v) {
          if (v.length == 6) _next();
        },
        onEditingComplete: _next, // keeps the keyboard open between the two steps
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
      TextButton(onPressed: _next, child: Text(_first == null ? tr('Next') : tr('Save'))),
    ],
  );
}

// ───────────────────────────── Privacy ─────────────────────────────

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  static const _who = ['Everyone', 'My customers', 'Nobody'];

  Future<void> _block(BuildContext context) async {
    final s = context.read<AppState>();
    final options = [for (final c in s.customerChats) c.customer]..removeWhere((c) => s.blocked.any((b) => b.id == c.id));
    final pick = await showAppSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(tr('Block a contact'), style: AppText.titleLg),
            ),
            for (var i = 0; i < options.length; i++)
              ListTile(
                leading: Avatar(initials: options[i].initials, size: 40),
                title: Text(options[i].name),
                subtitle: Text(options[i].phone),
                onTap: () => Navigator.pop(ctx, i),
              ),
          ],
        ),
      ),
    );
    if (pick == null || !context.mounted) return;
    s.updateSettings(() => s.blocked.add(options[pick]));
    showToast(context, tr('{0} blocked', [options[pick].name]), icon: Icons.block_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: const TopBar(title: 'Privacy'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: SectionCard(
                color: AppColors.translationBg,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.lock_rounded, color: AppColors.translationText),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr('Messages and calls with customers are end-to-end encrypted. Not even IndooChat can read them.'),
                        style: AppText.bodyMd.copyWith(color: AppColors.translationText),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _Group(
              title: 'Who can see',
              children: [
                _ChoiceRow(
                  title: 'Last seen & online',
                  value: s.lastSeenVisibility,
                  options: _who,
                  onPick: (v) {
                    s.updateSettings(() => s.lastSeenVisibility = v);
                    _saved(context, 'Last seen');
                  },
                ),
                _ChoiceRow(
                  title: 'Profile photo',
                  value: s.profilePhotoVisibility,
                  options: _who,
                  onPick: (v) {
                    s.updateSettings(() => s.profilePhotoVisibility = v);
                    _saved(context, 'Profile photo privacy');
                  },
                ),
                _ChoiceRow(
                  title: 'About',
                  value: s.aboutVisibility,
                  options: _who,
                  last: true,
                  onPick: (v) {
                    s.updateSettings(() => s.aboutVisibility = v);
                    _saved(context, 'About privacy');
                  },
                ),
              ],
            ),
            _Group(
              title: 'Messages',
              footer: 'If you turn off read receipts, you will not see them from customers either.',
              children: [
                _SwitchRow(
                  title: 'Read receipts',
                  value: s.readReceipts,
                  onChanged: (v) {
                    s.updateSettings(() => s.readReceipts = v);
                    _saved(context, 'Read receipts');
                  },
                ),
                _ChoiceRow(
                  title: 'Default message timer',
                  value: s.defaultTimer,
                  options: const ['Off', '24 hours', '7 days', '90 days'],
                  last: true,
                  onPick: (v) {
                    s.updateSettings(() => s.defaultTimer = v);
                    _saved(context, 'Message timer');
                  },
                ),
              ],
            ),
            _Group(
              title: 'App lock',
              children: [
                _SwitchRow(
                  title: 'Lock with Face ID / fingerprint',
                  value: s.appLock,
                  last: !s.appLock,
                  onChanged: (v) {
                    s.updateSettings(() => s.appLock = v);
                    _saved(context, 'App lock');
                  },
                ),
                if (s.appLock)
                  _ChoiceRow(
                    title: 'Lock after',
                    value: s.appLockAfter,
                    options: const ['Immediately', 'After 1 minute', 'After 30 minutes'],
                    last: true,
                    onPick: (v) {
                      s.updateSettings(() => s.appLockAfter = v);
                      _saved(context, 'App lock timer');
                    },
                  ),
              ],
            ),
            _Group(
              title: tr('Blocked contacts ({0})', [s.blocked.length]),
              children: [
                for (final b in s.blocked)
                  _Row(
                    title: b.name,
                    subtitle: b.phone,
                    trailing: TextButton(
                      onPressed: () {
                        s.updateSettings(() => s.blocked.remove(b));
                        showToast(context, tr('{0} unblocked', [b.name]), icon: Icons.lock_open_rounded);
                      },
                      child: Text(tr('Unblock')),
                    ),
                  ),
                _Row(icon: Icons.person_add_disabled_outlined, title: 'Block a contact', color: AppColors.primary, last: true, onTap: () => _block(context)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Notifications ─────────────────────────────

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  static const _tones = ['Indoo Chime', 'Bazaar Bell', 'Soft Pop', 'Classic Ding', 'None'];
  static const _rings = ['Classic Ring', 'Sitar Loop', 'Tabla Beat', 'Digital'];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    void set(String what, VoidCallback f) {
      s.updateSettings(f);
      _saved(context, what);
    }

    return Scaffold(
      appBar: const TopBar(title: 'Notifications'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _Group(
              title: 'Customer alerts',
              children: [
                _SwitchRow(
                  title: 'New customer messages',
                  subtitle: 'Alert when someone messages for the first time',
                  value: s.newCustomerAlerts,
                  onChanged: (v) => set('New customer alerts', () => s.newCustomerAlerts = v),
                ),
                _SwitchRow(
                  title: 'Order updates',
                  subtitle: 'New orders and order changes',
                  value: s.orderAlerts,
                  onChanged: (v) => set('Order alerts', () => s.orderAlerts = v),
                ),
                _SwitchRow(title: 'Group messages', value: s.groupAlerts, last: true, onChanged: (v) => set('Group alerts', () => s.groupAlerts = v)),
              ],
            ),
            _Group(
              title: 'Sound & display',
              children: [
                _ChoiceRow(title: 'Message tone', value: s.messageTone, options: _tones, onPick: (v) => set('Message tone', () => s.messageTone = v)),
                _ChoiceRow(title: 'Call ringtone', value: s.callRingtone, options: _rings, onPick: (v) => set('Ringtone', () => s.callRingtone = v)),
                _SwitchRow(title: 'Vibrate', value: s.vibrate, onChanged: (v) => set('Vibrate', () => s.vibrate = v)),
                _SwitchRow(
                  title: 'Show message preview',
                  subtitle: 'Show the message text in notifications',
                  value: s.showPreviews,
                  last: true,
                  onChanged: (v) => set('Message preview', () => s.showPreviews = v),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: OutlineBtn(
                label: 'Reset notification settings',
                icon: Icons.restart_alt_rounded,
                onTap: () => set('Notification settings', () {
                  s
                    ..newCustomerAlerts = true
                    ..orderAlerts = true
                    ..groupAlerts = true
                    ..messageTone = _tones.first
                    ..callRingtone = _rings.first
                    ..vibrate = true
                    ..showPreviews = true;
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Storage & backup ─────────────────────────────

class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key});
  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  bool _backingUp = false;

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return tr('Just now');
    if (d.inHours < 1) return tr('{0} min ago', [d.inMinutes]);
    if (d.inDays < 1) return tr('{0} h ago', [d.inHours]);
    return d.inDays == 1 ? tr('Yesterday') : tr('{0} days ago', [d.inDays]);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final used = s.usedStorageMb;
    const total = 1024.0;
    void set(String what, VoidCallback f) {
      s.updateSettings(f);
      _saved(context, what);
    }

    final chats = s.conversations.where((c) => (s.chatStorageMb[c.id] ?? 0) > 0).toList()
      ..sort((a, b) => (s.chatStorageMb[b.id] ?? 0).compareTo(s.chatStorageMb[a.id] ?? 0));

    return Scaffold(
      appBar: const TopBar(title: 'Storage and data'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: SectionCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('{0} MB used', [used.toStringAsFixed(1)]), style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(tr('of {0} MB business media quota', [total.toStringAsFixed(0)]), style: AppText.sub),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(value: used / total, minHeight: 10, color: AppColors.primary, backgroundColor: AppColors.input),
                    ),
                  ],
                ),
              ),
            ),
            _Group(
              title: 'Media by chat',
              footer: 'Clearing media removes photos, videos and voice notes from this phone. Messages stay.',
              children: [
                if (chats.isEmpty) const _Row(title: 'No media stored', last: true),
                for (var i = 0; i < chats.length; i++)
                  _Row(
                    title: chats[i].customer.name,
                    subtitle: tr('{0} MB', [s.chatStorageMb[chats[i].id]!.toStringAsFixed(1)]),
                    last: i == chats.length - 1,
                    trailing: TextButton(
                      onPressed: () {
                        s.clearChatMedia(chats[i].id);
                        showToast(context, tr('Media cleared for {0}', [chats[i].customer.name]), icon: Icons.cleaning_services_outlined);
                      },
                      child: Text(tr('Clear')),
                    ),
                  ),
              ],
            ),
            _Group(
              title: 'Media auto-download',
              children: [
                for (final k in s.autoDownload.keys)
                  _ChoiceRow(
                    title: k,
                    value: s.autoDownload[k]!,
                    options: const ['Wi-Fi and mobile data', 'Wi-Fi only', 'Never'],
                    last: k == s.autoDownload.keys.last,
                    onPick: (v) => set('$k auto-download', () => s.autoDownload[k] = v),
                  ),
              ],
            ),
            _Group(
              title: 'Encrypted cloud backup',
              children: [
                _Row(icon: Icons.cloud_done_outlined, title: 'Last backup', subtitle: s.lastBackup == null ? 'Never' : _ago(s.lastBackup!)),
                _ChoiceRow(
                  title: 'Back up automatically',
                  value: s.backupFrequency,
                  options: const ['Daily', 'Weekly', 'Monthly', 'Off'],
                  onPick: (v) => set('Backup frequency', () => s.backupFrequency = v),
                ),
                _SwitchRow(
                  title: 'Include videos',
                  value: s.backupIncludeVideos,
                  last: true,
                  onChanged: (v) => set('Backup videos', () => s.backupIncludeVideos = v),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: PrimaryButton(
                label: _backingUp ? 'Backing up…' : 'Back up now',
                icon: Icons.backup_outlined,
                loading: _backingUp,
                onPressed: () async {
                  setState(() => _backingUp = true);
                  await s.backupNow();
                  if (!mounted) return;
                  setState(() => _backingUp = false);
                  showToast(this.context, 'Backup complete', icon: Icons.cloud_done_rounded);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Help and feedback ─────────────────────────────

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const faqs = [
    (
      'How do I get the blue verified tick?',
      'Keep your business profile complete (logo, address, hours) and active for 30 days. Verification is reviewed automatically.',
    ),
    (
      'How does translation work?',
      'Settings → Language Intelligence. In Private Mode and On-demand, tap a customer message to translate it. In Smart Mode, new messages are translated as they arrive. Pick your language under Translate to.',
    ),
    ('Can customers see my personal IndooChat?', 'No. IndooChat Business is a separate account with its own number, chats and profile.'),
    ('How do I share my catalog?', 'Open Tools → Catalog and tap the link icon, or tap the shop icon in any chat to send a product card.'),
    ('How do labels work?', 'In the Inbox tap + next to the filters, then Labels. Create a label and add the chats you want in it.'),
    ('How do I create an event?', 'In Chats tap +, then Events → Create Event. Pick the date, time and place, then tick the customers to invite.'),
  ];

  /// Writes to support: a problem, or with [idea] what they like or miss.
  Future<void> _contact(BuildContext context, {bool idea = false}) async {
    final c = TextEditingController();
    final sent = await showAppSheet<bool>(
      context: context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(
          child: StatefulBuilder(
            builder: (ctx, set) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(idea ? 'Send feedback' : 'Contact support'), style: AppText.titleLg),
                const SizedBox(height: 4),
                Text(
                  tr(idea ? 'Tell us what you like and what is missing.' : 'Describe the problem. We reply in this app within 24 hours.'),
                  style: AppText.sub,
                ),
                const SizedBox(height: 12),
                ScrollSafeField(
                  child: TextField(
                    controller: c,
                    autofocus: true,
                    minLines: 4,
                    maxLines: 6,
                    onChanged: (_) => set(() {}),
                    decoration: InputDecoration(hintText: tr(idea ? 'Your idea' : 'What went wrong?')),
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(label: idea ? 'Send feedback' : 'Send to support', onPressed: c.text.trim().length < 5 ? null : () => Navigator.pop(ctx, true)),
              ],
            ),
          ),
        ),
      ),
    );
    if (sent != true || !context.mounted) return;
    if (idea) {
      BackendTrace.instance.log('POST /support/feedback', BackendStore.postgres, 'INSERT app_feedback');
      showToast(context, 'Thank you! Your feedback was sent', icon: Icons.favorite_rounded);
      return;
    }
    final ticket = 'IC-${DateTime.now().millisecondsSinceEpoch % 100000}';
    BackendTrace.instance.log('POST /support/tickets', BackendStore.postgres, 'INSERT support_tickets $ticket');
    showToast(context, tr('Ticket {0} sent · we will reply within 24 h', [ticket]), icon: Icons.support_agent_rounded);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TopBar(title: 'Help and feedback'),
    body: PageWidth(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _Group(
            title: 'Get help',
            children: [
              _Row(icon: Icons.support_agent_rounded, title: 'Contact support', subtitle: 'Replies within 24 hours', onTap: () => _contact(context)),
              _Row(
                icon: Icons.lightbulb_outline_rounded,
                title: 'Send feedback',
                subtitle: 'Tell us what you like and what is missing.',
                onTap: () => _contact(context, idea: true),
              ),
              _Row(icon: Icons.article_outlined, title: 'Terms & Privacy Policy', onTap: () => openPage(context, const _TermsScreen())),
              _Row(
                icon: Icons.storage_rounded,
                title: 'Backend Trace (Dev)',
                subtitle: 'See PostgreSQL / ScyllaDB / Redis calls',
                last: true,
                onTap: () => openPage(context, const BackendTraceScreen()),
              ),
            ],
          ),
          Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: SmallCaps('Frequently asked questions')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SectionCard(
              child: Column(
                children: [
                  for (final f in faqs)
                    ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: Text(tr(f.$1), style: AppText.labelLg.copyWith(fontSize: 14.5)),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      children: [Text(tr(f.$2), style: AppText.bodyMd.copyWith(color: AppColors.ink2))],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(child: Text(tr('IndooChat Business · v0.1.0'), style: AppText.labelXs)),
        ],
      ),
    ),
  );
}

class _TermsScreen extends StatelessWidget {
  const _TermsScreen();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TopBar(title: 'Terms & Privacy'),
    body: PageWidth(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(tr('Terms of Service'), style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            tr(
              'IndooChat Business lets you talk to customers, share your catalog and organise chats. '
              'Use it only for your own business, do not send spam, and keep customer data private.',
            ),
            style: AppText.bodyMd.copyWith(color: AppColors.ink2, height: 1.5),
          ),
          const SizedBox(height: 20),
          Text(tr('Privacy Policy'), style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            tr(
              'Messages and calls are end-to-end encrypted. Your business profile, catalog and settings are stored on IndooChat Business servers, '
              'separate from personal IndooChat. You can request a report of your data or delete your account at any time from Settings → Account.',
            ),
            style: AppText.bodyMd.copyWith(color: AppColors.ink2, height: 1.5),
          ),
        ],
      ),
    ),
  );
}
