import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class LegalDialogHelper {
  static void showLegalDialog(BuildContext context, bool isPrivacy) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colorLightPeach.withAlpha((0.95 * 255).toInt()),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: Colors.white.withAlpha((0.8 * 255).toInt())),
        ),
        title: Row(
          children: [
            Icon(isPrivacy ? Icons.privacy_tip : Icons.gavel, color: colorDarkBrown),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isPrivacy ? 'Kebijakan Privasi' : 'Syarat & Ketentuan',
                style: const TextStyle(color: colorDarkBrown, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            )
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(
              isPrivacy
                  ? "KEBIJAKAN PRIVASI BEAN2CUP\n\n"
                      "1. Pengumpulan Data Pribadi\nKami hanya mengumpulkan data dasar (Nama, Email, Profil Foto) melalui otentikasi Google/Firebase saat mendaftar.\n\n"
                      "2. Tujuan Penggunaan Data\nData digunakan secara eksklusif untuk mempersonalisasi profil Anda, menyimpan resep Anda (UGC), serta eksplorasi belajar menyeduh.\n\n"
                      "3. Layanan Pihak Ketiga\nKami menggunakan Cloudinary untuk penyimpanan gambar resep, dan Firebase untuk database.\n\n"
                      "4. Keamanan & Penghapusan Data\nYa, Anda dapat menghapus postingan, resep, atau meminta penghapusan akun kapan saja."
                  : "SYARAT & KETENTUAN BEAN2CUP\n\n"
                      "1. Penggunaan Layanan\nDengan menggunakan aplikasi ini, Anda setuju untuk berinteraksi secara sopan di ruang komunitas.\n\n"
                      "2. Bebas Akses Fitur Kreator\nSeluruh pengguna memiliki hak akses tanpa batas (unlimited) untuk membuat katalog resep, mengunggah media foto, hingga menyematkan video panduan.\n\n"
                      "3. Penyangkalan (Disclaimer)\nBean2Cup tidak bertanggung jawab atas kerugian materiil atau kerusakan alat yang terjadi akibat mencoba resep di aplikasi ini.",
              style: const TextStyle(height: 1.6, color: colorDarkBrown, fontSize: 13),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              backgroundColor: colorSoftPeach,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Saya Mengerti', style: TextStyle(color: colorDarkBrown, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }
}