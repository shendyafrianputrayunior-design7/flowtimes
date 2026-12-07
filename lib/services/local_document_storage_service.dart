import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class LocalDocumentResult {
  final String id;
  final String name;
  final String path;
  final String mimeType;
  final int sizeBytes;

  const LocalDocumentResult({
    required this.id,
    required this.name,
    required this.path,
    required this.mimeType,
    required this.sizeBytes,
  });
}

class LocalDocumentStorageService {
  static const int maxFileSize = 15 * 1024 * 1024;

  static const List<String> allowedExtensions = [
    'pdf',
    'jpg',
    'jpeg',
    'png',
  ];

  final Uuid _uuid = const Uuid();

  Future<LocalDocumentResult?> pickAndSaveDocument() async {
    // Memilih dokumen dari perangkat.
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );

    // Pengguna membatalkan pemilihan.
    if (file == null) {
      return null;
    }

    // Memeriksa ekstensi file.
    final extension = p.extension(file.name).toLowerCase();

    if (!allowedExtensions.contains(
      extension.replaceFirst('.', ''),
    )) {
      throw Exception('Format file tidak didukung.');
    }

    // Memeriksa lokasi file.
    final sourcePath = file.path;

    if (sourcePath == null || sourcePath.isEmpty) {
      throw Exception('Lokasi file tidak ditemukan.');
    }

    final sourceFile = File(sourcePath);

    if (!await sourceFile.exists()) {
      throw Exception('File yang dipilih tidak ditemukan.');
    }

    // Memeriksa ukuran file.
    final sizeBytes = await sourceFile.length();

    if (sizeBytes <= 0) {
      throw Exception('Ukuran file tidak dapat dibaca.');
    }

    if (sizeBytes > maxFileSize) {
      throw Exception('Ukuran file maksimal 15 MB.');
    }

    // Memeriksa tipe MIME file.
    final mimeType = lookupMimeType(file.name);

    const allowedMimeTypes = [
      'application/pdf',
      'image/jpeg',
      'image/png',
    ];

    if (mimeType == null ||
        !allowedMimeTypes.contains(mimeType)) {
      throw Exception('Tipe dokumen tidak valid.');
    }

    // Mendapatkan direktori penyimpanan aplikasi.
    final appDirectory =
    await getApplicationDocumentsDirectory();

    final documentDirectory = Directory(
      p.join(appDirectory.path, 'medical_documents'),
    );

    if (!await documentDirectory.exists()) {
      await documentDirectory.create(recursive: true);
    }

    // Membuat ID unik untuk dokumen.
    final id = _uuid.v4();

    // Menentukan lokasi penyimpanan dokumen.
    final destinationPath = p.join(
      documentDirectory.path,
      '$id$extension',
    );

    // Menyalin dokumen ke penyimpanan aplikasi.
    final savedFile = await sourceFile.copy(destinationPath);

    // Mengembalikan informasi dokumen.
    return LocalDocumentResult(
      id: id,
      name: p.basename(file.name),
      path: savedFile.path,
      mimeType: mimeType,
      sizeBytes: await savedFile.length(),
    );
  }

  // Memeriksa apakah dokumen masih tersedia.
  Future<bool> fileExists(String path) async {
    return File(path).exists();
  }

  // Menghapus dokumen dari penyimpanan lokal.
  Future<void> deleteDocument(String path) async {
    final file = File(path);

    if (await file.exists()) {
      await file.delete();
    }
  }
}