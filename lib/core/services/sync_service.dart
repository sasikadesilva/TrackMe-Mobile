import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../constants/app_constants.dart';
import '../network/connectivity_service.dart';

enum SyncOperation { create, update, delete }

class PendingSyncItem {
  final String id;
  final String endpoint;
  final SyncOperation operation;
  final Map<String, dynamic> data;
  final DateTime createdAt;

  PendingSyncItem({
    required this.id,
    required this.endpoint,
    required this.operation,
    required this.data,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'endpoint': endpoint,
    'operation': operation.name,
    'data': data,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PendingSyncItem.fromMap(Map<dynamic, dynamic> map) => PendingSyncItem(
    id: map['id'],
    endpoint: map['endpoint'],
    operation: SyncOperation.values.byName(map['operation']),
    data: Map<String, dynamic>.from(map['data']),
    createdAt: DateTime.parse(map['createdAt']),
  );
}

class SyncService {
  final Box _pendingBox;

  SyncService(this._pendingBox);

  /// Queue an operation to be synced when online
  Future<void> queue(PendingSyncItem item) async {
    await _pendingBox.put(item.id, item.toMap());
  }

  /// Remove a synced item from the queue
  Future<void> dequeue(String id) async {
    await _pendingBox.delete(id);
  }

  List<PendingSyncItem> getPending() {
    return _pendingBox.values
        .map((e) => PendingSyncItem.fromMap(e as Map))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  int get pendingCount => _pendingBox.length;
}

final syncServiceProvider = Provider<SyncService>((ref) {
  final box = Hive.box(AppConstants.pendingSyncBox);
  return SyncService(box);
});

/// Watches connectivity and auto-syncs when coming back online
final autoSyncProvider = Provider<void>((ref) {
  ref.listen(connectivityProvider, (prev, next) {
    next.whenData((isOnline) {
      if (isOnline) {
        final syncService = ref.read(syncServiceProvider);
        if (syncService.pendingCount > 0) {
          // Trigger sync - each feature's repository handles its own sync
        }
      }
    });
  });
});
