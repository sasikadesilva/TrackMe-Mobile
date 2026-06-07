import 'package:dio/dio.dart';

class QRTokenResult {
  final String token;
  final DateTime expiresAt;
  final String type;

  QRTokenResult({required this.token, required this.expiresAt, required this.type});

  factory QRTokenResult.fromJson(Map<String, dynamic> json) => QRTokenResult(
    token: json['token'] ?? '',
    expiresAt: DateTime.parse(json['expiresAt']),
    type: json['type'] ?? '',
  );
}

class QRService {
  final Dio _dio;
  QRService(this._dio);

  Future<QRTokenResult> generateVehicleTransferQR(String vehicleId) async {
    final res = await _dio.post('/qr/vehicles/$vehicleId/transfer');
    return QRTokenResult.fromJson(res.data['data']);
  }

  Future<QRTokenResult> generateVehicleShareQR(String vehicleId) async {
    final res = await _dio.post('/qr/vehicles/$vehicleId/share');
    return QRTokenResult.fromJson(res.data['data']);
  }

  Future<QRTokenResult> generateBillQR(String billId) async {
    final res = await _dio.post('/qr/bills/$billId');
    return QRTokenResult.fromJson(res.data['data']);
  }

  Future<QRTokenResult> generateHarvestQR(String harvestId) async {
    final res = await _dio.post('/qr/harvests/$harvestId');
    return QRTokenResult.fromJson(res.data['data']);
  }

  Future<Map<String, dynamic>> getQRContent(String token) async {
    final res = await _dio.get('/qr/view/$token');
    return res.data['data'];
  }

  Future<Map<String, dynamic>> claimVehicle(String token) async {
    final res = await _dio.post('/qr/vehicles/claim', data: {'token': token});
    return res.data;
  }
}
