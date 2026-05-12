import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'note_service.dart';

class SyncService extends ChangeNotifier {
  final _noteService = NoteService();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _periodicTimer;
  bool _isSyncing = false;
  bool _syncEnabled = true;
  DateTime? _lastSyncedAt;

  bool get syncEnabled => _syncEnabled;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  void setSyncEnabled(bool value) {
    _syncEnabled = value;
    value ? _start() : _stop();
    notifyListeners();
  }

  void init(bool syncEnabled) {
    _syncEnabled = syncEnabled;
    if (syncEnabled) _start();
  }

  void _start() {
    _connectivitySub?.cancel();
    _periodicTimer?.cancel();

    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final isOnline = results.any((r) => r != ConnectivityResult.none);
      if (isOnline && _syncEnabled) _sync();
    });

    _periodicTimer =
        Timer.periodic(const Duration(minutes: 5), (_) => _sync());

    _sync();
  }

  void _stop() {
    _connectivitySub?.cancel();
    _connectivitySub = null;
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  Future<void> _sync() async {
    if (_isSyncing || !_syncEnabled) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    _isSyncing = true;
    try {
      await _noteService.fullSync();
      _lastSyncedAt = DateTime.now();
      notifyListeners();
    } catch (_) {
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> syncNow() => _sync();

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
