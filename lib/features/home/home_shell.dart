import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/media.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import '../calls/calls_screen.dart';
import '../chats/inbox_screen.dart';
import '../settings/business_profile_hub_screen.dart';
import '../tools/tools_hub_screen.dart';
import '../updates/updates_screen.dart';

/// 4 tabs: Chats · Updates · Calls · Tools. Settings opens from the "+" menu of Chats and Updates.
/// Bottom bar on phones, rail on the left from [Breakpoints.rail]; list and page side by side from [Breakpoints.twoPane].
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

  static const _tabs = <(IconData, IconData, String, Widget, String)>[
    (Icons.chat_bubble_rounded, Icons.chat_bubble_outline_rounded, 'Chats', InboxScreen(), 'Pick a chat to read and reply'),
    (Icons.view_carousel_rounded, Icons.view_carousel_outlined, 'Updates', UpdatesScreen(), 'Status and channels open here'),
    (Icons.call_rounded, Icons.call_outlined, 'Calls', CallsScreen(), 'Plan a call with a customer'),
    (Icons.business_center_rounded, Icons.business_center_outlined, 'Tools', ToolsHubScreen(), 'Pick a business tool to open it here'),
  ];
  final _panes = [for (final _ in _tabs) GlobalKey<TabPanesState>()];
  final _bodyKey = GlobalKey();

  /// Tabs built so far. The others follow one by one while nothing else happens, so the first tap on them is instant.
  final _opened = <int>{};
  Timer? _next;

  void _buildNextTab() {
    _next = Timer(const Duration(milliseconds: 500), () {
      final i = [for (var i = 0; i < _tabs.length; i++) i].where((i) => !_opened.contains(i)).firstOrNull;
      if (i == null) return;
      setState(() => _opened.add(i));
      _buildNextTab();
    });
  }

  void _select(int i) {
    // Tapping the open tab again goes back to its list.
    if (i == _tab) _panes[i].currentState?.closePages();
    HomeShell.tab.value = i;
  }

  void _onTab() => setState(() {});

  @override
  void dispose() {
    _next?.cancel();
    HomeShell.tab.removeListener(_onTab);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    HomeShell.tab.value = widget.initialTab;
    HomeShell.tab.addListener(_onTab);
    _buildNextTab();
    if (widget.showWelcome) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showToast(context, 'Business Profile Created');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    _opened.add(_tab);
    final unread = context.select<AppState, int>((s) => s.unreadThreads);
    final width = MediaQuery.sizeOf(context).width;
    final rail = width >= Breakpoints.rail;
    final twoPane = width >= Breakpoints.twoPane;
    final items = [
      for (var i = 0; i < _tabs.length; i++)
        _NavItem(icon: _tabs[i].$1, outline: _tabs[i].$2, label: _tabs[i].$3, selected: _tab == i, badge: i == 0 ? unread : 0, onTap: () => _select(i)),
    ];

    final body = IndexedStack(
      key: _bodyKey, // keeps every tab as it was when the rail appears or goes away
      index: _tab,
      children: [
        for (var i = 0; i < _tabs.length; i++)
          if (!_opened.contains(i))
            const SizedBox.shrink()
          else
            _QuietWhileHidden(
              active: _tab == i,
              child: TabPanes(
                key: _panes[i],
                list: _tabs[i].$4,
                hint: _tabs[i].$5,
                active: _tab == i,
                twoPane: twoPane,
                bottomBar: rail ? null : _BottomBar(items: items),
              ),
            ),
      ],
    );
    return Material(
      color: AppColors.surface,
      child: !rail
          ? body
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Rail(items: items, onProfile: () => _panes[_tab].currentState?.open(const BusinessProfileHubScreen())),
                VerticalDivider(width: 1, color: AppColors.border),
                Expanded(
                  child: MediaQuery.removePadding(context: context, removeLeft: true, child: body),
                ),
              ],
            ),
    );
  }
}

/// Holds back [AppState] updates from a tab that is not on screen, and passes them on when it is shown.
/// Without this every new message would rebuild all the open tabs.
class _QuietWhileHidden extends StatefulWidget {
  const _QuietWhileHidden({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<_QuietWhileHidden> createState() => _QuietWhileHiddenState();
}

class _QuietWhileHiddenState extends State<_QuietWhileHidden> {
  VoidCallback? _notify;
  bool _missed = false;

  @override
  void didUpdateWidget(_QuietWhileHidden old) {
    super.didUpdateWidget(old);
    if (widget.active && _missed) {
      _missed = false;
      _notify?.call();
    }
  }

  @override
  Widget build(BuildContext context) => InheritedProvider<AppState>.value(
    value: context.read<AppState>(),
    startListening: (e, state) {
      void onChange() => widget.active ? e.markNeedsNotifyDependents() : _missed = true;
      _notify = e.markNeedsNotifyDependents;
      state.addListener(onChange);
      return () {
        state.removeListener(onChange);
        _notify = null;
      };
    },
    child: widget.child,
  );
}

/// Floating pill with the tabs, on phones.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.items});
  final List<Widget> items;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: context.short ? const EdgeInsets.fromLTRB(12, 2, 12, 2) : const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Container(
        // Lower, without the names, on a very short window such as a Flip's cover screen.
        height: context.short ? 44 : 66,
        padding: EdgeInsets.all(context.short ? 3 : 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: AppColors.border),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: Row(children: [for (final i in items) Expanded(child: i)]),
      ),
    ),
  );
}

/// The same tabs down the left side, on tablets, unfolded phones and in landscape.
class _Rail extends StatelessWidget {
  const _Rail({required this.items, required this.onProfile});
  final List<Widget> items;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final short = Breakpoints.isShort(MediaQuery.sizeOf(context).height);
    return ColoredBox(
      color: AppColors.surface,
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: Breakpoints.railWidth,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Column(
              children: [
                if (!short) ...[const SizedBox(height: 4), const BrandLogo(size: 44), const SizedBox(height: 18)],
                Expanded(
                  child: Column(
                    children: [
                      for (final i in items)
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 60),
                              child: SizedBox.expand(child: i),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: short ? 4 : 8),
                Semantics(
                  button: true,
                  child: Tooltip(
                    message: tr('Business Profile'),
                    child: InkResponse(
                      onTap: onProfile,
                      radius: 30,
                      child: BusinessLogo(path: context.select<AppState, String?>((s) => s.profile?.logoPath), size: short ? 38 : 48),
                    ),
                  ),
                ),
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
    final size = MediaQuery.sizeOf(context);
    final iconOnly = Breakpoints.isShort(size.height) && size.width < Breakpoints.rail;
    return Semantics(
      button: true,
      label: iconOnly ? tr(label) : null,
      selected: selected,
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
                    PositionedDirectional(
                      end: -9,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.badge,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: selected ? AppColors.primary : AppColors.surface, width: 1.5),
                        ),
                        child: Text('$badge', style: AppText.labelSm.copyWith(color: AppColors.onBadge, fontSize: 10)),
                      ),
                    ),
                ],
              ),
              if (!iconOnly) ...[
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  // One line: a long word such as "Einstellungen" gets smaller instead.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tr(label),
                      maxLines: 1,
                      style: AppText.labelXs.copyWith(color: fg, fontWeight: FontWeight.w600, fontSize: 11.5),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
