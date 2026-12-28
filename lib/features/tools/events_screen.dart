import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import 'create_event_screen.dart';

/// "+" menu → Events: a two-week schedule strip, the upcoming events grouped by
/// day, and a short "how to create" guide. Appointments are not part of this app.
class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  DateTime? _day; // null = all upcoming

  void _create([DateTime? day]) {
    openPage(context, CreateEventScreen(initialDay: day ?? _day));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final upcoming = s.upcomingEvents;
    final shown = _day == null ? upcoming : upcoming.where((e) => isSameDay(e.start, _day!)).toList();

    // Group by day, keeping date order.
    final groups = <DateTime, List<BusinessEvent>>{};
    for (final e in shown) {
      groups.putIfAbsent(DateTime(e.start.year, e.start.month, e.start.day), () => []).add(e);
    }

    return Scaffold(
      appBar: TopBar(
        title: 'Events',
        actions: [CircleIconBtn(icon: Icons.add_rounded, tooltip: 'Create event', bg: AppColors.primary, fg: Colors.white, onTap: _create)],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _ScheduleStrip(events: upcoming, selected: _day, onSelect: (d) => setState(() => _day = (_day != null && isSameDay(_day!, d)) ? null : d)),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: SmallCaps(
                      _day == null
                          ? tr('Upcoming events ({0})', [upcoming.length])
                          : '${formatEventDay(_day!)} · ${shown.length == 1 ? tr('1 event') : tr('{0} events', [shown.length])}',
                    ),
                  ),
                  if (_day != null)
                    TextButton(
                      onPressed: () => setState(() => _day = null),
                      child: Text(tr('Show all'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                    ),
                ],
              ),
            ),
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SectionCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Icon(Icons.event_available_rounded, color: AppColors.ink3, size: 32),
                      const SizedBox(height: 8),
                      Text(_day == null ? tr('No upcoming events yet') : tr('Nothing scheduled on this day'), style: AppText.labelLg.copyWith(fontSize: 15)),
                      const SizedBox(height: 12),
                      OutlineBtn(label: 'Create an event', icon: Icons.add_rounded, onTap: () => _create(_day)),
                    ],
                  ),
                ),
              ),
            for (final entry in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Text(formatEventDay(entry.key), style: AppText.labelLg.copyWith(color: AppColors.primaryDeep, fontSize: 14)),
              ),
              for (final e in entry.value)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: _EventCard(event: e, invited: e.invitedCustomerIds.length),
                ),
            ],
            const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 0), child: _HowToCard()),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(label: 'Create Event', icon: Icons.add_rounded, onPressed: _create),
      ),
    );
  }
}

/// Next 14 days; a dot marks days that have an event. Tap a day to filter.
class _ScheduleStrip extends StatelessWidget {
  const _ScheduleStrip({required this.events, required this.selected, required this.onSelect});
  final List<BusinessEvent> events;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = [for (var i = 0; i < 14; i++) DateTime(now.year, now.month, now.day + i)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Text(tr('Schedule · {0} {1}', [monthShort(now), now.year]), style: AppText.labelLg.copyWith(fontSize: 15)),
        ),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            itemCount: days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final d = days[i];
              final isSel = selected != null && isSameDay(selected!, d);
              final has = events.any((e) => isSameDay(e.start, d));
              return GestureDetector(
                onTap: () => onSelect(d),
                child: Container(
                  width: 52,
                  decoration: BoxDecoration(
                    color: isSel ? AppColors.primary : (i == 0 ? AppColors.primaryTint : AppColors.input),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isSel ? AppColors.primary : AppColors.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        i == 0 ? tr('Today') : weekdayShort(d),
                        style: AppText.labelXs.copyWith(color: isSel ? Colors.white70 : AppColors.ink3, fontSize: 11),
                      ),
                      const SizedBox(height: 2),
                      Text('${d.day}', style: AppText.titleLg.copyWith(color: isSel ? Colors.white : AppColors.ink, fontSize: 18)),
                      const SizedBox(height: 4),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: has ? (isSel ? Colors.white : AppColors.primary) : Colors.transparent, shape: BoxShape.circle),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.invited});
  final BusinessEvent event;
  final int invited;

  @override
  Widget build(BuildContext context) {
    final e = event;
    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                Text(
                  monthShort(e.start).toUpperCase(),
                  style: AppText.labelXs.copyWith(color: AppColors.primaryDeep, fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
                Text('${e.start.day}', style: AppText.titleLg.copyWith(color: AppColors.primaryDeep, fontSize: 20)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.title, style: AppText.labelLg.copyWith(fontSize: 15)),
                const SizedBox(height: 6),
                _Line(icon: Icons.schedule_rounded, text: '${formatClock(e.start)} – ${formatClock(e.end)}'),
                if (e.place != null && e.place!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  _Line(icon: e.online ? Icons.videocam_outlined : Icons.location_on_outlined, text: e.place!),
                ],
                const SizedBox(height: 8),
                LabelChip(
                  text: invited == 0
                      ? 'No invites yet'
                      : invited == 1
                      ? '1 customer invited'
                      : tr('{0} customers invited', [invited]),
                  fg: AppColors.primaryDeep,
                  bg: AppColors.primaryTint,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 15, color: AppColors.ink3),
      const SizedBox(width: 6),
      Expanded(child: Text(text, style: AppText.sub)),
    ],
  );
}

/// Three-step guide so a new business sees how events work.
class _HowToCard extends StatelessWidget {
  const _HowToCard();

  @override
  Widget build(BuildContext context) {
    const steps = [
      ('Tap "Create Event"', 'Give the event a name and a short description.'),
      ('Pick date, time & place', 'Choose the day, start and end time, and the store or online link.'),
      ('Invite customers', 'Tick who should come. Each one gets the invite in their chat.'),
    ];
    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(tr('How to create an event'), style: AppText.labelLg.copyWith(fontSize: 15))),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: Text('${i + 1}', style: AppText.labelSm.copyWith(color: Colors.white, fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(steps[i].$1),
                          style: AppText.labelMd.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(tr(steps[i].$2), style: AppText.labelXs.copyWith(fontSize: 12.5)),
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
