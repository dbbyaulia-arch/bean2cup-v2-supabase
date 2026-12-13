import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/legal_dialog.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _isLoading = false;
  bool _agreed = false;
  bool _isLoginMode = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

 
Future<void> _submitEmailAuth() async {
  if (!_agreed) {
    _showMessage('Harap setujui Syarat & Ketentuan terlebih dahulu.');
    return;
  }

  final email = _emailCtrl.text.trim();
  final password = _passCtrl.text.trim();

  if (email.isEmpty || password.isEmpty) {
    _showMessage('Email dan Password tidak boleh kosong.');
    return;
  }

  setState(() => _isLoading = true);

  try {
    final supabase = Supabase.instance.client;

    if (_isLoginMode) {
      // LOGIN EMAIL
      await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } else {
      // SIGN UP EMAIL
      final res = await supabase.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': 'Home Brewer'},
      );

      final user = res.user;

      if (user == null) {
        throw Exception('Registrasi gagal. User tidak ditemukan.');
      }

      // PENTING: Periksa session sebelum INSERT.
      if (res.session == null) {
        if (!mounted) return;

        _showMessage(
          'Registrasi berhasil! Silakan cek email untuk verifikasi akun.',
        );

        setState(() => _isLoginMode = true);
        return;
      }

      // Simpan data pengguna setelah session tersedia.
      await supabase.from('users').upsert({
        'user_id': user.id,
        'email': user.email ?? email,
        'nama': 'Home Brewer',
        'has_seen_tutorial': false,
      });
    }

    if (mounted) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  } catch (e) {
    _showMessage('Gagal: $e');
  } finally {
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
}


    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Email dan Password tidak boleh kosong.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;

      if (_isLoginMode) {
        await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
      } else {
        final res = await supabase.auth.signUp(
          email: email,
          password: password,
          data: {'full_name': 'Home Brewer'},
        );

        final user = res.user;
        if (user != null) {
          await supabase.from('users').upsert({
            'user_id': user.id,
            'email': user.email ?? email,
            'nama': 'Home Brewer',
            'has_seen_tutorial': false,
          });
        }

        if (res.session == null) {
          if (!mounted) return;

          _showMessage(
            'Registrasi berhasil! Silakan cek email untuk verifikasi '
            'atau masuk ke akun Anda.',
          );
          setState(() => _isLoginMode = true);
          return;
        }
      }

      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      _showMessage('Gagal: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loginDenganGoogle() async {
    if (!_agreed) {
      _showMessage('Harap setujui Syarat & Ketentuan terlebih dahulu.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;

      if (kIsWeb) {
        await supabase.auth.signInWithOAuth(OAuthProvider.google);
        return;
      }

      if (Platform.isAndroid || Platform.isIOS) {
        final googleSignIn = GoogleSignIn();
        var googleUser = await googleSignIn.signInSilently();
        googleUser ??= await googleSignIn.signIn();

        if (googleUser == null) return;

        final googleAuth = await googleUser.authentication;
        final idToken = googleAuth.idToken;

        if (idToken == null) {
          throw 'ID Token Google tidak ditemukan.';
        }

        final res = await supabase.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
          accessToken: googleAuth.accessToken,
        );

        final user = res.user;
        if (user == null) return;

        final existingUser = await supabase
            .from('users')
            .select('user_id')
            .eq('user_id', user.id)
            .maybeSingle();

        if (existingUser == null) {
          await supabase.from('users').insert({
            'user_id': user.id,
            'email': user.email ?? googleUser.email,
            'nama': googleUser.displayName ??
                user.userMetadata?['full_name'] ??
                'Home Brewer',
            'has_seen_tutorial': false,
          });
        }

        if (mounted) {
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      }
    } catch (e) {
      _showMessage('Gagal login: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final agreementStyle = TextStyle(
      fontSize: 13,
      color: colors.onSurface,
    );

    final linkStyle = agreementStyle.copyWith(
      color: colors.primary,
      fontWeight: FontWeight.bold,
    );

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: BackButton(color: colors.onSurface),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isLoginMode ? 'Welcome Back!' : 'Join the Club',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isLoginMode
                      ? 'Log in to share your daily brews.'
                      : 'Sign up to discover amazing recipes.',
                  style: TextStyle(
                    fontSize: 15,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 32),
                buildGlassCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      buildGlassTextField(
                        controller: _emailCtrl,
                        hint: 'Email Address',
                        icon: Icons.alternate_email,
                        type: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 16),
                      buildGlassTextField(
                        controller: _passCtrl,
                        hint: 'Password',
                        icon: Icons.lock_outline,
                        isPassword: true,
                      ),
                      const SizedBox(height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 24,
                            width: 24,
                            child: Checkbox(
                              value: _agreed,
                              activeColor: colors.primary,
                              checkColor: colors.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              onChanged: (value) {
                                setState(() => _agreed = value ?? false);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Wrap(
                              children: [
                                Text('I agree to the ', style: agreementStyle),
                                GestureDetector(
                                  onTap: () =>
                                      LegalDialogHelper.showLegalDialog(
                                    context,
                                    false,
                                  ),
                                  child: Text(
                                    'Terms & Conditions',
                                    style: linkStyle,
                                  ),
                                ),
                                Text(' and ', style: agreementStyle),
                                GestureDetector(
                                  onTap: () =>
                                      LegalDialogHelper.showLegalDialog(
                                    context,
                                    true,
                                  ),
                                  child: Text(
                                    'Privacy Policy',
                                    style: linkStyle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      if (_isLoading)
                        CircularProgressIndicator(color: colors.primary)
                      else ...[
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _submitEmailAuth,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.primary,
                              foregroundColor: colors.onPrimary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: Text(
                              _isLoginMode ? 'Log In' : 'Sign Up',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Divider(color: colors.outlineVariant),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                'OR',
                                style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(color: colors.outlineVariant),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: OutlinedButton.icon(
                            onPressed: _loginDenganGoogle,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: colors.surface,
                              foregroundColor: colors.primary,
                              side: BorderSide(color: colors.outline),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            icon: const Icon(Icons.g_mobiledata, size: 32),
                            label: const Text(
                              'Continue with Google',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: TextButton(
                    onPressed: () {
                      setState(() {
                        _isLoginMode = !_isLoginMode;
                        _emailCtrl.clear();
                        _passCtrl.clear();
                      });
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: colors.primary,
                    ),
                    child: Text(
                      _isLoginMode
                          ? 'New here? Create an account'
                          : 'Already have an account? Log in',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
