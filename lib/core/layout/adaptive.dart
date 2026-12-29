import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_language.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

/// The app's own navigator: full-screen pages, toasts and the call reminder use it.
var appNavigatorKey = GlobalKey<NavigatorState>();

/// Layout is chosen from the *window* size, never from the device model or its
/// orientation, so it also follows folding, rotation, split screen and Stage Manager.
class Breakpoints {
  Breakpoints._();

  /// From this width the bottom tab bar becomes a rail on the left.
  static const rail = 600.0;

  /// From this width a tab shows its list and the open page side by side.
  static const twoPane = 700.0;

  static const railWidth = 80.0;

  /// Forms and lists stop growing here on big screens.
  static const maxContent = 720.0;

  static bool isShort(double height) => height < 500;
}

extension ShortWindow on BuildContext {
  /// Flip cover screen, phone on its side: pages use smaller gaps, so more fits.
  bool get short => Breakpoints.isShort(MediaQuery.sizeOf(this).height);

  /// The keyboard leaves room for little more than one line (Flip cover screen). Bars step aside
  /// until it closes, so the box being typed in stays visible. Ask from above the page's Scaffold.
  bool get keyboardFillsWindow {
    final keyboard = MediaQuery.viewInsetsOf(this).bottom;
    return keyboard > 0 && MediaQuery.sizeOf(this).height - MediaQuery.viewPaddingOf(this).top - keyboard < 140;
  }
}

/// Draws the whole app (text, icons, buttons and gaps alike) at the size that suits the window:
/// a little smaller on a folded Flip's outer screen, which is both narrow and short, so that a page shows
/// more than one or two lines; larger on tablets, which are held further away and have room to spare.
/// Every phone keeps its normal size. The text size chosen in the phone's settings still counts.
class FitWindow extends StatelessWidget {
  const FitWindow({super.key, required this.child});
  final Widget child;

  static const _width = 430.0;

  /// The shorter side of a small tablet: larger windows are drawn larger, up to a fifth.
  static const _tablet = 744.0;

  static double scaleFor(Size window) {
    if (window.width < _width && window.height < 440) return math.max(0.8, window.width / _width);
    return (window.shortestSide / _tablet).clamp(1.0, 1.2);
  }

  /// How large the app is drawn in this window.
  static double of(BuildContext context) {
    final view = View.of(context);
    return scaleFor(view.physicalSize / view.devicePixelRatio);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scale = scaleFor(media.size);
    // The same widgets at every size, so nothing on screen is lost while the phone is folded or opened.
    return FittedBox(
      fit: BoxFit.fill,
      alignment: Alignment.topLeft,
      child: SizedBox.fromSize(
        size: media.size / scale,
        child: MediaQuery(
          data: scale == 1
              ? media
              : media.copyWith(
                  size: media.size / scale,
                  padding: media.padding / scale,
                  viewPadding: media.viewPadding / scale,
                  viewInsets: media.viewInsets / scale,
                  systemGestureInsets: media.systemGestureInsets / scale,
                  displayFeatures: const [],
                ),
          child: child,
        ),
      ),
    );
  }
}

/// Keeps page content readable on big screens: full width on phones, centred column on tablets.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child, this.maxWidth = Breakpoints.maxContent});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    bottom: false,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox.expand(child: child),
      ),
    ),
  );
}

/// Closes the keyboard for good. Without this it comes back by itself when a page, sheet or menu closes.
void closeKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

/// Opens [page]: next to the list on wide windows, on top of it on phones.
/// From inside an open page it simply goes one page deeper.
Future<T?> openPage<T>(BuildContext context, Widget page) {
  closeKeyboard();
  final scope = context.getInheritedWidgetOfExactType<_ListScope>();
  if (scope != null) return scope.panes._open<T>(page);
  return Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));
}

/// Opens [page] over the whole window (calls, camera, photo and video viewers).
Future<T?> openFullScreen<T>(BuildContext context, Widget page) {
  closeKeyboard();
  return Navigator.of(context, rootNavigator: true).push<T>(MaterialPageRoute<T>(builder: (_) => page));
}

/// Bottom sheet that never overflows: it scrolls when the window is short
/// (landscape, folded, keyboard open). Pass [scroll] false if [builder] has its own scrolling list.
Future<T?> showAppSheet<T>({required BuildContext context, required WidgetBuilder builder, bool scroll = true, Color? backgroundColor, ShapeBorder? shape}) {
  closeKeyboard();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: backgroundColor,
    shape: shape,
    builder: (ctx) => scroll
        // The part that scrolls ends at the keyboard, so a focused box is never left behind it.
        ? Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
            child: MediaQuery.removeViewInsets(
              context: ctx,
              removeBottom: true,
              child: SingleChildScrollView(child: Builder(builder: builder)),
            ),
          )
        : builder(ctx),
  );
}

/// One bottom tab: its list, plus the page opened from it.
///
/// Both stay mounted when the window changes size, so an open chat (and what is typed
/// in it) survives folding the phone or rotating a tablet.
class TabPanes extends StatefulWidget {
  const TabPanes({super.key, required this.list, required this.active, required this.twoPane, required this.hint, this.bottomBar});

  final Widget list;
  final bool active;
  final bool twoPane;

  /// Shown on the right while nothing is open.
  final String hint;
  final Widget? bottomBar;

  @override
  State<TabPanes> createState() => TabPanesState();

  /// The page open next to the list, on wide windows (to highlight its row).
  static Widget? openPageOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_ListScope>();
    return scope != null && scope.twoPane ? scope.page : null;
  }

  /// True for the page right next to the list, which has nothing to go back to.
  static bool isBasePage(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_DetailScope>();
    if (scope == null || !scope.twoPane) return false;
    final routes = scope.routes;
    return routes.length > 1 && identical(routes[1], ModalRoute.of(context));
  }
}

class TabPanesState extends State<TabPanes> {
  final _nav = GlobalKey<NavigatorState>();
  final _listKey = GlobalKey();
  final _detailKey = GlobalKey();
  late final _observer = _StackObserver(_onStack);
  Widget? _page;
  bool _covered = false;

  void _onStack() {
    final covered = _observer.routes.length > 1;
    if (covered == _covered || !mounted) return;
    setState(() {
      _covered = covered;
      if (!covered) _page = null;
    });
  }

  Future<T?> _open<T>(Widget page) {
    final result = _nav.currentState!.pushAndRemoveUntil<T>(_PaneRoute<T>(builder: (_) => page, instant: widget.twoPane), (r) => r.isFirst);
    setState(() => _page = page);
    return result;
  }

  /// Opens [page] from outside the list (the profile photo on the rail).
  void open(Widget page) {
    closeKeyboard();
    _open<void>(page);
  }

  /// Back to the list (tapping the tab that is already selected).
  void closePages() => _nav.currentState?.popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final two = widget.twoPane;
        final listWidth = two ? (box.maxWidth * 0.44).clamp(300.0, 400.0) : box.maxWidth;
        final list = KeyedSubtree(
          key: _listKey,
          child: _ListScope(
            panes: this,
            twoPane: two,
            page: _page,
            child: Scaffold(
              resizeToAvoidBottomInset: two || !_covered,
              body: RepaintBoundary(child: widget.list),
              bottomNavigationBar: widget.bottomBar,
            ),
          ),
        );
        final detail = KeyedSubtree(
          key: _detailKey,
          child: _DetailScope(
            twoPane: two,
            routes: _observer.routes,
            child: NavigatorPopHandler(
              enabled: widget.active,
              onPopWithResult: (_) => _nav.currentState?.maybePop(),
              child: Navigator(
                key: _nav,
                observers: [_observer],
                onGenerateRoute: (settings) => MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => _DetailPlaceholder(hint: widget.hint),
                ),
              ),
            ),
          ),
        );
        if (!two) {
          return Stack(
            children: [
              Positioned.fill(child: list),
              Positioned.fill(
                child: Offstage(offstage: !_covered, child: detail),
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: listWidth,
              child: _PaneMedia(width: listWidth, removeRight: true, child: list),
            ),
            VerticalDivider(width: 1, color: AppColors.border),
            Expanded(
              child: _PaneMedia(width: box.maxWidth - listWidth - 1, removeLeft: true, child: detail),
            ),
          ],
        );
      },
    );
  }
}

/// Tells a pane its own width, and drops the safe area of the side where another pane is.
class _PaneMedia extends StatelessWidget {
  const _PaneMedia({required this.width, required this.child, this.removeLeft = false, this.removeRight = false});
  final double width;
  final bool removeLeft;
  final bool removeRight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.removePadding(removeLeft: removeLeft, removeRight: removeRight).copyWith(size: Size(width, media.size.height)),
      child: child,
    );
  }
}

class _ListScope extends InheritedWidget {
  const _ListScope({required this.panes, required this.twoPane, required this.page, required super.child});
  final TabPanesState panes;
  final bool twoPane;
  final Widget? page;

  @override
  bool updateShouldNotify(_ListScope old) => old.twoPane != twoPane || old.page != page;
}

class _DetailScope extends InheritedWidget {
  const _DetailScope({required this.twoPane, required this.routes, required super.child});
  final bool twoPane;
  final List<Route<dynamic>> routes;

  @override
  bool updateShouldNotify(_DetailScope old) => old.twoPane != twoPane;
}

class _PaneRoute<T> extends MaterialPageRoute<T> {
  _PaneRoute({required super.builder, required this.instant});

  /// Next to the list a page just appears; on a phone it slides in.
  final bool instant;

  @override
  Duration get transitionDuration => instant ? Duration.zero : super.transitionDuration;
}

class _StackObserver extends NavigatorObserver {
  _StackObserver(this.onChange);
  final VoidCallback onChange;
  final routes = <Route<dynamic>>[];

  void _remove(Route<dynamic> r) {
    routes.remove(r);
    onChange();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.add(route);
    onChange();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // Keep the page on screen until it has finished sliding out.
    if (route is TransitionRoute) {
      route.completed.whenComplete(() => _remove(route));
    } else {
      _remove(route);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : routes.indexOf(oldRoute);
    if (i >= 0 && newRoute != null) routes[i] = newRoute;
    onChange();
  }
}

/// Right side of a wide window while no page is open.
class _DetailPlaceholder extends StatelessWidget {
  const _DetailPlaceholder({required this.hint});
  final String hint;

  @override
  Widget build(BuildContext context) {
    final two = context.dependOnInheritedWidgetOfExactType<_DetailScope>()?.twoPane ?? false;
    if (!two) return const SizedBox.expand();
    return ColoredBox(
      color: AppColors.chatCanvas,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandLogo(size: 84),
              const SizedBox(height: 18),
              Text('IndooChat Business', style: AppText.titleXl.copyWith(fontSize: 20), textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(
                tr(hint),
                style: AppText.bodyMd.copyWith(color: AppColors.ink2),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
