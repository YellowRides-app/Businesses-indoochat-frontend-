import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import 'active_call_screen.dart';

/// Starts a planned call right away: takes it off the plan and opens the call screen.
void callNow(BuildContext context, ScheduledCall call) {
  final s = context.read<AppState>();
  final convId = s.conversationIdFor(call.customer);
  if (convId == null) return;
  s.startScheduledCall(call);
  openFullScreen(context, ActiveCallScreen(conversationId: convId, video: call.video));
}

/// Calls tab button: the plan of scheduled calls — next hour first.
Future<void> showCallPlan(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    scroll: false,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _CallPlanSheet(),
  );
}

class _CallPlanSheet extends StatelessWidget {
  const _CallPlanSheet();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final now = DateTime.now();
    final calls = s.upcomingCalls;
    final nextHour = calls.where((c) => c.at.isBefore(now.add(const Duration(hours: 1)))).toList();
    final today = calls.where((c) => !nextHour.contains(c) && isSameDay(c.at, now)).toList();
    final later = calls.where((c) => !nextHour.contains(c) && !today.contains(c)).toList();

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Call plan'), style: AppText.titleXl),
                      const SizedBox(height: 2),
                      Text(
                        calls.isEmpty ? tr('No calls scheduled') : tr('{0} scheduled · {1} in the next hour', [calls.length, nextHour.length]),
                        style: AppText.sub,
                      ),
                    ],
                  ),
                ),
                CircleIconBtn(icon: Icons.close_rounded, tooltip: 'Close', onTap: () => Navigator.pop(context)),
              ],
            ),
          ),
          Flexible(
            child: calls.isEmpty
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(color: AppColors.primaryTint, shape: BoxShape.circle),
                          child: Icon(Icons.event_available_rounded, color: AppColors.primary, size: 30),
                        ),
                        const SizedBox(height: 14),
                        Text(tr('Nothing planned yet'), style: AppText.titleLg),
                        const SizedBox(height: 4),
                        Text(
                          tr('Schedule a call and the customer gets the time in their chat. We remind you when it is time.'),
                          textAlign: TextAlign.center,
                          style: AppText.sub,
                        ),
                      ],
                    ),
                  )
                : ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    children: [
                      if (nextHour.isNotEmpty) ..._group('NEXT HOUR', nextHour),
                      if (today.isNotEmpty) ..._group('LATER TODAY', today),
                      if (later.isNotEmpty) ..._group('UPCOMING', later),
                    ],
                  ),
          ),
          BottomCta(
            child: PrimaryButton(label: 'Schedule a call', icon: Icons.add_call, onPressed: () => openPage(context, const ScheduleCallScreen())),
          ),
        ],
      ),
    );
  }

  List<Widget> _group(String title, List<ScheduledCall> calls) => [
    Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Text(tr(title), style: AppText.labelSm.copyWith(color: AppColors.ink3, letterSpacing: 0.6)),
    ),
    SectionCard(
      child: Column(
        children: [for (var i = 0; i < calls.length; i++) _PlannedCallRow(call: calls[i], showDivider: i < calls.length - 1)],
      ),
    ),
  ];
}

class _PlannedCallRow extends StatelessWidget {
  const _PlannedCallRow({required this.call, required this.showDivider});
  final ScheduledCall call;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final due = call.isDue;
    final soon = call.at.isBefore(DateTime.now().add(const Duration(hours: 1)));
    return Container(
      decoration: BoxDecoration(
        border: showDivider ? Border(bottom: BorderSide(color: AppColors.border)) : null,
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 12),
      child: Row(
        children: [
          Avatar(initials: call.customer.initials, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  call.customer.name,
                  style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(formatClock(call.at), style: AppText.sub),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: due ? AppColors.paidBg : (soon ? AppColors.pendingBg : AppColors.input),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          call.countdown,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.labelXs.copyWith(
                            fontWeight: FontWeight.w700,
                            color: due ? AppColors.paid : (soon ? AppColors.pendingText : AppColors.ink2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (call.note.isNotEmpty) ...[const SizedBox(height: 3), Text(call.note, style: AppText.labelXs, maxLines: 1, overflow: TextOverflow.ellipsis)],
              ],
            ),
          ),
          const SizedBox(width: 6),
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => callNow(context, call),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(call.video ? Icons.videocam_rounded : Icons.call_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(tr('Call now'), style: AppText.labelSm.copyWith(color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: tr('More'),
            icon: Icon(Icons.more_vert_rounded, color: AppColors.ink2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            color: AppColors.surface,
            onSelected: (v) async {
              if (v == 'reschedule') {
                openPage(context, ScheduleCallScreen(existing: call));
              } else if (v == 'cancel') {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(tr('Cancel this call?')),
                    content: Text(tr('{0} will get a message in chat that the call on {1} is cancelled.', [call.customer.name, call.when])),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Keep'))),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(tr('Cancel call'), style: TextStyle(color: AppColors.destructive)),
                      ),
                    ],
                  ),
                );
                if (ok == true && context.mounted) {
                  await context.read<AppState>().cancelScheduledCall(call);
                  if (context.mounted) showToast(context, tr('Call with {0} cancelled', [call.customer.name]));
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'reschedule', child: Text(tr('Reschedule'))),
              PopupMenuItem(value: 'cancel', child: Text(tr('Cancel call'))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Plan a call with a customer — or call them right now.
class ScheduleCallScreen extends StatefulWidget {
  const ScheduleCallScreen({super.key, this.existing});

  /// When set, the screen reschedules this call.
  final ScheduledCall? existing;

  @override
  State<ScheduleCallScreen> createState() => _ScheduleCallScreenState();
}

class _ScheduleCallScreenState extends State<ScheduleCallScreen> {
  late String? _customerId = widget.existing?.customer.id;
  late bool _video = widget.existing?.video ?? false;
  late DateTime _at = widget.existing?.at ?? _roundUp(DateTime.now().add(const Duration(minutes: 30)));
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  bool _notify = true;
  String? _quick = 'In 30 min';

  static DateTime _roundUp(DateTime d) {
    final extra = (5 - d.minute % 5) % 5;
    return DateTime(d.year, d.month, d.day, d.hour, d.minute + extra);
  }

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) _quick = null;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Map<String, DateTime Function()> get _quickTimes {
    final now = DateTime.now();
    return {
      'In 5 min': () => now.add(const Duration(minutes: 5)),
      'In 15 min': () => now.add(const Duration(minutes: 15)),
      'In 30 min': () => now.add(const Duration(minutes: 30)),
      'In 1 hour': () => now.add(const Duration(hours: 1)),
      'Tomorrow 11 AM': () => DateTime(now.year, now.month, now.day + 1, 11),
    };
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _at.isBefore(now) ? now : _at,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
      helpText: tr('Call date'),
    );
    if (picked == null) return;
    setState(() {
      _at = DateTime(picked.year, picked.month, picked.day, _at.hour, _at.minute);
      _quick = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_at), helpText: tr('Call time'));
    if (picked == null) return;
    setState(() {
      _at = DateTime(_at.year, _at.month, _at.day, picked.hour, picked.minute);
      _quick = null;
    });
  }

  Customer? _customer(AppState s) {
    for (final c in s.customerChats) {
      if (c.customer.id == _customerId) return c.customer;
    }
    return null;
  }

  void _callNow(AppState s) {
    final c = _customer(s);
    if (c == null) return showToast(context, 'Pick a customer first', icon: Icons.info_outline_rounded);
    final convId = s.conversationIdFor(c)!;
    if (widget.existing != null) s.startScheduledCall(widget.existing!);
    // The call covers the whole window, whichever pane this page is in.
    Navigator.pop(context);
    appNavigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => ActiveCallScreen(conversationId: convId, video: _video),
      ),
    );
  }

  Future<void> _schedule(AppState s) async {
    final c = _customer(s);
    if (c == null) return showToast(context, 'Pick a customer first', icon: Icons.info_outline_rounded);
    if (!_at.isAfter(DateTime.now())) return showToast(context, 'Pick a time later than now', icon: Icons.info_outline_rounded);
    final call = widget.existing ?? ScheduledCall(id: s.newId('sc'), customer: c, at: _at);
    call
      ..at = _at
      ..video = _video
      ..note = _note.text.trim();
    final nav = Navigator.of(context);
    await s.scheduleCall(call, notifyCustomer: _notify);
    if (!mounted) return;
    showToast(context, tr('Call with {0} scheduled · {1}', [c.name, call.when]));
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final editing = widget.existing != null;
    final customers = s.customerChats.map((c) => c.customer).toList();
    final chosen = _customer(s);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: Text(editing ? tr('Reschedule Call') : tr('Schedule Call'))),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _label('CUSTOMER'),
            SectionCard(
              child: Column(
                children: [
                  for (var i = 0; i < customers.length; i++)
                    InkWell(
                      onTap: editing ? null : () => setState(() => _customerId = customers[i].id),
                      child: Container(
                        decoration: BoxDecoration(
                          border: i < customers.length - 1 ? Border(bottom: BorderSide(color: AppColors.border)) : null,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            Avatar(initials: customers[i].initials, size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(customers[i].name, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w700)),
                                  Text(customers[i].phone, style: AppText.labelXs),
                                ],
                              ),
                            ),
                            Icon(
                              _customerId == customers[i].id ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                              color: _customerId == customers[i].id ? AppColors.primary : AppColors.ink3,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            _label('CALL TYPE'),
            Row(
              children: [
                _chip('Voice', Icons.call_outlined, !_video, () => setState(() => _video = false)),
                const SizedBox(width: 8),
                _chip('Video', Icons.videocam_outlined, _video, () => setState(() => _video = true)),
              ],
            ),
            _label('WHEN'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in _quickTimes.entries)
                  _chip(
                    e.key,
                    null,
                    _quick == e.key,
                    () => setState(() {
                      _quick = e.key;
                      _at = e.value();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SectionCard(
              child: Column(
                children: [
                  _pickRow(Icons.calendar_month_rounded, 'Date', formatEventDay(_at), _pickDate),
                  Divider(height: 1, color: AppColors.border),
                  _pickRow(Icons.schedule_rounded, 'Time', formatClock(_at), _pickTime),
                ],
              ),
            ),
            _label('NOTE (OPTIONAL)'),
            ScrollSafeField(
              child: TextField(
                controller: _note,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: tr('e.g. Confirm size and delivery date')),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Tell customer in chat'), style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w700)),
                      Text(
                        chosen == null ? tr('They get the call time as a message') : tr('{0} gets the call time as a message', [chosen.name]),
                        style: AppText.labelXs,
                      ),
                    ],
                  ),
                ),
                Switch(value: _notify, onChanged: (v) => setState(() => _notify = v)),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: OutlineBtn(label: 'Call now', icon: _video ? Icons.videocam_rounded : Icons.call_rounded, onTap: () => _callNow(s)),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: PrimaryButton(
                label: editing ? tr('Save · {0}', [formatClock(_at)]) : tr('Schedule · {0}', [formatClock(_at)]),
                icon: Icons.event_available_rounded,
                onPressed: () => _schedule(s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Text(tr(t), style: AppText.labelSm.copyWith(color: AppColors.ink3, letterSpacing: 0.6)),
  );

  Widget _chip(String label, IconData? icon, bool selected, VoidCallback onTap) => Material(
    color: selected ? AppColors.primaryTint : AppColors.input,
    shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.primary : AppColors.border)),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 17, color: selected ? AppColors.primary : AppColors.ink2), const SizedBox(width: 6)],
            Text(tr(label), style: AppText.labelMd.copyWith(color: selected ? AppColors.primary : AppColors.ink2)),
          ],
        ),
      ),
    ),
  );

  Widget _pickRow(IconData icon, String label, String value, VoidCallback onTap) => InkWell(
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

/// Shows a banner over the whole app when a scheduled call's time arrives:
/// "Later" (remind in 5 min) or "Call now".
class CallReminderHost extends StatelessWidget {
  const CallReminderHost({super.key, required this.navigatorKey, required this.child});
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final call = s.loggedIn ? s.dueCall : null;
    return Stack(
      children: [
        child,
        if (call != null)
          Positioned(
            left: 12,
            right: 12,
            top: 0,
            child: SafeArea(
              bottom: false,
              child: Align(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Material(
                    color: AppColors.callBg,
                    elevation: 8,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Avatar(initials: call.customer.initials, size: 42),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr('Scheduled {0} call · now', [call.video ? tr('video') : tr('voice')]),
                                      style: AppText.labelXs.copyWith(color: AppColors.callTimer, fontWeight: FontWeight.w700),
                                    ),
                                    Text(call.customer.name, style: AppText.titleLg.copyWith(color: Colors.white)),
                                    if (call.note.isNotEmpty)
                                      Text(
                                        call.note,
                                        style: AppText.labelXs.copyWith(color: Colors.white70),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextButton(
                                  style: TextButton.styleFrom(foregroundColor: Colors.white, backgroundColor: AppColors.callDock, shape: const StadiumBorder()),
                                  onPressed: s.snoozeDueCall,
                                  child: Text(tr('Later · 5 min')),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    backgroundColor: AppColors.onlineText,
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: () {
                                    final ctx = navigatorKey.currentContext;
                                    if (ctx != null) callNow(ctx, call);
                                  },
                                  icon: Icon(call.video ? Icons.videocam_rounded : Icons.call_rounded, size: 18),
                                  label: Text(tr('Call now')),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
