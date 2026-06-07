import 'package:dio/dio.dart';
import 'package:hive/hive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../models/inventory_model.dart';

class InventoryRepository {
  final Dio _dio;
  final Box<InventoryModel> _box;
  final bool _isOnline;

  InventoryRepository(this._dio, this._box, this._isOnline);

  Future<List<InventoryModel>> getItems({String? search, String? category, bool lowStockOnly = false}) async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/inventory', queryParameters: {
          if (search != null && search.isNotEmpty) 'search': search,
          if (category != null) 'category': category,
          if (lowStockOnly) 'lowStock': 'true',
        });
        final items = (res.data['data'] as List).map((i) => InventoryModel.fromJson(i)).toList();
        for (final item in items) await _box.put(item.id, item);
        return items;
      } catch (_) {}
    }
    var items = _box.values.where((i) => i.isActive).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    if (lowStockOnly) items = items.where((i) => i.isLowStock).toList();
    return items;
  }

  Future<InventoryModel> createItem(Map<String, dynamic> data) async {
    final res = await _dio.post('/inventory', data: data);
    final item = InventoryModel.fromJson(res.data['data']);
    await _box.put(item.id, item);
    return item;
  }

  Future<InventoryModel> updateItem(String id, Map<String, dynamic> data) async {
    final res = await _dio.put('/inventory/$id', data: data);
    final item = InventoryModel.fromJson(res.data['data']);
    await _box.put(item.id, item);
    return item;
  }

  Future<void> deleteItem(String id) async {
    await _dio.delete('/inventory/$id');
    await _box.delete(id);
  }

  Future<InventoryModel> adjustStock(String id, double adjustment) async {
    final res = await _dio.patch('/inventory/$id/adjust', data: {'adjustment': adjustment});
    final item = InventoryModel.fromJson(res.data['data']);
    await _box.put(item.id, item);
    return item;
  }
}

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(
    ref.watch(dioProvider),
    Hive.box<InventoryModel>(AppConstants.inventoryBox),
    ref.watch(isOnlineProvider),
  );
});

// ── Notifier ──────────────────────────────────────────────────────────────────
class InventoryNotifier extends AsyncNotifier<List<InventoryModel>> {
  @override
  Future<List<InventoryModel>> build() => ref.watch(inventoryRepositoryProvider).getItems();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(inventoryRepositoryProvider).getItems());
  }

  Future<InventoryModel> create(Map<String, dynamic> data) async {
    final item = await ref.read(inventoryRepositoryProvider).createItem(data);
    await refresh();
    return item;
  }

  Future<InventoryModel> editItem(String id, Map<String, dynamic> data) async {
    final item = await ref.read(inventoryRepositoryProvider).updateItem(id, data);
    await refresh();
    return item;
  }

  Future<void> delete(String id) async {
    await ref.read(inventoryRepositoryProvider).deleteItem(id);
    await refresh();
  }

  Future<void> adjustStock(String id, double adjustment) async {
    await ref.read(inventoryRepositoryProvider).adjustStock(id, adjustment);
    await refresh();
  }
}

final inventoryNotifierProvider = AsyncNotifierProvider<InventoryNotifier, List<InventoryModel>>(InventoryNotifier.new);
