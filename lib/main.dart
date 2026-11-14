import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Peringatan Firebase: $e");
  }
  runApp(const Bean2CupApp());
}

class Bean2CupApp extends StatelessWidget {
  const Bean2CupApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bean2Cup',
      theme: ThemeData(
        primaryColor: colorDarkBrown,
        scaffoldBackgroundColor: Colors.transparent,
        fontFamily: 'Sans',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: colorDarkBrown),
          titleTextStyle: TextStyle(
            color: colorDarkBrown,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: colorDarkBrown),
          bodyMedium: TextStyle(color: colorDarkBrown),
        ),
      ),
      debugShowCheckedModeBanner: false,
      home: const AuthGate(),
    );
  }
}