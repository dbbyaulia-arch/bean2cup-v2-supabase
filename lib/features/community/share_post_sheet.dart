import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/env_config.dart';
import '../../core/theme/app_theme.dart';

/// Membuat link yang mengarah langsung ke satu postingan komunitas.
///
/// Urutan sumber alamat:
/// 1. APP_BASE_URL dari .env (alamat web Bean2Cup kalau sudah di-hosting).
/// 2. Kalau app dijalankan di web (Chrome), pakai alamat halaman saat ini.
/// Kalau dua-duanya tidak ada (misalnya di Android tanpa APP_BASE_URL),
/// hasilnya null.
String? buildPostShareLink(String postId) {
  if (postId.isEmpty) return null;

  String base = EnvConfig.appBaseUrl.trim();
  if (base.isEmpty && kIsWeb) {
    final current = Uri.base;
    base = '${current.origin}${current.path}';
  }
  if (base.isEmpty) return null;

  if (base.endsWith('/')) base = base.substring(0, base.length - 1);
  return '$base/?post=${Uri.encodeQueryComponent(postId)}';
}

Future<void> showSharePostSheet(
  BuildContext context, {
  required String postId,
  String? content,
}) {
  final link = buildPostShareLink(postId);
  final preview = (content ?? '').trim();

  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          decoration: BoxDecoration(
            color: colorLightPeach,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colorWarmGray.withAlpha((0.4 * 255).toInt()),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Bagikan Postingan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colorDarkBrown,
                ),
              ),
              if (preview.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: colorWarmGray),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha((0.7 * 255).toInt()),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.link_rounded,
                        size: 18, color: colorDarkBrown),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SelectableText(
                        link ??
                            'Link belum bisa dibuat. Isi APP_BASE_URL di file .env dengan alamat web Bean2Cup.',
                        style: TextStyle(
                          fontSize: 13,
                          color: link == null ? Colors.redAccent : colorDarkBrown,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorDarkBrown,
                    foregroundColor: colorLightPeach,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text(
                    'Salin Link',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: link == null
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: link));
                          if (sheetContext.mounted) {
                            Navigator.pop(sheetContext);
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Link postingan disalin.'),
                                behavior: SnackBarBehavior.floating,
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
