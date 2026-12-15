import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';

class PostDetailScreen extends StatefulWidget {
  final String postId;
  final Map<String, dynamic> postData;

  const PostDetailScreen({
    super.key,
    required this.postId,
    required this.postData,
  });

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _replyController = TextEditingController();
  bool _isReplying = false;
  String? _errorText;
  Map<String, dynamic>? _selectedReplyTarget;

  /// Menerjemahkan error Supabase jadi pesan singkat yang bisa dibaca.
  String _friendlyError(Object e) {
    if (e is PostgrestException) {
      final msg = e.message.toLowerCase();
      if (e.code == '42501' || msg.contains('row-level security')) {
        return 'Komentar ditolak aturan keamanan database (RLS). Minta admin Supabase cek policy tabel community_replies.';
      }
      if (e.code == '22P02' || msg.contains('invalid input syntax')) {
        return 'Format data komentar tidak valid. Coba kirim ulang.';
      }
      return 'Gagal mengirim komentar: ${e.message}';
    }
    return 'Gagal mengirim komentar. Cek koneksi lalu coba lagi.';
  }

  Future<void> _sendReply() async {
    if (_isReplying) return;

    final replyText = _replyController.text.trim();
    if (replyText.isEmpty) return;

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) {
      setState(() => _errorText = 'Kamu harus login dulu untuk berkomentar.');
      return;
    }

    setState(() {
      _isReplying = true;
      _errorText = null;
    });

    // Komentar utama dikirim dengan parent_id = null, bukan string kosong ''.
    // Kalau kolom parent_id bertipe uuid, '' ditolak Postgres dengan error
    // "invalid input syntax for type uuid" (kemungkinan besar sumber error
    // "invalid" saat berkomentar).
    String? parentId;
    String replyToName = '';
    String replyToUid = '';

    if (_selectedReplyTarget != null) {
      final targetParent = _selectedReplyTarget!['parent_id']?.toString() ?? '';
      parentId = targetParent.isEmpty
          ? _selectedReplyTarget!['id'].toString()
          : targetParent;
      replyToName = _selectedReplyTarget!['author_name']?.toString() ?? '';
      replyToUid = _selectedReplyTarget!['author_id']?.toString() ?? '';
    }

    final authorName =
        user.userMetadata?['full_name']?.toString() ??
        user.userMetadata?['name']?.toString() ??
        user.email?.split('@').first ??
        'Barista Baru';
    final authorPhoto =
        user.userMetadata?['avatar_url']?.toString() ??
        user.userMetadata?['picture']?.toString() ??
        '';

    // Langkah 1 (wajib): simpan komentarnya.
    try {
      await supabase.from('community_replies').insert({
        'post_id': widget.postId,
        'post_title':
            widget.postData['content']?.toString() ?? 'Postingan Komunitas',
        'content': replyText,
        'author_id': user.id,
        'author_name': authorName,
        'author_photo': authorPhoto,
        'parent_id': parentId,
        'reply_to_name': replyToName,
      });
    } catch (e) {
      debugPrint('Insert komentar gagal: $e');
      if (mounted) {
        setState(() {
          _isReplying = false;
          _errorText = _friendlyError(e);
        });
      }
      return;
    }

    // Komentar sudah tersimpan: bersihkan kolom input sekarang juga,
    // supaya langkah tambahan di bawah tidak membuat komentar terkirim dua kali.
    if (mounted) {
      _replyController.clear();
      setState(() {
        _selectedReplyTarget = null;
      });
      FocusScope.of(context).unfocus();
    }

    // Langkah 3 (tambahan): kirim notifikasi ke pemilik postingan dan ke
    // orang yang dibalas. Tidak mengirim notifikasi ke diri sendiri.
    await _sendCommentNotifications(
      authorId: user.id,
      authorName: authorName,
      replyText: replyText,
      replyToUid: replyToUid,
    );

    // Aktifkan kembali tombol setelah seluruh proses selesai.
    if (mounted) {
      setState(() {
        _isReplying = false;
      });
    }
  }

  Future<void> _sendCommentNotifications({
    required String authorId,
    required String authorName,
    required String replyText,
    required String replyToUid,
  }) async {
    final supabase = Supabase.instance.client;
    final postOwnerId = widget.postData['author_id']?.toString() ?? '';
    final snippet = replyText.length > 80
        ? '${replyText.substring(0, 80)}...'
        : replyText;

    final List<Map<String, dynamic>> notifs = [];

    if (replyToUid.isNotEmpty && replyToUid != authorId) {
      notifs.add({
        'target_id': replyToUid,
        'title': 'Komentarmu Dibalas 💬',
        'message': '$authorName membalas komentarmu: "$snippet"',
        'is_read': false,
        'post_id': widget.postId,
      });
    }

    if (postOwnerId.isNotEmpty &&
        postOwnerId != authorId &&
        postOwnerId != replyToUid) {
      notifs.add({
        'target_id': postOwnerId,
        'title': 'Komentar Baru di Postinganmu 💬',
        'message': '$authorName menambahkan komentar: "$snippet"',
        'is_read': false,
        'post_id': widget.postId,
      });
    }

    for (final n in notifs) {
      try {
        await supabase.from('notifications').insert({
          ...n,
          'actor_id': authorId,
        });
      } catch (e) {
        debugPrint('Kirim notifikasi gagal: $e');
      }
    }
  }

  Future<void> _deleteReply(String replyId) async {
    try {
      await Supabase.instance.client
          .from('community_replies')
          .delete()
          .eq('id', replyId);

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugPrint('Hapus komentar gagal: $e');
      if (mounted) {
        setState(() => _errorText = 'Gagal menghapus komentar. Coba lagi.');
      }
    }
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;
    final data = widget.postData;
    final colors = Theme.of(context).colorScheme;
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Detail Diskusi')),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildGlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipOval(
                                child: Image.network(
                                  data['author_photo']?.toString() ?? '',
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) => const Icon(
                                    Icons.person,
                                    color: colorWarmGray,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data['author_name']?.toString() ??
                                          'Anonim',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                        color: colorDarkBrown,
                                      ),
                                    ),
                                    Text(
                                      formatTimeAgo(data['created_at']),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: colorWarmGray,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            data['content']?.toString() ?? '',
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.6,
                              color: colorDarkBrown,
                            ),
                          ),
                          if (data['image_url'] != null &&
                              data['image_url']
                                  .toString()
                                  .trim()
                                  .isNotEmpty) ...[
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(
                                data['image_url'].toString().trim(),
                                width: double.infinity,
                                fit: BoxFit.fitWidth,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      width: double.infinity,
                                      height: 120,
                                      color: Colors.white.withAlpha(100),
                                      alignment: Alignment.center,
                                      child: const Text(
                                        'Gambar tidak dapat dimuat',
                                        style: TextStyle(color: colorWarmGray),
                                      ),
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'Komentar',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: colorDarkBrown,
                      ),
                    ),
                    const SizedBox(height: 16),
                    StreamBuilder<List>(
                      stream: supabase
                          .from('community_replies')
                          .stream(primaryKey: ['id'])
                          .eq('post_id', widget.postId),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: colorDarkBrown,
                            ),
                          );
                        }

                        final rawDocs = snapshot.data ?? [];
                        final docs = {
                          for (final row in rawDocs) row['id'].toString(): row,
                        }.values.toList();

                        if (docs.isEmpty) {
                          return const Text(
                            'Belum ada komentar. Beri tanggapanmu!',
                            style: TextStyle(color: colorWarmGray),
                          );
                        }

                        if (docs.isEmpty) {
                          return const Text(
                            'Belum ada komentar. Beri tanggapanmu!',
                            style: TextStyle(color: colorWarmGray),
                          );
                        }

                        final sortedReplies = List.from(docs);
                        sortedReplies.sort((a, b) {
                          final aTime = DateTime.tryParse(
                            a['created_at']?.toString() ?? '',
                          );
                          final bTime = DateTime.tryParse(
                            b['created_at']?.toString() ?? '',
                          );
                          if (aTime == null || bTime == null) return 0;
                          return aTime.compareTo(bTime);
                        });

                        final mainComments = sortedReplies.where((rData) {
                          return rData['parent_id'] == null ||
                              rData['parent_id'] == '';
                        }).toList();

                        final nestedReplies = sortedReplies.where((rData) {
                          return rData['parent_id'] != null &&
                              rData['parent_id'] != '';
                        }).toList();

                        return ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: mainComments.length,
                          itemBuilder: (context, mIndex) {
                            final mData = mainComments[mIndex];
                            final mId = mData['id']?.toString() ?? '';
                            final mUser = supabase.auth.currentUser;

                            final currentChildren = nestedReplies
                                .where(
                                  (childData) =>
                                      childData['parent_id']?.toString() == mId,
                                )
                                .toList();

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 20.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      ClipOval(
                                        child: Image.network(
                                          mData['author_photo']?.toString() ??
                                              '',
                                          width: 36,
                                          height: 36,
                                          fit: BoxFit.cover,
                                          errorBuilder: (c, e, s) =>
                                              const Icon(Icons.person),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: buildGlassCard(
                                          radius: 18,
                                          padding: const EdgeInsets.all(12),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    mData['author_name']
                                                            ?.toString() ??
                                                        'Anonim',
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 13,
                                                      color: colorDarkBrown,
                                                    ),
                                                  ),
                                                  if (mData['author_id'] ==
                                                      mUser?.id)
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons
                                                            .delete_outline_rounded,
                                                        size: 16,
                                                        color: Colors.redAccent,
                                                      ),
                                                      onPressed: () =>
                                                          _deleteReply(mId),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                mData['content']?.toString() ??
                                                    '',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: colorDarkBrown,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              GestureDetector(
                                                onTap: () {
                                                  setState(() {
                                                    _selectedReplyTarget = {
                                                      'id': mId,
                                                      'author_id':
                                                          mData['author_id'],
                                                      'author_name':
                                                          mData['author_name'],
                                                      'parent_id': '',
                                                    };
                                                  });
                                                },
                                                child: const Text(
                                                  'Balas',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    color: colorDarkBrown,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  ...currentChildren.map((cData) {
                                    final cId = cData['id']?.toString() ?? '';
                                    final cPrefix =
                                        cData['reply_to_name'] != null &&
                                            cData['reply_to_name'] != ''
                                        ? "Membalas @${cData['reply_to_name']} "
                                        : "";

                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        left: 46.0,
                                        top: 10.0,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          ClipOval(
                                            child: Image.network(
                                              cData['author_photo']
                                                      ?.toString() ??
                                                  '',
                                              width: 28,
                                              height: 28,
                                              fit: BoxFit.cover,
                                              errorBuilder: (c, e, s) =>
                                                  const Icon(Icons.person),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: buildGlassCard(
                                              radius: 16,
                                              padding: const EdgeInsets.all(10),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(
                                                        cData['author_name']
                                                                ?.toString() ??
                                                            'Anonim',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 12,
                                                          color: colorDarkBrown,
                                                        ),
                                                      ),
                                                      if (cData['author_id'] ==
                                                          mUser?.id)
                                                        IconButton(
                                                          icon: const Icon(
                                                            Icons
                                                                .delete_outline_rounded,
                                                            size: 14,
                                                            color: Colors
                                                                .redAccent,
                                                          ),
                                                          onPressed: () =>
                                                              _deleteReply(cId),
                                                        ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 2),
                                                  RichText(
                                                    text: TextSpan(
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: colorDarkBrown,
                                                        fontFamily: 'Sans',
                                                      ),
                                                      children: [
                                                        if (cPrefix.isNotEmpty)
                                                          TextSpan(
                                                            text: cPrefix,
                                                            style:
                                                                const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: Colors
                                                                      .blueAccent,
                                                                ),
                                                          ),
                                                        TextSpan(
                                                          text:
                                                              cData['content']
                                                                  ?.toString() ??
                                                              '',
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  GestureDetector(
                                                    onTap: () {
                                                      setState(() {
                                                        _selectedReplyTarget = {
                                                          'id': cId,
                                                          'author_id':
                                                              cData['author_id'],
                                                          'author_name':
                                                              cData['author_name'],
                                                          'parent_id': mId,
                                                        };
                                                      });
                                                    },
                                                    child: const Text(
                                                      'Balas',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: colorDarkBrown,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Container(
                // Scaffold sudah otomatis naik saat keyboard muncul, jadi
                // viewInsets tidak ditambahkan lagi di sini. Sebelumnya
                // ditambahkan dua kali, sehingga kolom komentar melompat
                // terlalu tinggi dan menutupi postingan.
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha((0.85 * 255).toInt()),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withAlpha((0.8 * 255).toInt()),
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_errorText != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 16,
                              color: Colors.redAccent,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _errorText!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => setState(() => _errorText = null),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: colorWarmGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_selectedReplyTarget != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Text(
                              'Membalas @${_selectedReplyTarget!['author_name']}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.blueAccent,
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedReplyTarget = null),
                              child: const Icon(
                                Icons.cancel,
                                size: 16,
                                color: colorWarmGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: buildGlassTextField(
                            controller: _replyController,
                            hint: _selectedReplyTarget == null
                                ? 'Tulis komentar...'
                                : 'Tulis balasan...',
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          height: 46,
                          width: 46,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: _isReplying
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: colors.onPrimary,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    Icons.send_rounded,
                                    color: colors.onPrimary,
                                    size: 18,
                                  ),
                            onPressed: _isReplying ? null : _sendReply,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
