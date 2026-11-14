import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import '../../core/utils/legal_dialog.dart';
import '../community/post_detail_screen.dart';
import '../recipe/brew_setup_screen.dart';
import '../recipe/create_recipe_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _deleteAccountData(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final String uid = user.uid;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: colorDarkBrown),
      ),
    );

    try {
      final recipeSnapshot = await FirebaseFirestore.instance
          .collection('RECIPES')
          .where('creator_id', isEqualTo: uid)
          .get();

      for (var doc in recipeSnapshot.docs) {
        await doc.reference.delete();
      }

      final postSnapshot = await FirebaseFirestore.instance
          .collection('COMMUNITY_POSTS')
          .where('author_id', isEqualTo: uid)
          .get();

      for (var doc in postSnapshot.docs) {
        await doc.reference.delete();
      }

      final replySnapshot = await FirebaseFirestore.instance
          .collection('COMMUNITY_REPLIES')
          .where('author_id', isEqualTo: uid)
          .get();

      for (var doc in replySnapshot.docs) {
        await doc.reference.delete();
      }

      await FirebaseFirestore.instance.collection('USERS').doc(uid).delete();
      await user.delete();

      if (context.mounted) Navigator.pop(context);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Akun dan seluruh data resep/diskusi Anda berhasil dihapus.')),
        );
      }
    } catch (e) {
      if (context.mounted) Navigator.pop(context);

      String errorMessage = e.toString();
      if (errorMessage.contains('requires-recent-login')) {
        errorMessage = 'Sesi keamanan berakhir. Silakan keluar akun dan log in kembali sebelum melakukan hapus akun.';
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus data: $errorMessage')),
        );
      }
    }
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: colorLightPeach,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            SizedBox(width: 12),
            Text('Hapus Akun Permanen', style: TextStyle(fontWeight: FontWeight.bold, color: colorDarkBrown, fontSize: 16)),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin menghapus akun ini beserta seluruh data resep dan postingan diskusi Anda secara permanen?\n\nTindakan ini tidak bisa dibatalkan.',
          style: TextStyle(height: 1.5, color: colorDarkBrown, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Batal', style: TextStyle(color: colorWarmGray, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
            onPressed: () {
              Navigator.pop(c);
              _deleteAccountData(context);
            },
            child: const Text('Ya, Hapus Semua', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Profil Saya', style: TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
        ),
        body: Column(
          children: [
            buildGlassCard(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(20.0),
              radius: 24,
              child: Column(
                children: [
                  ClipOval(
                    child: Image.network(
                      user?.photoURL ?? '',
                      width: 70,
                      height: 70,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                        width: 70,
                        height: 70,
                        color: Colors.white.withAlpha((0.5 * 255).toInt()),
                        child: const Icon(Icons.person, size: 35, color: colorDarkBrown),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(user?.displayName ?? 'Barista Baru', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: colorDarkBrown)),
                  Text(user?.email ?? '', style: const TextStyle(color: colorWarmGray, fontSize: 12)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 100,
                        height: 32,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colorDarkBrown,
                            side: const BorderSide(color: colorDarkBrown),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () => LegalDialogHelper.showLegalDialog(context, true),
                          icon: const Icon(Icons.privacy_tip_rounded, size: 14),
                          label: const Text('Kebijakan', style: TextStyle(fontSize: 11)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 32,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade400,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                            if (!kIsWeb && Platform.isAndroid) await GoogleSignIn().signOut();
                          },
                          icon: const Icon(Icons.logout_rounded, size: 14),
                          label: const Text('Keluar', style: TextStyle(fontSize: 11)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
                    onPressed: () => _showDeleteConfirmation(context),
                    icon: const Icon(Icons.delete_forever_rounded, size: 16),
                    label: const Text('Hapus Akun Permanen', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha((0.4 * 255).toInt()),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withAlpha((0.6 * 255).toInt())),
              ),
              child: TabBar(
                labelColor: colorDarkBrown,
                unselectedLabelColor: colorWarmGray,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  color: Colors.white.withAlpha((0.8 * 255).toInt()),
                  borderRadius: BorderRadius.circular(16),
                ),
                labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                tabs: const [
                  Tab(text: 'Resepku', icon: Icon(Icons.menu_book_rounded, size: 16)),
                  Tab(text: 'Disukai', icon: Icon(Icons.favorite_rounded, size: 16)),
                  Tab(text: 'Diskusi', icon: Icon(Icons.chat_bubble_rounded, size: 16)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('RECIPES').orderBy('created_at', descending: true).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: colorDarkBrown));
                      }
                      final docs = snapshot.data?.docs.where((d) => (d.data() as Map<String, dynamic>)['creator_id'] == user?.uid).toList() ?? [];
                      return _buildRecipeList(context, docs, user?.uid);
                    },
                  ),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('RECIPES').orderBy('created_at', descending: true).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: colorDarkBrown));
                      }
                      final docs = snapshot.data?.docs.where((d) {
                            final data = d.data() as Map<String, dynamic>? ?? {};
                            final likedBy = data['liked_by'] is List ? data['liked_by'] : [];
                            return likedBy.contains(user?.uid);
                          }).toList() ??
                          [];
                      return _buildRecipeList(context, docs, user?.uid);
                    },
                  ),
                  _buildMyDiscussionsTab(user?.uid ?? ''),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildMyDiscussionsTab(String currentUserId) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            labelColor: colorDarkBrown,
            unselectedLabelColor: colorWarmGray,
            indicatorColor: colorDarkBrown,
            tabs: [
              Tab(text: 'Postingan Saya'),
              Tab(text: 'Komentar Saya'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('COMMUNITY_POSTS').where('author_id', isEqualTo: currentUserId).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: colorDarkBrown));
                    }
                    final docs = snapshot.data?.docs ?? [];
                    return _buildMyPostList(context, docs);
                  },
                ),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('COMMUNITY_REPLIES').where('author_id', isEqualTo: currentUserId).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: colorDarkBrown));
                    }
                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Center(child: Text('Belum ada komentar Anda.', style: TextStyle(color: colorWarmGray, fontSize: 13)));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final String postId = data['post_id'] ?? '';

                        return buildGlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          radius: 16,
                          child: ListTile(
                            title: Text(data['content'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: colorDarkBrown)),
                            subtitle: Text('Di Post: "${data['post_title'] ?? 'Diskusi'}"\n${formatTimeAgo(data['created_at'])}', style: const TextStyle(fontSize: 11, color: colorWarmGray)),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                              onPressed: () async {
                                await doc.reference.delete();
                                if (postId.isNotEmpty) {
                                  await FirebaseFirestore.instance.collection('COMMUNITY_POSTS').doc(postId).update({'reply_count': FieldValue.increment(-1)});
                                }
                              },
                            ),
                            onTap: () async {
                              if (postId.isNotEmpty) {
                                final postDoc = await FirebaseFirestore.instance.collection('COMMUNITY_POSTS').doc(postId).get();
                                if (postDoc.exists && context.mounted) {
                                  Navigator.push(context, MaterialPageRoute(builder: (context) => PostDetailScreen(postId: postId, postData: postDoc.data()!)));
                                }
                              }
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildRecipeList(BuildContext context, List<QueryDocumentSnapshot> docs, String? currentUserId) {
    if (docs.isEmpty) {
      return const Center(child: Text('Belum ada resep.', style: TextStyle(color: colorWarmGray, fontSize: 13)));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 4, bottom: 200),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final doc = docs[index];
        final data = doc.data() as Map<String, dynamic>? ?? {};
        final isPublic = data['is_public'] ?? true;
        final docId = doc.id;
        final isOwner = data['creator_id'] == currentUserId;

        return buildGlassCard(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(6),
          radius: 16,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                data['thumbnail']?.toString() ?? '',
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => const Icon(Icons.broken_image),
              ),
            ),
            title: Text(
              data['title']?.toString() ?? 'Tanpa Judul',
              style: const TextStyle(fontWeight: FontWeight.bold, color: colorDarkBrown, fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              isPublic ? '🌍 Publik' : '🔒 Privat',
              style: TextStyle(color: isPublic ? Colors.green.shade700 : colorSoftPeach, fontWeight: FontWeight.bold, fontSize: 11),
            ),
            trailing: isOwner
                ? PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, color: colorDarkBrown, size: 20),
                    color: colorLightPeach,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    onSelected: (value) async {
                      if (value == 'edit') {
                        if (!context.mounted) return;
                        Navigator.push(context, MaterialPageRoute(builder: (context) => CreateRecipeScreen(recipeId: docId, initialData: data)));
                      } else if (value == 'toggle') {
                        FirebaseFirestore.instance.collection('RECIPES').doc(docId).update({'is_public': !isPublic});
                      } else if (value == 'delete') {
                        FirebaseFirestore.instance.collection('RECIPES').doc(docId).delete();
                      }
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                      const PopupMenuItem(value: 'edit', child: Text('Ubah Resep')),
                      const PopupMenuItem(value: 'toggle', child: Text('Ubah Privasi')),
                      const PopupMenuItem(value: 'delete', child: Text('Hapus', style: TextStyle(color: Colors.red)))
                    ],
                  )
                : const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: colorDarkBrown),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => BrewSetupScreen(recipeData: data))),
          ),
        );
      },
    );
  }

  Widget _buildMyPostList(BuildContext context, List<QueryDocumentSnapshot> docs) {
    if (docs.isEmpty) {
      return const Center(child: Text('Belum ada postingan.', style: TextStyle(color: colorWarmGray, fontSize: 13)));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 4, bottom: 200),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final doc = docs[index];
        final data = doc.data() as Map<String, dynamic>? ?? {};

        return buildGlassCard(
          margin: const EdgeInsets.only(bottom: 10),
          radius: 16,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            title: Text(
              data['content']?.toString() ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: colorDarkBrown),
            ),
            subtitle: Text(
              '${data['reply_count'] ?? 0} balasan • ${formatTimeAgo(data['created_at'])}',
              style: const TextStyle(fontSize: 11, color: colorWarmGray),
            ),
            trailing: PopupMenuButton<String>(
              color: colorLightPeach,
              icon: const Icon(Icons.more_vert_rounded, size: 20),
              onSelected: (value) {
                if (value == 'delete') {
                  FirebaseFirestore.instance.collection('COMMUNITY_POSTS').doc(doc.id).delete();
                }
              },
              itemBuilder: (c) => [
                const PopupMenuItem(value: 'delete', child: Text('Hapus', style: TextStyle(color: Colors.red, fontSize: 13)))
              ],
            ),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => PostDetailScreen(postId: doc.id, postData: data))),
          ),
        );
      },
    );
  }
}