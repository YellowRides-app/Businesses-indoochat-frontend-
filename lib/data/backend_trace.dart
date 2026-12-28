import 'package:flutter/foundation.dart';

/// Which dedicated backend store a call would hit.
enum BackendStore { postgres, scylla, redis }

extension BackendStoreX on BackendStore {
  String get label => switch (this) {
    BackendStore.postgres => 'PostgreSQL',
    BackendStore.scylla => 'ScyllaDB',
    BackendStore.redis => 'Redis',
  };
}

class TraceEntry {
  TraceEntry(this.endpoint, this.store, this.detail) : at = DateTime.now();
  final String endpoint;
  final BackendStore store;
  final String detail;
  final DateTime at;
}

/// Records every mock backend call so the app can show which store
/// (PostgreSQL / ScyllaDB / Redis) each action will use in production.
/// Open it from Settings → Help and feedback → Backend Trace.
class BackendTrace extends ChangeNotifier {
  BackendTrace._();
  static final BackendTrace instance = BackendTrace._();

  final List<TraceEntry> entries = [];

  void log(String endpoint, BackendStore store, String detail) {
    entries.insert(0, TraceEntry(endpoint, store, detail));
    if (entries.length > 200) entries.removeLast();
    debugPrint('[${store.label}] $endpoint — $detail');
    notifyListeners();
  }
}
