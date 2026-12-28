import 'package:flutter/foundation.dart';

import 'app_state.dart';

/// The business accounts signed in on this phone. Each one has its own [AppState], so chats,
/// catalog and settings never mix. The app shows [current]; changing it starts the app fresh for that account.
class Accounts extends ChangeNotifier {
  Accounts({required AppState first, required this.create}) : _all = [first], _current = first;

  /// Makes the state of an account that is about to be added.
  final AppState Function() create;
  final List<AppState> _all;
  AppState _current;
  AppState? _before;

  AppState get current => _current;
  List<AppState> get all => List.unmodifiable(_all);

  /// True from "Add another account" until its number is verified.
  bool get adding => _before != null && !_current.loggedIn;

  bool hasNumber(String phone) {
    String digits(String s) => s.replaceAll(RegExp(r'\D'), '');
    return _all.any((a) => a.loggedIn && digits(a.profile?.phone ?? a.phone) == digits(phone));
  }

  /// Starts the login for one more account.
  void add() {
    _before = _current;
    final fresh = create();
    _all.add(fresh);
    _show(fresh);
  }

  void cancelAdding() {
    final back = _before;
    if (back == null) return;
    _drop(_current);
    _show(back);
  }

  void switchTo(AppState account) {
    if (account == _current || !_all.contains(account)) return;
    _show(account);
  }

  /// Logs the current account out and opens another one; false when it is the only account.
  bool leaveCurrent() {
    final others = _all.where((a) => a != _current && a.loggedIn);
    if (others.isEmpty) return false;
    final next = others.first;
    _drop(_current);
    _show(next);
    return true;
  }

  void _drop(AppState account) {
    account
      ..logout()
      ..stop();
    _all.remove(account);
  }

  void _show(AppState account) {
    if (account.loggedIn) _before = null;
    _current = account;
    notifyListeners();
  }
}
