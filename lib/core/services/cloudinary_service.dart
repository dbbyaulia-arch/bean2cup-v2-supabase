import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../config/env_config.dart';

String? lastCloudinaryError;

Future<String?> uploadMediaToCloudinary(XFile file) async {
  lastCloudinaryError = null;

  final cloudName = EnvConfig.cloudinaryCloudName.trim();
  final uploadPreset = EnvConfig.cloudinaryUploadPreset.trim();

  if (cloudName.isEmpty || uploadPreset.isEmpty) {
    lastCloudinaryError = 'Cloud Name atau Upload Preset kosong.';
    debugPrint('Error: $lastCloudinaryError');
    return null;
  }

  final uri = Uri.parse(
    'https://api.cloudinary.com/v1_1/$cloudName/auto/upload',
  );

  try {
    final bytes = await file.readAsBytes();
    final safeFileName = file.name.trim().isNotEmpty
        ? file.name.trim()
        : 'bean2cup_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: safeFileName,
        ),
      );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['secure_url']?.toString();
    } else {
      lastCloudinaryError =
          'HTTP ${response.statusCode}: ${response.body}';
      debugPrint('Cloudinary upload gagal ($lastCloudinaryError)');
      return null;
    }
  } catch (e) {
    lastCloudinaryError = e.toString();
    debugPrint('Exception saat upload ke Cloudinary: $e');
    return null;
  }
}