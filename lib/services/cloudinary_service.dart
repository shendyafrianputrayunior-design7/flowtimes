
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryUploadResult {
  final String publicId;
  final String secureUrl;
  final String format;

  const CloudinaryUploadResult({
    required this.publicId,
    required this.secureUrl,
    required this.format,
  });
}

class CloudinaryService {
  static const String cloudName = 'atcen2yy';
  static const String uploadPreset = 'elearn_profile';

  Future<CloudinaryUploadResult> uploadProfileImage(
      File imageFile,
      ) async {
    if (!await imageFile.exists()) {
      throw Exception('File gambar tidak ditemukan.');
    }

    final extension = imageFile.path.split('.').last.toLowerCase();

    const allowedExtensions = ['jpg', 'jpeg', 'png'];

    if (!allowedExtensions.contains(extension)) {
      throw Exception('Foto profil harus JPG, JPEG, atau PNG.');
    }

    final fileSize = await imageFile.length();

    if (fileSize > 5 * 1024 * 1024) {
      throw Exception('Ukuran foto profil maksimal 5 MB.');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final Map<String, dynamic> data =
    jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        data['error']?['message'] ?? 'Upload Cloudinary gagal.',
      );
    }

    return CloudinaryUploadResult(
      publicId: data['public_id'] as String,
      secureUrl: data['secure_url'] as String,
      format: data['format'] as String,
    );
  }
}
