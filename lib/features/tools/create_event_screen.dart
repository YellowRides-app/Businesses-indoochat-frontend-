import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import 'edit_product_screen.dart' show SwitchRow;

/// Full form for a new business event: name, description, date, start/end
/// time, in-store or online place, and which customers get the invite.
class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key, this.initialDay});
  final DateTime? initialDay;

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  late final _place = TextEditingController(text: context.read<AppState>().profile?.address ?? '');
  late DateTime _date;
  TimeOfDay _start = const TimeOfDay(hour: 11, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 13, minute: 0);
  bool _online = false;
  bool _sendInvites = true;
  Set<String>? _invited;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final d = widget.initialDay ?? now.add(const Duration(days: 1));
    _date = DateTime(d.year, d.month, d.day);
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _place.dispose();
    super.dispose();
  }

  DateTime _at(TimeOfDay t) => DateTime(_date.year, _date.month, _date.day, t.hour, t.minute);
  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      helpText: tr('Event date'),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool start) async {
    final picked = await showTimePicker(context: context, initialTime: start ? _start : _end, helpText: start ? tr('Starts at') : tr('Ends at'));
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
        // Keep the end after the start: default to a 2-hour event.
        if (_minutes(_end) <= _minutes(_start)) _end = TimeOfDay(hour: (_start.hour + 2) % 24, minute: _start.minute);
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _save(Set<String> invited) async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      showToast(context, 'Give the event a name', icon: Icons.error_outline_rounded);
      return;
    }
    if (_minutes(_end) <= _minutes(_start)) {
      showToast(context, 'End time must be after the start time', icon: Icons.error_outline_rounded);
      return;
    }
    final start = _at(_start);
    if (start.isBefore(DateTime.now())) {
      showToast(context, 'Pick a time that is still to come', icon: Icons.error_outline_rounded);
      return;
    }
    setState(() => _saving = true);
    final s = context.read<AppState>();
    final event = BusinessEvent(
      id: s.newId('ev'),
      title: title,
      description: _desc.text.trim(),
      start: start,
      end: _at(_end),
      place: _place.text.trim().isEmpty ? null : _place.text.trim(),
      online: _online,
      invitedCustomerIds: invited.toList(),
    );
    await s.createEvent(event, sendInvites: _sendInvites);
    if (!mounted) return;
    Navigator.pop(context);
    showToast(
      context,
      _sendInvites && invited.isNotEmpty
          ? invited.length == 1
                ? 'Event created · invite sent to 1 customer'
                : tr('Event created · invite sent to {0} customers', [invited.length])
          : 'Event created',
      icon: Icons.event_available_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final customers = [for (final c in s.customerChats) c.customer];
    final invited = _invited ??= {};
    final allInvited = customers.isNotEmpty && invited.length == customers.length;

    return Scaffold(
      appBar: const TopBar(title: 'Create Event'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const FieldLabel('Event name *'),
            ScrollSafeField(
              child: TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: tr('e.g. Festive Sale Launch')),
              ),
            ),
            const SizedBox(height: 12),
            const FieldLabel('Description'),
            ScrollSafeField(
              child: TextField(
                controller: _desc,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: tr('What will happen at the event?')),
              ),
            ),
            const SizedBox(height: 18),
            const SmallCaps('Date & time'),
            const SizedBox(height: 8),
            SectionCard(
              child: Column(
                children: [
                  _PickerRow(
                    icon: Icons.calendar_month_rounded,
                    label: 'Date',
                    value: isSameDay(_date, DateTime.now()) || isSameDay(_date, DateTime.now().add(const Duration(days: 1)))
                        ? '${formatEventDay(_date)}, ${_date.day} ${monthShort(_date)}'
                        : '${formatEventDay(_date)} ${_date.year}',
                    onTap: _pickDate,
                  ),
                  const Divider(height: 1),
                  _PickerRow(icon: Icons.schedule_rounded, label: 'Starts', value: formatClock(_at(_start)), onTap: () => _pickTime(true)),
                  const Divider(height: 1),
                  _PickerRow(icon: Icons.timelapse_rounded, label: 'Ends', value: formatClock(_at(_end)), onTap: () => _pickTime(false)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SmallCaps('Where'),
            const SizedBox(height: 8),
            Row(
              children: [
                FilterPill(
                  label: 'In store',
                  selected: !_online,
                  onTap: () => setState(() {
                    _online = false;
                    if (_place.text.isEmpty || _place.text == 'IndooChat Live') _place.text = s.profile?.address ?? '';
                  }),
                ),
                const SizedBox(width: 8),
                FilterPill(
                  label: 'Online',
                  selected: _online,
                  onTap: () => setState(() {
                    _online = true;
                    _place.text = 'IndooChat Live';
                  }),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ScrollSafeField(
              child: TextField(
                controller: _place,
                decoration: InputDecoration(
                  hintText: _online ? tr('Link or platform') : tr('Store address'),
                  prefixIcon: Icon(_online ? Icons.videocam_outlined : Icons.location_on_outlined, color: AppColors.ink3),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: SmallCaps(tr('Invite customers ({0}/{1})', [invited.length, customers.length]))),
                TextButton(
                  onPressed: () => setState(() => allInvited ? invited.clear() : invited.addAll(customers.map((c) => c.id))),
                  child: Text(allInvited ? tr('Clear all') : tr('Select all'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                ),
              ],
            ),
            SectionCard(
              child: Column(
                children: [
                  for (final c in customers)
                    CheckboxListTile(
                      value: invited.contains(c.id),
                      activeColor: AppColors.primary,
                      controlAffinity: ListTileControlAffinity.trailing,
                      onChanged: (_) => setState(() => invited.contains(c.id) ? invited.remove(c.id) : invited.add(c.id)),
                      secondary: Avatar(initials: c.initials, size: 38),
                      title: Text(c.name, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                      subtitle: Text(c.phone, style: AppText.labelXs),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SwitchRow(
              title: 'Send invite in chat',
              sub: 'Each invited customer gets the event details as a message',
              value: _sendInvites,
              onChanged: (v) => setState(() => _sendInvites = v),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(label: 'Create Event', icon: Icons.event_available_rounded, loading: _saving, onPressed: _saving ? null : () => _save(invited)),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({required this.icon, required this.label, required this.value, required this.onTap});
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Text(tr(label), style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          Text(
            tr(value),
            style: AppText.labelMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: AppColors.ink3),
        ],
      ),
    ),
  );
}
