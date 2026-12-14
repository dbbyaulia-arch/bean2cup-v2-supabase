class EnvConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://qamjnxwayvtzrbkwrljs.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFhbWpueHdheXZ0enJia3dybGpzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTQ5OTU0OTUsImV4cCI6MjExMDU3MTQ5NX0.yNYTXU29fNMZD1i8PYrdmyGnFqKLK04Di_QnmxkSqYI',
  );

  static const String cloudinaryCloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'dblkosy7a',
  );

  static const String cloudinaryUploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'bean2cupp_preset',
  );

  /// Alamat web Bean2Cup untuk link "Bagikan" postingan komunitas,
  /// misalnya https://bean2cup.vercel.app. Boleh kosong: saat dijalankan
  /// di Chrome, link otomatis memakai alamat halaman yang sedang dibuka.
  static const String appBaseUrl = String.fromEnvironment(
    'APP_BASE_URL',
    defaultValue: '',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get isCloudinaryConfigured =>
      cloudinaryCloudName.isNotEmpty && cloudinaryUploadPreset.isNotEmpty;
}