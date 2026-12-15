import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../core/services/cloudinary_service.dart';

class CreateRecipeScreen extends StatefulWidget {
  final String? recipeId;
  final Map<String, dynamic>? initialData;

  const CreateRecipeScreen({super.key, this.recipeId, this.initialData});

  @override
  State<CreateRecipeScreen> createState() => _CreateRecipeScreenState();
}

class _CreateRecipeScreenState extends State<CreateRecipeScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  XFile? _selectedThumbnail;
  bool _isSaving = false;
  bool _isPublic = true;

  List<dynamic> _steps = [];
  List<String> _ingredients = [''];
  List<String> _tools = [''];

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    if (data != null) {
      _titleController.text = data['title']?.toString() ?? '';
      _descController.text = data['description']?.toString() ?? '';
      _isPublic = data['is_public'] as bool? ?? true;

      final rawSteps = data['steps'];
      if (rawSteps is List) {
        _steps = rawSteps
            .whereType<Map>()
            .map((step) => Map<String, dynamic>.from(step))
            .toList();
      }
      final rawIngredients = data['ingredients'];
      if (rawIngredients is List) {
        _ingredients = rawIngredients.map((e) => e.toString()).toList();
      }
      final rawTools = data['tools'];
      if (rawTools is List) {
        _tools = rawTools.map((e) => e.toString()).toList();
      }
    }
    if (_ingredients.isEmpty) _ingredients.add('');
    if (_tools.isEmpty) _tools.add('');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _addStep(String type) {
    setState(() => _steps.add({'type': type, 'title': '', 'content': ''}));
  }

  void _removeStep(int index) {
    setState(() => _steps.removeAt(index));
  }

  Future<void> _pickThumbnail() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image != null && mounted) setState(() => _selectedThumbnail = image);
  }

  Future<void> _pickMediaLangkah(int index, {bool isVideo = false}) async {
    final file = isVideo
        ? await ImagePicker().pickVideo(source: ImageSource.gallery)
        : await ImagePicker().pickImage(source: ImageSource.gallery);

    if (file == null || !mounted) return;
    setState(() => _isSaving = true);
    try {
      final url = await uploadMediaToCloudinary(file);
      if (!mounted) return;
      if (url != null) {
        setState(() => _steps[index]['content'] = url);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal upload media: ${lastCloudinaryError ?? 'Unknown error'}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal upload: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showYouTubeInputDialog(int index) {
    final ctrl = TextEditingController(
      text: _steps[index]['content']?.toString() ?? '',
    );
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Masukkan Link YouTube'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            hintText: 'https://www.youtube.com/watch?v=...',
            prefixIcon: Icon(Icons.link_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty && mounted) {
                setState(() => _steps[index]['content'] = ctrl.text.trim());
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ).then((_) => ctrl.dispose());
  }

  Future<void> _saveRecipe() async {
    if (_titleController.text.trim().isEmpty || _steps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Judul dan tahapan menyeduh wajib diisi!'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final filteredIngredients = _ingredients
        .where((e) => e.trim().isNotEmpty)
        .toList();
    final filteredTools = _tools.where((e) => e.trim().isNotEmpty).toList();

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      final existingThumb = widget.initialData?['thumbnail']?.toString() ?? '';
      var thumbnailUrl = existingThumb.isNotEmpty
          ? existingThumb
          : 'https://images.unsplash.com/photo-1497935586351-b67a49e012bf?w=500';

      if (_selectedThumbnail != null) {
        final url = await uploadMediaToCloudinary(_selectedThumbnail!);
        if (url == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Gagal upload foto utama: ${lastCloudinaryError ?? 'Cek koneksi/Cloudinary'}',
                ),
              ),
            );
          }
          return;
        }
        thumbnailUrl = url;
      }

      final recipeData = <String, dynamic>{
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'thumbnail': thumbnailUrl,
        'ingredients': filteredIngredients,
        'tools': filteredTools,
        'steps': _steps,
        'is_public': _isPublic,
      };

      if (widget.recipeId == null) {
        final authorName =
            user?.userMetadata?['full_name']?.toString() ??
            user?.email?.split('@').first ??
            'Barista';
        recipeData['creator_id'] = user?.id;
        recipeData['author'] = authorName;
        recipeData['liked_by'] = <String>[];
        recipeData['like_count'] = 0;
        await supabase.from('recipes').insert(recipeData);
      } else {
        await supabase
            .from('recipes')
            .update(recipeData)
            .eq('id', widget.recipeId!);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _getStepTypeName(String type) {
    switch (type) {
      case 'text':
        return 'Teks';
      case 'timer':
        return 'Timer';
      case 'image':
        return 'Gambar';
      case 'video':
        return 'YouTube';
      case 'local_video':
        return 'Video Lokal';
      default:
        return 'Langkah';
    }
  }

  Widget _sectionHeading(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleLarge),
                Text(
                  subtitle,
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassSection({required Widget child}) {
    return buildGlassCard(
      padding: const EdgeInsets.all(16),
      radius: 24,
      child: child,
    );
  }

  Widget _textField({
    required String hint,
    String? initialValue,
    TextEditingController? controller,
    ValueChanged<String>? onChanged,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    final colors = Theme.of(context).colorScheme;
    return TextFormField(
      controller: controller,
      initialValue: controller == null ? initialValue : null,
      onChanged: onChanged,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: Theme.of(
        context,
      ).textTheme.bodyLarge?.copyWith(color: colors.onSurface),
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: colors.surface.withValues(alpha: 0.72),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.primary, width: 1.6),
        ),
      ),
    );
  }

  Widget _buildAddStepButton(String label, String type, IconData icon) {
    return ActionChip(
      avatar: Icon(
        icon,
        size: 18,
        color: Theme.of(context).colorScheme.primary,
      ),
      label: Text(label),
      onPressed: _isSaving ? null : () => _addStep(type),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final isEditing = widget.recipeId != null;
    final existingThumbnail =
        widget.initialData?['thumbnail']?.toString() ?? '';

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(isEditing ? 'Edit Resep' : 'Buat Resep Baru'),
          backgroundColor: Colors.transparent,
          foregroundColor: colors.onSurface,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _glassSection(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Informasi Resep', style: text.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          'Tambahkan foto dan informasi dasar resep seduhanmu.',
                          style: text.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        InkWell(
                          onTap: _isSaving ? null : _pickThumbnail,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            height: 180,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest.withValues(
                                alpha: 0.65,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: colors.outlineVariant),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _selectedThumbnail != null
                                ? (kIsWeb
                                      ? Image.network(
                                          _selectedThumbnail!.path,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.file(
                                          File(_selectedThumbnail!.path),
                                          fit: BoxFit.cover,
                                        ))
                                : existingThumbnail.isNotEmpty
                                ? Image.network(
                                    existingThumbnail,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        _thumbnailPlaceholder(colors, text),
                                  )
                                : _thumbnailPlaceholder(colors, text),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            'Ketuk untuk memilih foto utama',
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          hint: 'Nama Resep',
                          controller: _titleController,
                        ),
                        const SizedBox(height: 12),
                        _textField(
                          hint: 'Deskripsi singkat resep',
                          controller: _descController,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Publikasikan Resep',
                            style: text.titleMedium,
                          ),
                          subtitle: Text(
                            _isPublic
                                ? 'Resep dapat dilihat pengguna lain.'
                                : 'Resep hanya tersimpan untukmu.',
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          value: _isPublic,
                          onChanged: _isSaving
                              ? null
                              : (value) => setState(() => _isPublic = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _sectionHeading(
                    context,
                    'Bahan-bahan',
                    'Ingredients yang digunakan',
                    Icons.grain_rounded,
                  ),
                  _glassSection(
                    child: Column(
                      children: [
                        ..._ingredients.asMap().entries.map((entry) {
                          final index = entry.key;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _textField(
                                    hint: 'Contoh: 15g Biji Kopi Gayo',
                                    initialValue: entry.value,
                                    onChanged: (value) =>
                                        _ingredients[index] = value,
                                  ),
                                ),
                                if (_ingredients.length > 1)
                                  IconButton(
                                    tooltip: 'Hapus bahan',
                                    onPressed: _isSaving
                                        ? null
                                        : () => setState(
                                            () => _ingredients.removeAt(index),
                                          ),
                                    icon: Icon(
                                      Icons.remove_circle_outline,
                                      color: colors.error,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _isSaving
                                ? null
                                : () => setState(() => _ingredients.add('')),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Tambah Bahan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _sectionHeading(
                    context,
                    'Alat-alat',
                    'Tools untuk proses penyeduhan',
                    Icons.coffee_maker_rounded,
                  ),
                  _glassSection(
                    child: Column(
                      children: [
                        ..._tools.asMap().entries.map((entry) {
                          final index = entry.key;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _textField(
                                    hint: 'Contoh: V60 Dripper, Timbangan',
                                    initialValue: entry.value,
                                    onChanged: (value) => _tools[index] = value,
                                  ),
                                ),
                                if (_tools.length > 1)
                                  IconButton(
                                    tooltip: 'Hapus alat',
                                    onPressed: _isSaving
                                        ? null
                                        : () => setState(
                                            () => _tools.removeAt(index),
                                          ),
                                    icon: Icon(
                                      Icons.remove_circle_outline,
                                      color: colors.error,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _isSaving
                                ? null
                                : () => setState(() => _tools.add('')),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Tambah Alat'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _sectionHeading(
                    context,
                    'Tahapan Menyeduh',
                    'Susun instruksi secara berurutan',
                    Icons.format_list_numbered_rounded,
                  ),
                  if (_steps.isEmpty)
                    _glassSection(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: Text(
                            'Belum ada tahapan. Tambahkan jenis tahapan di bawah.',
                            textAlign: TextAlign.center,
                            style: text.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ..._steps.asMap().entries.map((entry) {
                    final index = entry.key;
                    final step = entry.value as Map<String, dynamic>;
                    final type = step['type']?.toString() ?? 'text';
                    final content = step['content']?.toString() ?? '';
                    return _glassSection(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 17,
                                backgroundColor: colors.primaryContainer,
                                foregroundColor: colors.onPrimaryContainer,
                                child: Text(
                                  '${index + 1}',
                                  style: text.labelLarge,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Tahap ${index + 1} · ${_getStepTypeName(type)}',
                                  style: text.titleMedium,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Hapus tahapan',
                                onPressed: _isSaving
                                    ? null
                                    : () => _removeStep(index),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  color: colors.error,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _textField(
                            hint: 'Judul tahapan (contoh: Blooming)',
                            initialValue: step['title']?.toString() ?? '',
                            onChanged: (value) =>
                                _steps[index]['title'] = value,
                          ),
                          const SizedBox(height: 12),
                          if (type == 'text')
                            _textField(
                              hint: 'Deskripsi detail langkah ini...',
                              initialValue: content,
                              maxLines: 4,
                              onChanged: (value) =>
                                  _steps[index]['content'] = value,
                            )
                          else if (type == 'timer')
                            _textField(
                              hint: 'Durasi dalam detik (contoh: 30)',
                              initialValue: content,
                              keyboardType: TextInputType.number,
                              onChanged: (value) =>
                                  _steps[index]['content'] = value,
                            )
                          else ...[
                            if (content.isNotEmpty)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerHighest
                                      .withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Media: $content',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            if (type == 'image' || type == 'local_video')
                              OutlinedButton.icon(
                                onPressed: _isSaving
                                    ? null
                                    : () => _pickMediaLangkah(
                                        index,
                                        isVideo: type == 'local_video',
                                      ),
                                icon: const Icon(Icons.upload_file_rounded),
                                label: Text(
                                  content.isEmpty
                                      ? 'Upload Media'
                                      : 'Ganti Media',
                                ),
                              ),
                            if (type == 'video')
                              OutlinedButton.icon(
                                onPressed: _isSaving
                                    ? null
                                    : () => _showYouTubeInputDialog(index),
                                icon: const Icon(Icons.link_rounded),
                                label: Text(
                                  content.isEmpty
                                      ? 'Tambahkan Link YouTube'
                                      : 'Ubah Link YouTube',
                                ),
                              ),
                          ],
                        ],
                      ),
                    )._withBottomSpacing();
                  }),
                  _glassSection(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tambah Tahapan', style: text.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Pilih jenis instruksi yang ingin ditambahkan.',
                          style: text.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildAddStepButton(
                              'Teks',
                              'text',
                              Icons.text_fields_rounded,
                            ),
                            _buildAddStepButton(
                              'Timer',
                              'timer',
                              Icons.timer_rounded,
                            ),
                            _buildAddStepButton(
                              'Foto',
                              'image',
                              Icons.image_rounded,
                            ),
                            _buildAddStepButton(
                              'Video Lokal',
                              'local_video',
                              Icons.video_file_rounded,
                            ),
                            _buildAddStepButton(
                              'YouTube',
                              'video',
                              Icons.smart_display_rounded,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _isSaving ? null : _saveRecipe,
                    icon: _isSaving
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.onPrimary,
                            ),
                          )
                        : const Icon(Icons.save_rounded),
                    label: Text(
                      _isSaving
                          ? 'Menyimpan...'
                          : (isEditing ? 'Simpan Perubahan' : 'Simpan Resep'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumbnailPlaceholder(ColorScheme colors, TextTheme text) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_a_photo_rounded, size: 34, color: colors.primary),
        const SizedBox(height: 8),
        Text('Foto Utama', style: text.titleMedium),
        Text(
          'Pilih gambar resep dari galeri',
          style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

extension on Widget {
  Widget _withBottomSpacing() =>
      Padding(padding: const EdgeInsets.only(bottom: 14), child: this);
}
