import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

class PickedPdfReport {
  const PickedPdfReport({
    required this.filename,
    required this.bytes,
  });

  final String filename;
  final Uint8List bytes;
}

/// Abstract PDF file picker enabling deterministic widget testing without OS file dialogs.
abstract class ReportFilePickerAdapter {
  Future<PickedPdfReport?> pickPdfFile();
}

class DeviceReportFilePickerAdapter implements ReportFilePickerAdapter {
  const DeviceReportFilePickerAdapter();

  @override
  Future<PickedPdfReport?> pickPdfFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final file = result.files.first;
    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null) return null;

    return PickedPdfReport(
      filename: file.name,
      bytes: bytes,
    );
  }
}
