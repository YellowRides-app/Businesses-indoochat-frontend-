import 'package:material_ui/material_ui.dart';

import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/backend_trace.dart';

/// Dev screen: shows every mock backend call and which dedicated store
/// (PostgreSQL / ScyllaDB / Redis) it maps to in production.
class BackendTraceScreen extends StatelessWidget {
  const BackendTraceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final trace = BackendTrace.instance;
    return Scaffold(
      appBar: const TopBar(title: 'Backend Trace', subtitle: 'Mock calls → production store'),
      body: PageWidth(
        child: ListenableBuilder(
          listenable: trace,
          builder: (_, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final st in BackendStore.values) _StoreChip(store: st, count: trace.entries.where((e) => e.store == st).length)],
              ),
              const SizedBox(height: 14),
              if (trace.entries.isEmpty) Text('No calls yet', style: AppText.sub),
              for (final e in trace.entries)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.input, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _StoreChip(store: e.store),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(e.endpoint, style: AppText.mono.copyWith(color: AppColors.ink, fontSize: 12)),
                          ),
                          Text(
                            '${e.at.hour.toString().padLeft(2, '0')}:${e.at.minute.toString().padLeft(2, '0')}:${e.at.second.toString().padLeft(2, '0')}',
                            style: AppText.labelXs,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(e.detail, style: AppText.labelXs.copyWith(color: AppColors.ink2, fontSize: 12)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoreChip extends StatelessWidget {
  const _StoreChip({required this.store, this.count});
  final BackendStore store;
  final int? count;
  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (store) {
      BackendStore.postgres => (AppColors.primary, AppColors.primaryTint),
      BackendStore.scylla => (AppColors.vivid(const Color(0xFF006975)), AppColors.soft(const Color(0xFFE0F7FA))),
      BackendStore.redis => (AppColors.vivid(const Color(0xFFC62828)), AppColors.soft(const Color(0xFFFFEBEE))),
    };
    return LabelChip(text: count == null ? store.label : '${store.label} · $count', fg: fg, bg: bg);
  }
}
