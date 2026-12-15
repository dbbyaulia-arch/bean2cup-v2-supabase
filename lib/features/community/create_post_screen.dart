import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/cloudinary_service.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key, this.postId, this.initialData});
  final String? postId;
  final Map<String, dynamic>? initialData;

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _contentController = TextEditingController();
  XFile? _selectedImage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _contentController.text =
          widget.initialData!['content']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickImage() async {
    // Kompres foto sebelum diunggah agar upload ke Cloudinary lebih cepat
    // dan tidak boros kuota (foto kamera HP bisa 5-10 MB).
    final XFile? image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (image != null && mounted) {
      setState(() {
        _selectedImage = image;
      });
    }
  }

  Future<void> _savePost() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      _showMessage('Tulis isi diskusinya dulu sebelum dikirim.');
      return;
    }

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) {
      _showMessage('Kamu perlu login dulu untuk membuat postingan.');
      return;
    }

    setState(() {
      _isSaving = true;
    });
    try {
      String imageUrl = widget.initialData?['image_url']?.toString() ?? '';

      if (_selectedImage != null) {
        final uploadedUrl = await uploadMediaToCloudinary(_selectedImage!);
        if (uploadedUrl != null) {
          imageUrl = uploadedUrl;
        } else {
          _showMessage(
            'Gagal mengunggah media. Pastikan koneksi lancar dan preset Cloudinary mendukung video/gambar.',
          );
          return;
        }
      }

      final Map<String, dynamic> postData = {
        'content': content,
        'image_url': imageUrl,
      };

      if (widget.postId == null) {
        final authorName =
            user.userMetadata?['full_name']?.toString() ??
            user.userMetadata?['name']?.toString() ??
            user.email?.split('@').first ??
            'Barista Baru';
        final authorPhoto =
            user.userMetadata?['avatar_url']?.toString() ??
            user.userMetadata?['picture']?.toString() ??
            '';

        postData['author_id'] = user.id;
        postData['author_name'] = authorName;
        postData['author_photo'] = authorPhoto;
        postData['reply_count'] = 0;
        postData['liked_by'] = <String>[];
        await supabase.from('community_posts').insert(postData);
      } else {
        await supabase
            .from('community_posts')
            .update(postData)
            .eq('id', widget.postId!);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showMessage('Gagal: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            widget.postId == null ? 'Buat Diskusi' : 'Edit Postingan',
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: buildGlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                buildGlassTextField(
                  controller: _contentController,
                  hint: 'Bagikan pengalaman seduhmu hari ini...',
                  maxLines: 6,
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 160,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha((0.4 * 255).toInt()),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: _selectedImage != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: kIsWeb
                                ? Image.network(
                                    _selectedImage!.path,
                                    fit: BoxFit.cover,
                                  )
                                : Image.file(
                                    File(_selectedImage!.path),
                                    fit: BoxFit.cover,
                                  ),
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_rounded,
                                size: 48,
                                color: colorWarmGray,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Upload Foto (Opsional)',
                                style: TextStyle(
                                  color: colorWarmGray,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: _isSaving ? null : _savePost,
                    child: _isSaving
                        ? CircularProgressIndicator(color: colors.onPrimary)
                        : const Text(
                            'Kirim ke Komunitas',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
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
