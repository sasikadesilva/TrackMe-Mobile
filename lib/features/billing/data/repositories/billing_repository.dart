import 'package:dio/dio.dart';
import 'package:hive/hive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/services/upload_service.dart';
import '../../../../shared/widgets/attachment_picker.dart';
import '../models/bill_model.dart';

class BillingRepository {
  final Dio _dio;
  final Box<BillModel> _box;
  final bool _isOnline;

  BillingRepository(this._dio, this._box, this._isOnline);

  Future<List<BillModel>> getBills({String? status, int page = 1}) async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/billing', queryParameters: {
          if (status != null) 'status': status,
          'page': page,
          'limit': AppConstants.defaultPageSize,
          'isShared': 'false', // My Bills: exclude received bills
        });
        final bills = (res.data['data'] as List).map((b) => BillModel.fromJson(b)).toList();
        for (final b in bills) await _box.put(b.id, b);
        return bills;
      } catch (_) {}
    }
    return _box.values.where((b) => !b.isShared).toList()..sort((a, b) => b.billDate.compareTo(a.billDate));
  }

  Future<BillModel?> getBill(String id) async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/billing/$id');
        final bill = BillModel.fromJson(res.data['data']);
        await _box.put(bill.id, bill);
        return bill;
      } catch (_) {}
    }
    return _box.get(id);
  }

  Future<BillModel> createBill(Map<String, dynamic> data) async {
    final res = await _dio.post('/billing', data: data);
    final bill = BillModel.fromJson(res.data['data']);
    await _box.put(bill.id, bill);
    return bill;
  }

  Future<BillModel> updateStatus(String id, String status, {String? paymentMethod}) async {
    final res = await _dio.patch('/billing/$id/status', data: {
      'status': status,
      if (paymentMethod != null) 'paymentMethod': paymentMethod,
    });
    final bill = BillModel.fromJson(res.data['data']);
    await _box.put(bill.id, bill);
    return bill;
  }

  Future<void> deleteBill(String id) async {
    await _dio.delete('/billing/$id');
    await _box.delete(id);
  }

  String getPdfUrl(String id) => '${_dio.options.baseUrl}/billing/$id/pdf';
  String publicPdfUrl(String token) => '${_dio.options.baseUrl}/qr/view/$token/pdf';

  Future<List<BillModel>> getReceivedBills() async {
    if (_isOnline) {
      try {
        final res = await _dio.get('/billing', queryParameters: {'isShared': 'true', 'limit': 50});
        final bills = (res.data['data'] as List)
            .map((b) => BillModel.fromJson(b))
            .where((b) => b.isShared)
            .toList();
        for (final b in bills) await _box.put('shared_${b.id}', b);
        return bills;
      } catch (_) {}
    }
    return _box.values.where((b) => b.isShared).toList()
      ..sort((a, b) => b.billDate.compareTo(a.billDate));
  }

  Future<BillModel> importBillFromQR(String token) async {
    final res = await _dio.post('/qr/bills/$token/import');
    final bill = BillModel.fromJson(res.data['data']);
    await _box.put('shared_${bill.id}', bill);
    return bill;
  }

  Future<bool> toggleAnalytics(String id) async {
    final res = await _dio.patch('/billing/$id/analytics');
    return res.data['data']['includedInAnalytics'] as bool;
  }

  Future<Map<String, dynamic>> getStats() async {
    final res = await _dio.get('/billing/stats/summary');
    return res.data['data'];
  }

  Future<void> uploadAttachments(String billId, List<LocalAttachment> files) async {
    final svc = UploadService(_dio);
    await svc.uploadAttachments(endpoint: '/billing/$billId/attachments', files: files);
  }

  Future<void> deleteAttachment(String billId, String attachmentId) async {
    await _dio.delete('/billing/$billId/attachments/$attachmentId');
  }
}

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  return BillingRepository(
    ref.watch(dioProvider),
    Hive.box<BillModel>(AppConstants.billBox),
    ref.watch(isOnlineProvider),
  );
});

class BillsNotifier extends AsyncNotifier<List<BillModel>> {
  @override
  Future<List<BillModel>> build() async {
    return ref.watch(billingRepositoryProvider).getBills();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(billingRepositoryProvider).getBills());
  }

  Future<BillModel> create(Map<String, dynamic> data) async {
    final bill = await ref.read(billingRepositoryProvider).createBill(data);
    await refresh();
    return bill;
  }

  Future<void> uploadAttachments(String billId, List<LocalAttachment> files) async {
    await ref.read(billingRepositoryProvider).uploadAttachments(billId, files);
  }

  Future<void> markPaid(String id) async {
    await ref.read(billingRepositoryProvider).updateStatus(id, 'paid');
    await refresh();
  }

  Future<void> delete(String id) async {
    await ref.read(billingRepositoryProvider).deleteBill(id);
    await refresh();
  }
}

final billsNotifierProvider = AsyncNotifierProvider<BillsNotifier, List<BillModel>>(BillsNotifier.new);
final billDetailProvider = FutureProvider.family<BillModel?, String>((ref, id) async {
  return ref.watch(billingRepositoryProvider).getBill(id);
});

// ── Received Bills ────────────────────────────────────────────────────────────
class ReceivedBillsNotifier extends AsyncNotifier<List<BillModel>> {
  @override
  Future<List<BillModel>> build() => ref.watch(billingRepositoryProvider).getReceivedBills();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(billingRepositoryProvider).getReceivedBills());
  }

  Future<BillModel> importFromQR(String token) async {
    final bill = await ref.read(billingRepositoryProvider).importBillFromQR(token);
    await refresh();
    return bill;
  }

  Future<void> toggleAnalytics(String id) async {
    final included = await ref.read(billingRepositoryProvider).toggleAnalytics(id);
    // Update in-place
    state = state.whenData((bills) => bills.map((b) {
      if (b.id == id) b.includedInAnalytics = included;
      return b;
    }).toList());
  }
}

final receivedBillsNotifierProvider = AsyncNotifierProvider<ReceivedBillsNotifier, List<BillModel>>(ReceivedBillsNotifier.new);
