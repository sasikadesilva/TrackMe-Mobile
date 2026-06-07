import 'package:dio/dio.dart';
import 'package:hive/hive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../models/vehicle_model.dart';

class VehicleRepository {
  final Dio _dio;
  final Box<VehicleModel> _box;
  final bool _isOnline;

  VehicleRepository(this._dio, this._box, this._isOnline);

  Future<List<VehicleModel>> getVehicles() async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/vehicles');
        final vehicles = (res.data['data'] as List)
            .map((v) => VehicleModel.fromJson(v))
            .toList();
        // Cache locally
        await _box.clear();
        for (final v in vehicles) {
          await _box.put(v.id, v);
        }
        return vehicles;
      } catch (_) {
        // Fall through to cache
      }
    }
    return _box.values.toList();
  }

  Future<VehicleModel?> getVehicle(String id) async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/vehicles/$id');
        final vehicle = VehicleModel.fromJson(res.data['data']);
        await _box.put(vehicle.id, vehicle);
        return vehicle;
      } catch (_) {}
    }
    return _box.get(id);
  }

  Future<VehicleModel> createVehicle(Map<String, dynamic> data) async {
    final res = await _dio.post('/vehicles', data: data);
    final vehicle = VehicleModel.fromJson(res.data['data']);
    await _box.put(vehicle.id, vehicle);
    return vehicle;
  }

  Future<VehicleModel> updateVehicle(String id, Map<String, dynamic> data) async {
    final res = await _dio.put('/vehicles/$id', data: data);
    final vehicle = VehicleModel.fromJson(res.data['data']);
    await _box.put(vehicle.id, vehicle);
    return vehicle;
  }

  Future<void> deleteVehicle(String id) async {
    await _dio.delete('/vehicles/$id');
    await _box.delete(id);
  }

  Future<VehicleModel> addService(String vehicleId, Map<String, dynamic> data) async {
    await _dio.post('/vehicles/$vehicleId/services', data: data);
    return await getVehicle(vehicleId) ?? _box.get(vehicleId)!;
  }

  Future<void> deleteService(String vehicleId, String serviceId) async {
    await _dio.delete('/vehicles/$vehicleId/services/$serviceId');
    await getVehicle(vehicleId);
  }

  Future<VehicleModel> addDocument(String vehicleId, Map<String, dynamic> data, {String? filePath}) async {
    FormData formData;
    if (filePath != null) {
      formData = FormData.fromMap({
        ...data,
        'file': await MultipartFile.fromFile(filePath),
      });
    } else {
      formData = FormData.fromMap(data);
    }
    await _dio.post('/vehicles/$vehicleId/documents', data: formData);
    return await getVehicle(vehicleId) ?? _box.get(vehicleId)!;
  }

  Future<void> deleteDocument(String vehicleId, String docId) async {
    await _dio.delete('/vehicles/$vehicleId/documents/$docId');
    await getVehicle(vehicleId);
  }

  Future<Map<String, dynamic>> getVehicleSummary(String vehicleId) async {
    final res = await _dio.get('/vehicles/$vehicleId/summary');
    return res.data['data'];
  }
}

final vehicleRepositoryProvider = Provider<VehicleRepository>((ref) {
  final dio = ref.watch(dioProvider);
  final box = Hive.box<VehicleModel>(AppConstants.vehicleBox);
  final isOnline = ref.watch(isOnlineProvider);
  return VehicleRepository(dio, box, isOnline);
});

// Notifier
class VehiclesNotifier extends AsyncNotifier<List<VehicleModel>> {
  @override
  Future<List<VehicleModel>> build() async {
    return ref.watch(vehicleRepositoryProvider).getVehicles();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(vehicleRepositoryProvider).getVehicles());
  }

  Future<void> create(Map<String, dynamic> data) async {
    await ref.read(vehicleRepositoryProvider).createVehicle(data);
    await refresh();
  }

  Future<void> delete(String id) async {
    await ref.read(vehicleRepositoryProvider).deleteVehicle(id);
    await refresh();
  }
}

final vehiclesNotifierProvider = AsyncNotifierProvider<VehiclesNotifier, List<VehicleModel>>(
  VehiclesNotifier.new,
);

final vehicleDetailProvider = FutureProvider.family<VehicleModel?, String>((ref, id) async {
  return ref.watch(vehicleRepositoryProvider).getVehicle(id);
});
