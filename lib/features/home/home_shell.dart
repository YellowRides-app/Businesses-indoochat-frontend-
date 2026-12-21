import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import '../calls/calls_screen.dart';
import '../chats/inbox_screen.dart';
import '../settings/settings_screen.dart';
import '../tools/tools_hub_screen.dart';
import '../updates/updates_screen.dart';

/// 5 core bottom tabs: Chats · Updates · Calls · Tools · Settings
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.showWelcome = false, this.initialTab = 0});
  final bool showWelcome;
  final int initialTab;

  /// Current bottom tab; any screen can switch tabs via [switchTab].
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);

  static void switchTab(BuildContext context, int index) => tab.value = index;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int get _tab => HomeShell.tab.value;

  void select(int i) => HomeShell.tab.value = i;

  void _onTab() => setState(() {});

  @override
  void dispose() {
    HomeShell.tab.removeListener(_onTab);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    HomeShell.tab.value = widget.initialTab;
    HomeShell.tab.addListener(_onTab);
    if (widget.showWelcome) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showToast(context, 'Business Profile Created');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.select<AppState, int>((s) => s.unreadThreads);
    return Scaffold(
      body: IndexedStack(index: _tab, children: const [InboxScreen(), UpdatesScreen(), CallsScreen(), ToolsHubScreen(), SettingsScreen()]),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Container(
            height: 66,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(34),
              border: Border.all(color: AppColors.border),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 6))],
            ),
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.chat_bubble_rounded,
                  outline: Icons.chat_bubble_outline_rounded,
                  label: 'Chats',
                  selected: _tab == 0,
                  badge: unread,
                  onTap: () => select(0),
                ),
                _NavItem(
                  icon: Icons.view_carousel_rounded,
                  outline: Icons.view_carousel_outlined,
                  label: 'Updates',
                  selected: _tab == 1,
                  onTap: () => select(1),
                ),
                _NavItem(icon: Icons.call_rounded, outline: Icons.call_outlined, label: 'Calls', selected: _tab == 2, onTap: () => select(2)),
                _NavItem(
                  icon: Icons.business_center_rounded,
                  outline: Icons.business_center_outlined,
                  label: 'Tools',
                  selected: _tab == 3,
                  onTap: () => select(3),
                ),
                _NavItem(icon: Icons.settings_rounded, outline: Icons.settings_outlined, label: 'Settings', selected: _tab == 4, onTap: () => select(4)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.outline, required this.label, required this.selected, required this.onTap, this.badge = 0});
  final IconData icon;
  final IconData outline;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.ink2;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          decoration: BoxDecoration(gradient: selected ? AppColors.ctaGradient : null, borderRadius: BorderRadius.circular(28)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(selected ? icon : outline, color: fg, size: 22),
                  if (badge > 0)
                    Positioned(
                      right: -9,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.badge,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: selected ? AppColors.primary : AppColors.surface, width: 1.5),
                        ),
                        child: Text('$badge', style: AppText.labelSm.copyWith(color: Colors.white, fontSize: 10)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppText.labelXs.copyWith(color: fg, fontWeight: FontWeight.w600, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
