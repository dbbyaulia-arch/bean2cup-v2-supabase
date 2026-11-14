import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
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

  Future<void> _submitEmailAuth() async {
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Harap setujui Syarat & Ketentuan terlebih dahulu.")));
      return;
    }
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Email dan Password tidak boleh kosong.")));
      return;
    }
    setState(() => _isLoading = true);

    try {
      if (_isLoginMode) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      } else {
        UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
        final User? user = userCredential.user;
        if (user != null) {
          await user.updateDisplayName("Home Brewer");
          await FirebaseFirestore.instance.collection('USERS').doc(user.uid).set({
            'user_id': user.uid,
            'email': user.email ?? '',
            'nama': 'Home Brewer',
            'has_seen_tutorial': false,
            'created_at': FieldValue.serverTimestamp()
          });
        }
      }
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loginDenganGoogle() async {
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Harap setujui Syarat & Ketentuan terlebih dahulu.")));
      return;
    }
    setState(() => _isLoading = true);

    try {
      UserCredential? userCredential;
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        userCredential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else if (Platform.isAndroid) {
        final GoogleSignIn googleSignIn = GoogleSignIn();
        GoogleSignInAccount? googleUser = await googleSignIn.signInSilently();
        googleUser ??= await googleSignIn.signIn();

        if (googleUser == null) {
          if (mounted) setState(() => _isLoading = false);
          return;
        }
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final AuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      }

      final User? user = userCredential?.user;
      if (user != null) {
        final doc = await FirebaseFirestore.instance.collection('USERS').doc(user.uid).get();
        if (!doc.exists) {
          await FirebaseFirestore.instance.collection('USERS').doc(user.uid).set({
            'user_id': user.uid,
            'email': user.email ?? '',
            'nama': user.displayName ?? 'Home Brewer',
            'has_seen_tutorial': false,
            'created_at': FieldValue.serverTimestamp()
          });
        }
        if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal login: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(leading: const BackButton(color: colorDarkBrown)),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isLoginMode ? 'Welcome Back!' : 'Join the Club',
                  style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: colorDarkBrown, letterSpacing: -0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  _isLoginMode ? 'Log in to share your daily brews.' : 'Sign up to discover amazing recipes.',
                  style: const TextStyle(fontSize: 15, color: colorWarmGray),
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
                              activeColor: colorDarkBrown,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                              onChanged: (v) => setState(() => _agreed = v ?? false),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Wrap(
                              children: [
                                const Text('I agree to the ', style: TextStyle(fontSize: 13, color: colorDarkBrown)),
                                GestureDetector(
                                  onTap: () => LegalDialogHelper.showLegalDialog(context, false),
                                  child: const Text('Terms & Conditions', style: TextStyle(color: colorDarkBrown, fontWeight: FontWeight.bold, fontSize: 13)),
                                ),
                                const Text(' and ', style: TextStyle(fontSize: 13, color: colorDarkBrown)),
                                GestureDetector(
                                  onTap: () => LegalDialogHelper.showLegalDialog(context, true),
                                  child: const Text('Privacy Policy', style: TextStyle(color: colorDarkBrown, fontWeight: FontWeight.bold, fontSize: 13)),
                                )
                              ],
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 28),
                      _isLoading
                          ? const CircularProgressIndicator(color: colorDarkBrown)
                          : Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: colorDarkBrown,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                    ),
                                    onPressed: _submitEmailAuth,
                                    child: Text(
                                      _isLoginMode ? 'Log In' : 'Sign Up',
                                      style: const TextStyle(color: colorLightPeach, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(child: Divider(color: colorWarmGray.withAlpha((0.3 * 255).toInt()))),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 12.0),
                                      child: Text("OR", style: TextStyle(color: colorWarmGray, fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                    Expanded(child: Divider(color: colorWarmGray.withAlpha((0.3 * 255).toInt()))),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: Colors.white.withAlpha((0.4 * 255).toInt()),
                                      side: const BorderSide(color: Colors.white, width: 1.5),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                    ),
                                    onPressed: _loginDenganGoogle,
                                    icon: const Icon(Icons.g_mobiledata, size: 32, color: colorDarkBrown),
                                    label: const Text('Continue with Google', style: TextStyle(color: colorDarkBrown, fontWeight: FontWeight.bold, fontSize: 15)),
                                  ),
                                )
                              ],
                            )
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
                    child: Text(
                      _isLoginMode ? 'New here? Create an account' : 'Already have an account? Log in',
                      style: const TextStyle(color: colorDarkBrown, fontWeight: FontWeight.bold),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}