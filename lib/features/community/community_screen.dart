import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import 'create_post_screen.dart';
import 'post_detail_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final _supabase = Supabase.instance.client;
  late final Stream<List<Map<String, dynamic>>> _postsStream;

  @override
  void initState() {
    super.initState();
    _postsStream = _supabase
        .from('community_posts')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _supabase.auth.currentUser;
    final colors = Theme.of(context).colorScheme;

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
            stream: _postsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: colorDarkBrown),
                );
              }
              if (snapshot.hasError) {
                return const Center(
                  child: Text(
                    'Gagal memuat komunitas. Coba buka ulang halaman.',
                  ),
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
                  List<dynamic> likedBy = data['liked_by'] is List
                      ? data['liked_by']
                      : [];
                  bool isLiked = likedBy.contains(currentUser?.id);

                  return GestureDetector(
                    key: ValueKey(postId),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            PostDetailScreen(postId: postId, postData: data),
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
                                    ),
                                  ],
                                ),
                              ),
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
                            ),
                          ],
                          const Divider(height: 24, color: Colors.white),
                          Row(
                            children: [
                              _PostLikeButton(
                                postId: postId,
                                userId: currentUser?.id,
                                isLiked: isLiked,
                                likeCount: likedBy.length,
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(
                                    (0.5 * 255).toInt(),
                                  ),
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
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                            ],
                          ),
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
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              elevation: 4,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CreatePostScreen(),
                ),
              ),
              child: const Icon(Icons.chat_bubble_outline_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

// Use the confirmed RPC result immediately; Realtime can still update the card.
class _PostLikeButton extends StatefulWidget {
  final String postId;
  final String? userId;
  final bool isLiked;
  final int likeCount;

  const _PostLikeButton({
    required this.postId,
    required this.userId,
    required this.isLiked,
    required this.likeCount,
  });

  @override
  State<_PostLikeButton> createState() => _PostLikeButtonState();
}

class _PostLikeButtonState extends State<_PostLikeButton> {
  late bool _isLiked;
  late int _likeCount;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.isLiked;
    _likeCount = widget.likeCount;
  }

  @override
  void didUpdateWidget(covariant _PostLikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.postId != widget.postId ||
        oldWidget.userId != widget.userId ||
        oldWidget.isLiked != widget.isLiked ||
        oldWidget.likeCount != widget.likeCount) {
      _isLiked = widget.isLiked;
      _likeCount = widget.likeCount;
    }
  }

  Future<void> _toggleLike() async {
    if (_busy) return;
    final supabase = Supabase.instance.client;
    if (supabase.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login dulu untuk memberi like.')),
      );
      return;
    }
    if (widget.postId.isEmpty) return;

    setState(() => _busy = true);
    try {
      final result = await supabase.rpc(
        'toggle_post_like',
        params: {'p_post_id': widget.postId},
      );
      if (result is! List || result.isEmpty || result.first is! Map) {
        throw StateError('Respons toggle_post_like tidak valid.');
      }
      final row = result.first as Map;
      final liked = row['liked'];
      final count = row['like_count'];
      if (liked is! bool || count is! num) {
        throw StateError('Data like dari database tidak valid.');
      }
      if (!mounted) return;
      setState(() {
        _isLiked = liked;
        _likeCount = count.toInt();
      });
    } catch (e) {
      debugPrint('toggle_post_like gagal: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengubah like: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _busy ? () {} : _toggleLike,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha((0.5 * 255).toInt()),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            if (_busy)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colorDarkBrown,
                ),
              )
            else
              Icon(
                _isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 16,
                color: _isLiked ? Colors.redAccent : colorWarmGray,
              ),
            const SizedBox(width: 6),
            Text(
              '$_likeCount',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: colorDarkBrown,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
