import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import 'package:bean2cup/features/community/post_detail_screen.dart';
import 'package:bean2cup/features/recipe/brew_setup_screen.dart';
import 'package:bean2cup/features/recipe/create_recipe_screen.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onProfileTap;
  const HomeScreen({super.key, this.onProfileTap});

  void _showNotificationCenter(BuildContext context, String currentUserId) {
    final supabase = Supabase.instance.client;

    showModalBottomSheet(
      context: context,
      backgroundColor: colorLightPeach.withAlpha((0.98 * 255).toInt()),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return Column(
          children: [
            const SizedBox(height: 16),
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: colorWarmGray.withAlpha((0.4 * 255).toInt()),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                'Notifikasi Komunitas 💬',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colorDarkBrown,
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List>(
                stream: supabase
                    .from('notifications')
                    .stream(primaryKey: ['id'])
                    .eq('target_id', currentUserId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: colorDarkBrown),
                    );
                  }
                  final docs = snapshot.data ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'Belum ada notifikasi baru.',
                        style: TextStyle(color: colorWarmGray, fontSize: 13),
                      ),
                    );
                  }

                  final sortedDocs = List.from(docs);
                  sortedDocs.sort((a, b) {
                    final aTime = DateTime.tryParse(
                      a['created_at']?.toString() ?? '',
                    );
                    final bTime = DateTime.tryParse(
                      b['created_at']?.toString() ?? '',
                    );
                    if (aTime == null || bTime == null) return 0;
                    return bTime.compareTo(aTime);
                  });

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: sortedDocs.length,
                    itemBuilder: (context, index) {
                      final data = sortedDocs[index];
                      final String notifId = data['id']?.toString() ?? '';
                      final bool isRead = data['is_read'] ?? false;
                      final String associatedPostId =
                          data['post_id']?.toString() ?? '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isRead
                              ? Colors.white.withAlpha((0.4 * 255).toInt())
                              : Colors.white.withAlpha((0.8 * 255).toInt()),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isRead
                                ? Colors.transparent
                                : colorSoftPeach.withAlpha((0.5 * 255).toInt()),
                            width: 1,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: isRead
                                ? colorWarmGray.withAlpha((0.1 * 255).toInt())
                                : colorSoftPeach.withAlpha((0.2 * 255).toInt()),
                            child: Icon(
                              Icons.forum_rounded,
                              color: isRead ? colorWarmGray : colorDarkBrown,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            data['title']?.toString() ?? 'Balasan Baru',
                            style: TextStyle(
                              fontWeight:
                                  isRead ? FontWeight.w500 : FontWeight.bold,
                              fontSize: 13,
                              color: colorDarkBrown,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              data['message']?.toString() ?? '',
                              style: TextStyle(
                                fontSize: 12,
                                color: isRead ? colorWarmGray : colorDarkBrown,
                              ),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!isRead)
                                IconButton(
                                  icon: const Icon(
                                    Icons.mark_email_read_rounded,
                                    color: colorDarkBrown,
                                    size: 20,
                                  ),
                                  onPressed: () async {
                                    await supabase
                                        .from('notifications')
                                        .update({'is_read': true})
                                        .eq('id', notifId);
                                  },
                                  tooltip: 'Tandai Dibaca',
                                ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  await supabase
                                      .from('notifications')
                                      .delete()
                                      .eq('id', notifId);
                                },
                                tooltip: 'Hapus Notifikasi',
                              ),
                            ],
                          ),
                          onTap: () async {
                            await supabase
                                .from('notifications')
                                .update({'is_read': true})
                                .eq('id', notifId);
                            if (associatedPostId.isNotEmpty) {
                              try {
                                final postDoc = await supabase
                                    .from('community_posts')
                                    .select()
                                    .eq('id', associatedPostId)
                                    .maybeSingle();
                                if (postDoc != null && context.mounted) {
                                  Navigator.pop(context);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PostDetailScreen(
                                        postId: associatedPostId,
                                        postData: postDoc,
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                debugPrint(
                                  "Gagal memuat detail post notifikasi: $e",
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
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecipeStreamQuery({required bool isPopular}) {
    final supabase = Supabase.instance.client;
    final currentUser = supabase.auth.currentUser;

    return StreamBuilder<List>(
      stream: supabase.from('recipes').stream(primaryKey: ['id']),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: colorDarkBrown),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada resep.',
              style: TextStyle(color: colorWarmGray),
            ),
          );
        }

        final publicDocs = snapshot.data!.where((data) {
          return data['is_public'] != false;
        }).toList();

        if (publicDocs.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada resep publik.',
              style: TextStyle(color: colorWarmGray),
            ),
          );
        }

        if (isPopular) {
          publicDocs.sort((aData, bData) {
            final aLikedBy =
                aData['liked_by'] is List ? aData['liked_by'] as List : [];
            final bLikedBy =
                bData['liked_by'] is List ? bData['liked_by'] as List : [];
            return bLikedBy.length.compareTo(aLikedBy.length);
          });
        } else {
          publicDocs.sort((aData, bData) {
            final aTime =
                DateTime.tryParse(aData['created_at']?.toString() ?? '') ??
                    DateTime.now();
            final bTime =
                DateTime.tryParse(bData['created_at']?.toString() ?? '') ??
                    DateTime.now();
            return bTime.compareTo(aTime);
          });
        }

        final double cardWidth = (MediaQuery.of(context).size.width - 64) / 2;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: List.generate(publicDocs.length, (index) {
            final docData = publicDocs[index];
            return SizedBox(
              width: cardWidth,
              child: _buildRecipeCard(
                context,
                docData['id']?.toString() ?? '',
                docData,
                currentUser?.id ?? '',
              ),
            );
          }),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;
    final User? currentUser = supabase.auth.currentUser;
    final String fullName =
        currentUser?.userMetadata?['full_name']?.toString() ??
            currentUser?.userMetadata?['name']?.toString() ??
            '';
    final String displayName = fullName.trim().isNotEmpty
        ? fullName.trim().split(' ').first
        : 'Barista';
    final String? photoUrl =
        currentUser?.userMetadata?['avatar_url']?.toString() ??
            currentUser?.userMetadata?['picture']?.toString();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: onProfileTap,
                    child: buildGlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          ClipOval(
                            child: photoUrl != null && photoUrl.isNotEmpty
                                ? Image.network(
                                    photoUrl,
                                    width: 52,
                                    height: 52,
                                    fit: BoxFit.cover,
                                    errorBuilder: (c, e, s) => Container(
                                      width: 52,
                                      height: 52,
                                      color: Colors.white
                                          .withAlpha((0.5 * 255).toInt()),
                                      child: const Icon(
                                        Icons.person,
                                        color: colorDarkBrown,
                                      ),
                                    ),
                                  )
                                : Container(
                                    width: 52,
                                    height: 52,
                                    color: Colors.white
                                        .withAlpha((0.5 * 255).toInt()),
                                    child: const Icon(
                                      Icons.person,
                                      color: colorDarkBrown,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hi, $displayName!',
                                  style: const TextStyle(
                                    color: colorDarkBrown,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const Text(
                                  'Selamat Menyeduh Hari Ini!',
                                  style: TextStyle(
                                    color: colorWarmGray,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              ],
                            ),
                          ),
                          StreamBuilder<List>(
                            stream: supabase
                                .from('notifications')
                                .stream(primaryKey: ['id'])
                                .eq('target_id', currentUser?.id ?? ''),
                            builder: (context, notifSnapshot) {
                              final unreadCount = (notifSnapshot.data ?? [])
                                  .where((n) => n['is_read'] == false)
                                  .length;
                              return Stack(
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.notifications_none_rounded,
                                      color: colorDarkBrown,
                                      size: 26,
                                    ),
                                    onPressed: () => _showNotificationCenter(
                                      context,
                                      currentUser?.id ?? '',
                                    ),
                                    tooltip: 'Notifikasi',
                                  ),
                                  if (unreadCount > 0)
                                    Positioned(
                                      right: 8,
                                      top: 8,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.redAccent,
                                          shape: BoxShape.circle,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 14,
                                          minHeight: 14,
                                        ),
                                        child: Text(
                                          '$unreadCount',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    )
                                ],
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.help_outline_rounded,
                              color: colorDarkBrown,
                              size: 26,
                            ),
                            onPressed: () => showTutorialNotifier.value = true,
                            tooltip: 'Panduan',
                          )
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),
                  const Text(
                    'Katalog Resep',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: colorDarkBrown,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DefaultTabController(
                    length: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha((0.3 * 255).toInt()),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color:
                                  Colors.white.withAlpha((0.5 * 255).toInt()),
                            ),
                          ),
                          child: TabBar(
                            labelColor: colorDarkBrown,
                            unselectedLabelColor: colorWarmGray,
                            indicatorSize: TabBarIndicatorSize.tab,
                            dividerColor: Colors.transparent,
                            indicator: BoxDecoration(
                              color:
                                  Colors.white.withAlpha((0.8 * 255).toInt()),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: colorDarkBrown
                                      .withAlpha((0.05 * 255).toInt()),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            labelStyle: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            tabs: const [
                              Tab(text: 'Terbaru ✨'),
                              Tab(text: 'Populer 🔥'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Builder(
                          builder: (context) {
                            final tabController =
                                DefaultTabController.of(context);
                            return AnimatedBuilder(
                              animation: tabController,
                              builder: (context, child) {
                                return tabController.index == 0
                                    ? _buildRecipeStreamQuery(isPopular: false)
                                    : _buildRecipeStreamQuery(isPopular: true);
                              },
                            );
                          },
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 200),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 140,
            right: 24,
            child: FloatingActionButton(
              backgroundColor: colorDarkBrown,
              elevation: 4,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CreateRecipeScreen(),
                ),
              ),
              child: const Icon(Icons.add, color: colorLightPeach),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildRecipeCard(
    BuildContext context,
    String docId,
    Map<String, dynamic> data,
    String currentUserId,
  ) {
    String title = data['title']?.toString() ?? 'Tanpa Judul';
    String author = data['author']?.toString() ?? 'Anonim';
    String desc = data['description']?.toString() ?? 'Tidak ada deskripsi';
    String imageUrl = data['thumbnail']?.toString() ??
        'https://images.unsplash.com/photo-1497935586351-b67a49e012bf?w=500';

    List<dynamic> likedBy = data['liked_by'] is List ? data['liked_by'] : [];
    bool isLiked = likedBy.contains(currentUserId);
    int likeCount = likedBy.length;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BrewSetupScreen(recipeData: data),
        ),
      ),
      child: buildGlassCard(
        padding: EdgeInsets.zero,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                child: Image.network(
                  imageUrl,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => Container(
                    height: 120,
                    color: Colors.white.withAlpha((0.5 * 255).toInt()),
                    child: const Icon(
                      Icons.image_not_supported,
                      color: colorWarmGray,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: colorDarkBrown,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      author,
                      style: const TextStyle(
                        fontSize: 11,
                        color: colorWarmGray,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      desc,
                      style: const TextStyle(
                        fontSize: 11,
                        color: colorDarkBrown,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () async {
                            if (currentUserId.isEmpty) return;
                            final updatedLikes = List<String>.from(
                              likedBy.map((e) => e.toString()),
                            );
                            if (isLiked) {
                              updatedLikes.remove(currentUserId);
                            } else if (!updatedLikes.contains(currentUserId)) {
                              updatedLikes.add(currentUserId);
                            }
                            await Supabase.instance.client
                                .from('recipes')
                                .update({
                              'liked_by': updatedLikes,
                              'like_count': updatedLikes.length,
                            }).eq('id', docId);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 4,
                              horizontal: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isLiked
                                  ? Colors.red.withAlpha((0.1 * 255).toInt())
                                  : Colors.white.withAlpha((0.5 * 255).toInt()),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isLiked
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 14,
                                  color: isLiked
                                      ? Colors.redAccent
                                      : colorWarmGray,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$likeCount',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isLiked
                                        ? Colors.redAccent
                                        : colorWarmGray,
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colorDarkBrown,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.play_arrow_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              SizedBox(width: 2),
                              Text(
                                'Brew',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              )
                            ],
                          ),
                        )
                      ],
                    )
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}