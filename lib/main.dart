import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/env_config.dart';
import 'core/theme/theme.dart';
import 'features/auth/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
    );
  } catch (e) {
    debugPrint("Peringatan Supabase: $e");
  }
  runApp(const Bean2CupApp());
}

class Bean2CupApp extends StatelessWidget {
  const Bean2CupApp({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = ThemeData(
      useMaterial3: true,
    ).textTheme;

    final materialTheme = MaterialTheme(textTheme);
    final lightTheme = materialTheme.light();

    return MaterialApp(
      title: 'Bean2Cup',
      themeMode: ThemeMode.light,
      theme: lightTheme.copyWith(
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: lightTheme.colorScheme.onSurface,
        ),
      ),
      debugShowCheckedModeBanner: false,
      home: const AuthGate(),
    );
  }
}