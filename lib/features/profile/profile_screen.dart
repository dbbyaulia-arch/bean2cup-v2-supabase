import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import '../../core/utils/legal_dialog.dart';
import '../community/post_detail_screen.dart';
import '../recipe/brew_setup_screen.dart';
import '../recipe/create_recipe_screen.dart';

// UI/UX Profile mengikuti Material Design 3 (theme.dart):
// - Warna  : Theme.of(context).colorScheme (primary, onSurface, onSurfaceVariant, error, ...)
// - Teks   : Theme.of(context).textTheme (titleLarge, titleSmall, bodyMedium, bodySmall, labelSmall)
// - Tombol : FilledButton / OutlinedButton / TextButton sesuai fungsinya
// - Komponen glass (buildGlassCard) tetap memakai app_theme.dart

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _deleteAccountData(BuildContext context) async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Center(
        child: CircularProgressIndicator(
          color: Theme.of(dialogContext).colorScheme.primary,
        ),
      ),
    );

    try {
      await supabase.rpc('delete_user_account');
      await supabase.auth.signOut();
      if (!kIsWeb && Platform.isAndroid) {
        await GoogleSignIn().signOut();
      }

      if (context.mounted) Navigator.pop(context);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Akun dan seluruh data resep/diskusi Anda berhasil dihapus.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) Navigator.pop(context);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus data: $e')),
        );
      }
    }
  }

  void _showDeleteConfirmation(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: colors.error),
            const SizedBox(width: 12),
            Text(
              'Hapus Akun Permanen',
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus akun ini beserta seluruh data resep dan postingan diskusi Anda secara permanen?\n\nTindakan ini tidak bisa dibatalkan.',
          style: text.bodyMedium?.copyWith(
            height: 1.5,
            color: colors.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text(
              'Batal',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () {
              Navigator.pop(c);
              _deleteAccountData(context);
            },
            child: const Text(
              'Ya, Hapus Semua',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

    Future<void> _deleteRecipe(BuildContext context, String docId) async {
    try {
      await Supabase.instance.client
          .from('recipes')
          .delete()
          .eq('id', docId);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resep berhasil dihapus.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus resep: $e')),
        );
      }
    }
  }

  void _showDeleteRecipeConfirmation(
    BuildContext context,
    String docId,
    String title,
  ) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Hapus Resep?',
          style: text.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
        content: Text(
          'Resep "$title" akan dihapus permanen dan tidak bisa dikembalikan.',
          style: text.bodyMedium?.copyWith(
            height: 1.5,
            color: colors.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              _deleteRecipe(context, docId);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    final photoUrl = user?.userMetadata?['avatar_url']?.toString() ??
        user?.userMetadata?['picture']?.toString() ??
        '';
    final displayName = user?.userMetadata?['full_name']?.toString() ??
        user?.userMetadata?['name']?.toString() ??
        'Barista Baru';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'Profil Saya',
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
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
                      photoUrl,
                      width: 70,
                      height: 70,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                        width: 70,
                        height: 70,
                        color: colors.primaryContainer,
                        child: Icon(
                          Icons.person,
                          size: 35,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    displayName,
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: colors.onSurface,
                    ),
                  ),
                  Text(
                    user?.email ?? '',
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 32,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () =>
                              LegalDialogHelper.showLegalDialog(context, true),
                          icon: const Icon(Icons.privacy_tip_rounded, size: 14),
                          label: Text('Kebijakan', style: text.labelSmall),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 32,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.errorContainer,
                            foregroundColor: colors.onErrorContainer,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () async {
                            await supabase.auth.signOut();
                            if (!kIsWeb && Platform.isAndroid) {
                              await GoogleSignIn().signOut();
                            }
                          },
                          icon: const Icon(Icons.logout_rounded, size: 14),
                          label: Text(
                            'Keluar',
                            style: text.labelSmall?.copyWith(
                              color: colors.onErrorContainer,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: colors.error,
                    ),
                    onPressed: () => _showDeleteConfirmation(context),
                    icon: const Icon(Icons.delete_forever_rounded, size: 16),
                    label: Text(
                      'Hapus Akun Permanen',
                      style: text.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(4),
              // Gaya glass tetap dipertahankan (sesuai app_theme.dart)
              decoration: BoxDecoration(
                color: Colors.white.withAlpha((0.4 * 255).toInt()),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withAlpha((0.6 * 255).toInt()),
                ),
              ),
              child: TabBar(
                labelColor: colors.primary,
                unselectedLabelColor: colors.onSurfaceVariant,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  color: Colors.white.withAlpha((0.8 * 255).toInt()),
                  borderRadius: BorderRadius.circular(16),
                ),
                labelStyle: text.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                tabs: const [
                  Tab(
                    text: 'Resepku',
                    icon: Icon(Icons.menu_book_rounded, size: 16),
                  ),
                  Tab(
                    text: 'Disukai',
                    icon: Icon(Icons.favorite_rounded, size: 16),
                  ),
                  Tab(
                    text: 'Diskusi',
                    icon: Icon(Icons.chat_bubble_rounded, size: 16),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                children: [
                  StreamBuilder(
                    stream: supabase
                        .from('recipes')
                        .stream(primaryKey: ['id'])
                        .order('created_at', ascending: false),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: colors.primary,
                          ),
                        );
                      }
                      final docs = (snapshot.data ?? [])
                          .where((d) => d['creator_id'] == user?.id)
                          .toList();
                      return _buildRecipeList(context, docs, user?.id);
                    },
                  ),
                  StreamBuilder(
                    stream: supabase
                        .from('recipes')
                        .stream(primaryKey: ['id'])
                        .order('created_at', ascending: false),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: colors.primary,
                          ),
                        );
                      }
                      final docs = (snapshot.data ?? []).where((data) {
                        final likedBy =
                            data['liked_by'] is List ? data['liked_by'] : [];
                        return likedBy.contains(user?.id);
                      }).toList();
                      return _buildRecipeList(context, docs, user?.id);
                    },
                  ),
                  _buildMyDiscussionsTab(context, user?.id ?? ''),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildMyDiscussionsTab(BuildContext context, String currentUserId) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final supabase = Supabase.instance.client;

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            labelColor: colors.primary,
            unselectedLabelColor: colors.onSurfaceVariant,
            indicatorColor: colors.primary,
            tabs: const [
              Tab(text: 'Postingan Saya'),
              Tab(text: 'Komentar Saya'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                StreamBuilder(
                  stream: supabase
                      .from('community_posts')
                      .stream(primaryKey: ['id'])
                      .eq('author_id', currentUserId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(
                          color: colors.primary,
                        ),
                      );
                    }
                    final docs = snapshot.data ?? [];
                    return _buildMyPostList(context, docs);
                  },
                ),
                StreamBuilder(
                  stream: supabase
                      .from('community_replies')
                      .stream(primaryKey: ['id'])
                      .eq('author_id', currentUserId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(
                          color: colors.primary,
                        ),
                      );
                    }
                    final docs = snapshot.data ?? [];
                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          'Belum ada komentar Anda.',
                          style: text.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index];
                        final String replyId = data['id']?.toString() ?? '';
                        final String postId = data['post_id']?.toString() ?? '';

                        return buildGlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          radius: 16,
                          child: ListTile(
                            title: Text(
                              data['content']?.toString() ?? '',
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              'Di Post: "${data['post_title'] ?? 'Diskusi'}"\n${formatTimeAgo(data['created_at'])}',
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            trailing: IconButton(
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: colors.error,
                                size: 20,
                              ),
                              onPressed: () async {
                                await supabase
                                    .from('community_replies')
                                    .delete()
                                    .eq('id', replyId);
                                if (postId.isNotEmpty) {
                                  final postRow = await supabase
                                      .from('community_posts')
                                      .select('reply_count')
                                      .eq('id', postId)
                                      .maybeSingle();
                                  if (postRow != null) {
                                    final currentCount =
                                        (postRow['reply_count'] as int?) ?? 0;
                                    await supabase
                                        .from('community_posts')
                                        .update({
                                      'reply_count': currentCount > 0
                                          ? currentCount - 1
                                          : 0,
                                    }).eq('id', postId);
                                  }
                                }
                              },
                            ),
                            onTap: () async {
                              if (postId.isNotEmpty) {
                                final postDoc = await supabase
                                    .from('community_posts')
                                    .select()
                                    .eq('id', postId)
                                    .maybeSingle();
                                if (postDoc != null && context.mounted) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PostDetailScreen(
                                        postId: postId,
                                        postData: postDoc,
                                      ),
                                    ),
                                  );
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

  Widget _buildRecipeList(
    BuildContext context,
    List docs,
    String? currentUserId,
  ) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (docs.isEmpty) {
      return Center(
        child: Text(
          'Belum ada resep.',
          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 4, bottom: 200),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final data = docs[index];
        final isPublic = data['is_public'] ?? true;
        final docId = data['id']?.toString() ?? '';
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
                errorBuilder: (c, e, s) => Icon(
                  Icons.broken_image,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            title: Text(
              data['title']?.toString() ?? 'Tanpa Judul',
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              isPublic ? '🌍 Publik' : '🔒 Privat',
              style: text.labelSmall?.copyWith(
                color: isPublic ? colors.tertiary : colors.onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
            trailing: isOwner
                ? PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: colors.onSurfaceVariant,
                      size: 20,
                    ),
                    color: colors.surfaceContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    onSelected: (value) async {
                      if (value == 'edit') {
                        if (!context.mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CreateRecipeScreen(
                              recipeId: docId,
                              initialData: data,
                            ),
                          ),
                        );
                      } else if (value == 'toggle') {
                        await Supabase.instance.client
                            .from('recipes')
                            .update({'is_public': !isPublic})
                            .eq('id', docId);
                            
                      } else if (value == 'delete') {
                        _showDeleteRecipeConfirmation(
                          context,
                          docId,
                          data['title']?.toString() ?? 'Tanpa Judul',
                        );
                      }
                    },
                    itemBuilder: (BuildContext context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Ubah Resep'),
                      ),
                      const PopupMenuItem(
                        value: 'toggle',
                        child: Text('Ubah Privasi'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Hapus',
                          style: TextStyle(color: colors.error),
                        ),
                      )
                    ],
                  )
                : Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: colors.onSurfaceVariant,
                  ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BrewSetupScreen(recipeData: data),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMyPostList(
    BuildContext context,
    List docs,
  ) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (docs.isEmpty) {
      return Center(
        child: Text(
          'Belum ada postingan.',
          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 4, bottom: 200),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final data = docs[index];
        final postId = data['id']?.toString() ?? '';

        return buildGlassCard(
          margin: const EdgeInsets.only(bottom: 10),
          radius: 16,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            title: Text(
              data['content']?.toString() ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: colors.onSurface),
            ),
            subtitle: Text(
              '${data['reply_count'] ?? 0} balasan • ${formatTimeAgo(data['created_at'])}',
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            trailing: PopupMenuButton<String>(
              color: colors.surfaceContainer,
              icon: Icon(
                Icons.more_vert_rounded,
                size: 20,
                color: colors.onSurfaceVariant,
              ),
              onSelected: (value) async {
                if (value == 'delete') {
                  await Supabase.instance.client
                      .from('community_posts')
                      .delete()
                      .eq('id', postId);
                }
              },
              itemBuilder: (c) => [
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Hapus',
                    style: text.bodyMedium?.copyWith(color: colors.error),
                  ),
                )
              ],
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PostDetailScreen(
                  postId: postId,
                  postData: data,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}