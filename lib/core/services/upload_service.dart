import 'dart:io';
import 'package:dio/dio.dart';
import '../../shared/widgets/attachment_picker.dart';

class UploadService {
  final Dio _dio;
  UploadService(this._dio);

  /// Upload multiple local attachments to a resource endpoint.
  /// Returns the server's updated attachments list.
  Future<List<Map<String, dynamic>>> uploadAttachments({
    required String endpoint,        // e.g. '/billing/:id/attachments'
    required List<LocalAttachment> files,
  }) async {
    if (files.isEmpty) return [];

    final formData = FormData();
    for (final att in files) {
      formData.files.add(MapEntry(
        'files',
        await MultipartFile.fromFile(att.file.path, filename: att.name),
      ));
    }

    final res = await _dio.post(endpoint, data: formData);
    final data = res.data['data'];
    if (data is List) return data.cast<Map<String, dynamic>>();
    return [];
  }

  /// Delete a single uploaded attachment.
  Future<void> deleteAttachment(String endpoint) async {
    await _dio.delete(endpoint);
  }
}
