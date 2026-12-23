import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import 'chat_screen.dart';

class StarredScreen extends StatefulWidget {
  const StarredScreen({super.key});
  @override
  State<StarredScreen> createState() => _StarredScreenState();
}

class _StarredScreenState extends State<StarredScreen> {
  bool _searching = false;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final items = context.watch<AppState>().starred.where((it) => q.isEmpty || '${it.customerName} ${it.text}'.toLowerCase().contains(q)).toList();
    return Scaffold(
      appBar: TopBar(
        title: 'Starred Messages',
        actions: [
          CircleIconBtn(
            icon: _searching ? Icons.close_rounded : Icons.search_rounded,
            tooltip: _searching ? 'Close search' : 'Search starred messages',
            onTap: () => setState(() {
              _searching = !_searching;
              _q = '';
            }),
          ),
        ],
      ),
      body: PageWidth(
        child: Column(
          children: [
            if (_searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SearchField(hint: 'Search starred messages', autofocus: true, onChanged: (v) => setState(() => _q = v)),
              ),
            if (items.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    q.isEmpty ? tr('No starred messages yet.\nLong-press a message to star it.') : tr('No starred messages match "{0}"', [_q]),
                    textAlign: TextAlign.center,
                    style: AppText.sub,
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final it = items[i];
                    return SectionCard(
                      child: InkWell(
                        onTap: it.conversationId == null ? null : () => openPage(context, ChatScreen(conversationId: it.conversationId!)),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text('${it.customerName} · ${it.when}', style: AppText.labelXs.copyWith(fontSize: 12, fontWeight: FontWeight.w600)),
                                        const SizedBox(width: 4),
                                        const Icon(Icons.star_rounded, size: 15, color: AppColors.saffronGold),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(it.text, textDirection: directionOf(it.text), style: AppText.bodyMd.copyWith(fontSize: 15)),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: AppColors.ink3),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
