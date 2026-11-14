import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../config/env_config.dart';

Future<String?> uploadMediaToCloudinary(XFile file) async {
  if (!EnvConfig.isCloudinaryConfigured) {
    debugPrint(
      'Error: Konfigurasi Cloudinary kosong. '
      'Pastikan menjalankan aplikasi dengan --dart-define-from-file=.env',
    );
    return null;
  }

  final uri = Uri.parse(
    'https://api.cloudinary.com/v1_1/${EnvConfig.cloudinaryCloudName}/auto/upload',
  );

  try {
    final bytes = await file.readAsBytes();
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = EnvConfig.cloudinaryUploadPreset
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: file.name,
        ),
      );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['secure_url']?.toString();
    } else {
      debugPrint('Cloudinary upload gagal (${response.statusCode}): ${response.body}');
      return null;
    }
  } catch (e) {
    debugPrint('Exception saat upload ke Cloudinary: $e');
    return null;
  }
}