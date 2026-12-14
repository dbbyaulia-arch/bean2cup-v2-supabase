import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import '../home/home_screen.dart';
import '../explore/explore_screen.dart';
import '../wheel/interactive_wheel_screen.dart';
import '../community/community_screen.dart';
import '../community/post_detail_screen.dart';
import '../profile/profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  /// Supaya link ?post=... hanya dibuka sekali per sesi aplikasi.
  static bool _sharedLinkHandled = false;

  @override
  void initState() {
    super.initState();
    _checkTutorialStatus();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openSharedPost());
  }

  /// Kalau app dibuka dari link bagikan (contoh: .../?post=<id>),
  /// pindah ke tab Komunitas lalu buka detail postingan itu.
  Future<void> _openSharedPost() async {
    if (_sharedLinkHandled || !kIsWeb) return;
    final postId = Uri.base.queryParameters['post'];
    if (postId == null || postId.isEmpty) return;
    _sharedLinkHandled = true;

    try {
      final post = await Supabase.instance.client
          .from('community_posts')
          .select()
          .eq('id', postId)
          .maybeSingle();
      if (!mounted) return;
      if (post == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Postingan yang dibagikan sudah tidak tersedia.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      setState(() => _selectedIndex = 3);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PostDetailScreen(
            postId: postId,
            postData: Map<String, dynamic>.from(post),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Gagal membuka postingan dari link: $e');
    }
  }

  Future<void> _checkTutorialStatus() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user != null) {
      final data = await supabase
          .from('users')
          .select('has_seen_tutorial')
          .eq('user_id', user.id)
          .maybeSingle();
      if (data != null &&
          (data['has_seen_tutorial'] == false ||
              data['has_seen_tutorial'] == null)) {
        showTutorialNotifier.value = true;
      }
    }
  }

  Widget _buildPointer(String text, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Icon(icon, color: colorSoftPeach, size: 28),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> widgetOptions = [
      HomeScreen(onProfileTap: () => setState(() => _selectedIndex = 4)),
      const ExploreScreen(),
      const InteractiveWheelScreen(),
      const CommunityScreen(),
      const ProfileScreen(),
    ];

    return AppBackground(
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.transparent,
            extendBody: true,
            body: widgetOptions.elementAt(_selectedIndex),
            bottomNavigationBar: SafeArea(
              child: Container(
                margin: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: colorDarkBrown.withAlpha((0.15 * 255).toInt()),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha((0.6 * 255).toInt()),
                        border: Border.all(
                          color: Colors.white.withAlpha((0.8 * 255).toInt()),
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: BottomNavigationBar(
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        items: const [
                          BottomNavigationBarItem(
                            icon: Icon(Icons.home_rounded),
                            label: 'Home',
                          ),
                          BottomNavigationBarItem(
                            icon: Icon(Icons.explore_rounded),
                            label: 'Explore',
                          ),
                          BottomNavigationBarItem(
                            icon: Icon(Icons.pie_chart_rounded),
                            label: 'Wheel',
                          ),
                          BottomNavigationBarItem(
                            icon: Icon(Icons.forum_rounded),
                            label: 'Community',
                          ),
                          BottomNavigationBarItem(
                            icon: Icon(Icons.person_rounded),
                            label: 'Profile',
                          ),
                        ],
                        currentIndex: _selectedIndex,
                        selectedItemColor: colorDarkBrown,
                        unselectedItemColor:
                            colorWarmGray.withAlpha((0.6 * 255).toInt()),
                        type: BottomNavigationBarType.fixed,
                        showSelectedLabels: true,
                        showUnselectedLabels: false,
                        selectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                        onTap: (index) =>
                            setState(() => _selectedIndex = index),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: showTutorialNotifier,
            builder: (context, showTutorial, child) {
              if (!showTutorial) return const SizedBox.shrink();
              return Positioned.fill(
                child: Material(
                  color: Colors.black.withAlpha((0.65 * 255).toInt()),
                  type: MaterialType.transparency,
                  child: Stack(
                    children: [
                      GestureDetector(
                        onTap: () {},
                        child: Container(
                          color: Colors.black.withAlpha((0.65 * 255).toInt()),
                        ),
                      ),
                      const Positioned(
                        top: 100,
                        left: 24,
                        right: 24,
                        child: Text(
                          'Selamat Datang di Bean2Cup! ☕\n\nIkuti panduan singkat ini agar tidak tersesat saat menjelajahi fitur aplikasi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            height: 1.5,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 140,
                        right: 24,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: colorSoftPeach, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: colorSoftPeach
                                    .withAlpha((0.8 * 255).toInt()),
                                blurRadius: 20,
                                spreadRadius: 4,
                              )
                            ],
                          ),
                        ),
                      ),
                      const Positioned(
                        bottom: 210,
                        right: 24,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Tambah Resep\n& Postingan',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(
                              Icons.arrow_downward,
                              color: colorSoftPeach,
                              size: 36,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 20,
                        child: Container(
                          height: 64,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color:
                                  Colors.white.withAlpha((0.4 * 255).toInt()),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: List.generate(
                              5,
                              (index) => Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: colorSoftPeach,
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: colorSoftPeach
                                          .withAlpha((0.6 * 255).toInt()),
                                      blurRadius: 12,
                                      spreadRadius: 2,
                                    )
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 95,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _buildPointer('Beranda', Icons.arrow_downward),
                            _buildPointer('Eksplorasi', Icons.arrow_downward),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 15),
                              child: _buildPointer(
                                'Roda\nRasa',
                                Icons.arrow_downward,
                              ),
                            ),
                            _buildPointer('Komunitas', Icons.arrow_downward),
                            _buildPointer('Profil', Icons.arrow_downward),
                          ],
                        ),
                      ),
                      Positioned(
                        bottom: 290,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorSoftPeach,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 40,
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            onPressed: () async {
                              showTutorialNotifier.value = false;
                              final user = Supabase
                                  .instance.client.auth.currentUser;
                              if (user != null) {
                                await Supabase.instance.client
                                    .from('users')
                                    .upsert({
                                  'user_id': user.id,
                                  'email': user.email ?? '',
                                  'has_seen_tutorial': true,
                                });
                              }
                            },
                            child: const Text(
                              'Mulai Gunakan Aplikasi',
                              style: TextStyle(
                                color: colorDarkBrown,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              );
            },
          )
        ],
      ),
    );
  }
}