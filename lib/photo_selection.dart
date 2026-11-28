import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'records.dart';

Future<Uint8List?> pickLocalPhoto() async {
  final picks = await FilePicker.platform.pickFiles(type: FileType.image);
  if (picks == null) return null;
  final picked = picks.files.single;
  final path = picked.path;
  if (path == null) throw const FormatException('Фото недоступно.');
  final file = File(path);
  if (picked.size > photoLimit || await file.length() > photoLimit) {
    throw const FormatException('Максимальный размер фото — 15 МБ.');
  }
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty || bytes.length > photoLimit) {
    throw const FormatException('Не удалось прочитать фото.');
  }
  return bytes;
}
