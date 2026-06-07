import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import '../../core/theme/app_theme.dart';

/// Represents a file selected locally (not yet uploaded)
class LocalAttachment {
  final File file;
  final String name;
  final String mimetype;

  const LocalAttachment({required this.file, required this.name, required this.mimetype});
}

/// Represents an already-uploaded attachment from the server
class UploadedAttachment {
  final String id;
  final String url;
  final String originalName;
  final String mimetype;

  const UploadedAttachment({required this.id, required this.url, required this.originalName, required this.mimetype});
}

class AttachmentPicker extends StatefulWidget {
  /// Already-saved attachments (from server)
  final List<UploadedAttachment> uploaded;

  /// Callback when new local files are selected
  final ValueChanged<List<LocalAttachment>> onLocalAdded;

  /// Callback when an uploaded attachment should be deleted
  final ValueChanged<String> onUploadedDeleted;

  /// Max total files
  final int maxFiles;

  const AttachmentPicker({
    super.key,
    this.uploaded = const [],
    required this.onLocalAdded,
    required this.onUploadedDeleted,
    this.maxFiles = 5,
  });

  @override
  State<AttachmentPicker> createState() => _AttachmentPickerState();
}

class _AttachmentPickerState extends State<AttachmentPicker> {
  final List<LocalAttachment> _local = [];
  final _picker = ImagePicker();

  bool get _canAdd => (_local.length + widget.uploaded.length) < widget.maxFiles;

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;
    final file = File(picked.path);
    final attachment = LocalAttachment(
      file: file,
      name: p.basename(picked.path),
      mimetype: _mimeFromPath(picked.path),
    );
    setState(() => _local.add(attachment));
    widget.onLocalAdded(List.unmodifiable(_local));
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    if (result == null || result.files.isEmpty) return;
    final pf = result.files.first;
    if (pf.path == null) return;
    final attachment = LocalAttachment(
      file: File(pf.path!),
      name: pf.name,
      mimetype: _mimeFromPath(pf.name),
    );
    setState(() => _local.add(attachment));
    widget.onLocalAdded(List.unmodifiable(_local));
  }

  void _removeLocal(int index) {
    setState(() => _local.removeAt(index));
    widget.onLocalAdded(List.unmodifiable(_local));
  }

  String _mimeFromPath(String path) {
    final ext = p.extension(path).toLowerCase().replaceFirst('.', '');
    const map = {
      'jpg': 'image/jpeg', 'jpeg': 'image/jpeg',
      'png': 'image/png', 'webp': 'image/webp',
      'pdf': 'application/pdf',
    };
    return map[ext] ?? 'application/octet-stream';
  }

  bool _isPdf(String mime) => mime == 'application/pdf';

  void _showPickerSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            _SheetTile(icon: Icons.camera_alt_outlined, label: 'Take Photo', onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); }),
            _SheetTile(icon: Icons.photo_library_outlined, label: 'Choose from Gallery', onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); }),
            _SheetTile(icon: Icons.attach_file_rounded, label: 'Pick File (PDF/Image)', onTap: () { Navigator.pop(context); _pickFile(); }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.uploaded.length + _local.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Attachments', style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            const SizedBox(width: 6),
            Text('($total/${widget.maxFiles})', style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.textHint)),
          ],
        ),
        const SizedBox(height: 10),

        // Existing uploaded attachments
        ...widget.uploaded.map((att) => _AttachmentTile(
          icon: _isPdf(att.mimetype) ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
          iconColor: _isPdf(att.mimetype) ? AppColors.error : AppColors.primary,
          label: att.originalName,
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
            onPressed: () => widget.onUploadedDeleted(att.id),
          ),
        )),

        // Locally selected (pending upload)
        ..._local.asMap().entries.map((e) => _AttachmentTile(
          icon: _isPdf(e.value.mimetype) ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
          iconColor: _isPdf(e.value.mimetype) ? AppColors.error : AppColors.agriColor,
          label: e.value.name,
          subtitle: 'Pending upload',
          trailing: IconButton(
            icon: const Icon(Icons.close, size: 18, color: AppColors.textHint),
            onPressed: () => _removeLocal(e.key),
          ),
        )),

        // Add button
        if (_canAdd)
          GestureDetector(
            onTap: _showPickerSheet,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border, style: BorderStyle.solid),
                borderRadius: BorderRadius.circular(10),
                color: AppColors.surface,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_circle_outline, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text('Add Photo / File', style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String? subtitle;
  final Widget trailing;

  const _AttachmentTile({required this.icon, required this.iconColor, required this.label, this.subtitle, required this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(subtitle!, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.textHint)),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}

class _SheetTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SheetTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 14, fontWeight: FontWeight.w500)),
      onTap: onTap,
    );
  }
}
