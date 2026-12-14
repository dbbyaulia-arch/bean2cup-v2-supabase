import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import 'create_post_screen.dart';
import 'post_detail_screen.dart';
import 'share_post_sheet.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;
    final currentUser = supabase.auth.currentUser;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          'Komunitas',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          StreamBuilder<List>(
            stream: supabase
                .from('community_posts')
                .stream(primaryKey: ['id'])
                .order('created_at', ascending: false),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: colorDarkBrown),
                );
              }
              final posts = snapshot.data ?? [];
              if (posts.isEmpty) {
                return const Center(
                  child: Text(
                    'Jadilah yang pertama memulai diskusi!',
                    style: TextStyle(color: colorWarmGray),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: 200,
                ),
                itemCount: posts.length,
                itemBuilder: (context, index) {
                  final data = posts[index];
                  final String postId = data['id']?.toString() ?? '';
                  List<dynamic> likedBy =
                      data['liked_by'] is List ? data['liked_by'] : [];
                  bool isLiked = likedBy.contains(currentUser?.id);

                  return GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PostDetailScreen(
                          postId: postId,
                          postData: data,
                        ),
                      ),
                    ),
                    child: buildGlassCard(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipOval(
                                child: Image.network(
                                  data['author_photo']?.toString() ??
                                      'https://via.placeholder.com/50',
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) => Container(
                                    width: 40,
                                    height: 40,
                                    color: Colors.white,
                                    child: const Icon(
                                      Icons.person,
                                      color: colorWarmGray,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data['author_name']?.toString() ??
                                          'Anonim',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: colorDarkBrown,
                                      ),
                                    ),
                                    Text(
                                      formatTimeAgo(data['created_at']),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: colorWarmGray,
                                      ),
                                    )
                                  ],
                                ),
                              )
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            data['content']?.toString() ?? '',
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: colorDarkBrown,
                            ),
                          ),
                          if (data['image_url'] != null &&
                              data['image_url'].toString().isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(
                                data['image_url'].toString(),
                                width: double.infinity,
                                fit: BoxFit.fitWidth,
                              ),
                            )
                          ],
                          const Divider(height: 24, color: Colors.white),
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () async {
                                  if (currentUser == null) return;
                                  final updatedLikes = List<String>.from(
                                    likedBy.map((e) => e.toString()),
                                  );
                                  if (isLiked) {
                                    updatedLikes.remove(currentUser.id);
                                  } else {
                                    if (!updatedLikes.contains(currentUser.id)) {
                                      updatedLikes.add(currentUser.id);
                                    }
                                  }
                                  await supabase
                                      .from('community_posts')
                                      .update({'liked_by': updatedLikes})
                                      .eq('id', postId);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white
                                        .withAlpha((0.5 * 255).toInt()),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isLiked
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        size: 16,
                                        color: isLiked
                                            ? Colors.redAccent
                                            : colorWarmGray,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${likedBy.length}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: colorDarkBrown,
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white
                                      .withAlpha((0.5 * 255).toInt()),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 16,
                                      color: colorWarmGray,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${data['reply_count'] ?? 0} Balasan',
                                      style: const TextStyle(
                                        color: colorWarmGray,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  ],
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => showSharePostSheet(
                                  context,
                                  postId: postId,
                                  content: data['content']?.toString(),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white
                                        .withAlpha((0.5 * 255).toInt()),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.share_rounded,
                                        size: 16,
                                        color: colorWarmGray,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Bagikan',
                                        style: TextStyle(
                                          color: colorWarmGray,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                },
              );
            },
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
                  builder: (context) => const CreatePostScreen(),
                ),
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: colorLightPeach,
              ),
            ),
          )
        ],
      ),
    );
  }
}