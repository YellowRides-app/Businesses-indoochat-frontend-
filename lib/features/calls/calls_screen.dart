import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import 'active_call_screen.dart';
import 'call_plan.dart';

/// Tab 3 — 1:1 business call history.
class CallsScreen extends StatelessWidget {
  const CallsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    String? convFor(Customer c) {
      for (final conv in s.conversations) {
        if (conv.customer.id == c.id) return conv.id;
      }
      return null;
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          TabHeader(
            title: 'Calls',
            actions: [
              CircleIconBtn(
                icon: Icons.add_ic_call_outlined,
                tooltip: 'Call plan',
                bg: AppColors.primary,
                fg: Colors.white,
                badge: s.callsInNextHour > 0 ? _Badge(s.callsInNextHour) : null,
                onTap: () => showCallPlan(context),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SectionCard(
              child: NavRow(
                icon: Icons.event_rounded,
                iconBg: AppColors.primaryTint,
                iconColor: AppColors.primary,
                title: 'Schedule Customer Call',
                subtitle: s.upcomingCalls.isEmpty
                    ? 'Pick a customer and a time · they get it in chat'
                    : 'Next: ${s.upcomingCalls.first.customer.name} · ${s.upcomingCalls.first.countdown}',
                showDivider: false,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScheduleCallScreen())),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 6),
            child: Text('Recent', style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700)),
          ),
          if (s.calls.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: Center(child: Text('No calls yet', style: AppText.sub)),
            ),
          for (final call in s.calls)
            InkWell(
              onTap: () {
                final id = convFor(call.customer);
                if (id != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ActiveCallScreen(conversationId: id, video: call.video),
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Avatar(initials: call.customer.initials, size: 48),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            call.customer.name,
                            style: AppText.bodyLg.copyWith(
                              fontWeight: FontWeight.w700,
                              color: call.direction == CallDirection.missed ? AppColors.destructive : AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                switch (call.direction) {
                                  CallDirection.incoming => Icons.call_received_rounded,
                                  CallDirection.outgoing => Icons.call_made_rounded,
                                  CallDirection.missed => Icons.call_missed_rounded,
                                },
                                size: 15,
                                color: call.direction == CallDirection.missed ? AppColors.destructive : AppColors.onlineText,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${_dirLabel(call)} · ${call.duration != null ? '${call.duration} · ' : ''}${call.when}',
                                  style: AppText.sub,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    CircleIconBtn(
                      icon: call.video ? Icons.videocam_outlined : Icons.call_outlined,
                      fg: AppColors.primary,
                      tooltip: 'Call ${call.customer.name}',
                      onTap: () {
                        final id = convFor(call.customer);
                        if (id != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ActiveCallScreen(conversationId: id, video: call.video),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _dirLabel(CallLog c) => switch (c.direction) {
    CallDirection.incoming => 'Incoming ${c.video ? 'Video' : 'Voice'}',
    CallDirection.outgoing => 'Outgoing ${c.video ? 'Video' : 'Voice'}',
    CallDirection.missed => 'Missed ${c.video ? 'Video Call' : 'Voice Call'}',
  };
}

class _Badge extends StatelessWidget {
  const _Badge(this.count);
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
    decoration: BoxDecoration(
      color: AppColors.badge,
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.surface, width: 1.5),
    ),
    alignment: Alignment.center,
    child: Text(
      '$count',
      style: AppText.labelXs.copyWith(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
    ),
  );
}
