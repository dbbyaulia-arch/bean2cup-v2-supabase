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

  const CreateRecipeScreen({
    super.key,
    this.recipeId,
    this.initialData,
  });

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
    if (widget.initialData != null) {
      _titleController.text = widget.initialData!['title'] ?? '';
      _descController.text = widget.initialData!['description'] ?? '';
      _isPublic = widget.initialData!['is_public'] ?? true;

      if (widget.initialData!['steps'] != null) {
        final rawSteps = widget.initialData!['steps'] as List<dynamic>;
        _steps =
            rawSteps.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      if (widget.initialData!['ingredients'] != null) {
        _ingredients = List<String>.from(widget.initialData!['ingredients']);
      }
      if (widget.initialData!['tools'] != null) {
        _tools = List<String>.from(widget.initialData!['tools']);
      }
    }
    if (_ingredients.isEmpty) _ingredients.add('');
    if (_tools.isEmpty) _tools.add('');
  }

  void _addStep(String type) {
    setState(() {
      _steps.add({'type': type, 'title': '', 'content': ''});
    });
  }

  void _removeStep(int index) {
    setState(() => _steps.removeAt(index));
  }

  Future<void> _pickThumbnail() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image != null && mounted) {
      setState(() => _selectedThumbnail = image);
    }
  }

  Future<void> _pickMediaLangkah(int index, {bool isVideo = false}) async {
    XFile? file = isVideo
        ? await ImagePicker().pickVideo(source: ImageSource.gallery)
        : await ImagePicker().pickImage(source: ImageSource.gallery);

    if (file != null && mounted) {
      setState(() => _isSaving = true);
      try {
        final url = await uploadMediaToCloudinary(file);
        if (url != null && mounted) {
          setState(() {
            _steps[index]['content'] = url;
          });
        } else if (mounted) {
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal upload: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  void _showYouTubeInputDialog(int index) {
    final ctrl = TextEditingController(text: _steps[index]['content']);

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: colorLightPeach,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Masukkan Link YouTube',
          style: TextStyle(fontWeight: FontWeight.bold, color: colorDarkBrown),
        ),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'https://www.youtube.com/watch?v=...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Batal', style: TextStyle(color: colorWarmGray)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: colorDarkBrown),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                setState(() {
                  _steps[index]['content'] = ctrl.text.trim();
                });
                Navigator.pop(c);
              }
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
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

    final List<String> filteredIngredients =
        _ingredients.where((element) => element.trim().isNotEmpty).toList();
    final List<String> filteredTools =
        _tools.where((element) => element.trim().isNotEmpty).toList();

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      final existingThumb = widget.initialData?['thumbnail']?.toString() ?? '';
      String thumbnailUrl = existingThumb.isNotEmpty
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

      final Map<String, dynamic> recipeData = {
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'thumbnail': thumbnailUrl,
        'ingredients': filteredIngredients,
        'tools': filteredTools,
        'steps': _steps,
        'is_public': _isPublic,
        'like_count': widget.initialData?['like_count'] ?? 0,
      };

      if (widget.recipeId == null) {
        final authorName =
            user?.userMetadata?['full_name']?.toString() ??
                user?.email?.split('@').first ??
                'Barista';
        recipeData['creator_id'] = user?.id;
        recipeData['author'] = authorName;
        recipeData['liked_by'] = <String>[];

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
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

  Widget _buildAddStepButton(String label, String type, IconData icon) {
    return ActionChip(
      backgroundColor: Colors.white.withAlpha((0.5 * 255).toInt()),
      side: BorderSide(color: Colors.white.withAlpha((0.8 * 255).toInt())),
      avatar: Icon(icon, size: 16, color: colorDarkBrown),
      label: Text(
        label,
        style: const TextStyle(
          color: colorDarkBrown,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      onPressed: () => _addStep(type),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            widget.recipeId == null ? 'Buat Resep Baru' : 'Edit Resep',
          ),
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildGlassCard(
                    padding: const EdgeInsets.all(16),
                    radius: 20,
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _pickThumbnail,
                          child: Container(
                            height: 140,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white
                                  .withAlpha((0.4 * 255).toInt()),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white
                                    .withAlpha((0.8 * 255).toInt()),
                              ),
                            ),
                            child: _selectedThumbnail != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(18),
                                    child: kIsWeb
                                        ? Image.network(
                                            _selectedThumbnail!.path,
                                            fit: BoxFit.cover,
                                          )
                                        : Image.file(
                                            File(_selectedThumbnail!.path),
                                            fit: BoxFit.cover,
                                          ),
                                  )
                                : (widget.initialData != null &&
                                        widget.initialData!['thumbnail'] !=
                                            null)
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(18),
                                        child: Image.network(
                                          widget.initialData!['thumbnail'],
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : const Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.add_a_photo_rounded,
                                            color: colorWarmGray,
                                          ),
                                          SizedBox(height: 6),
                                          Text(
                                            'Foto Utama',
                                            style: TextStyle(
                                              color: colorWarmGray,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          )
                                        ],
                                      ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        buildGlassTextField(
                          controller: _titleController,
                          hint: 'Nama Resep',
                        ),
                        const SizedBox(height: 12),
                        buildGlassTextField(
                          controller: _descController,
                          hint: 'Deskripsi Singkat',
                          maxLines: 2,
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Publikasikan Resep',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          activeThumbColor: colorDarkBrown,
                          value: _isPublic,
                          onChanged: (v) => setState(() => _isPublic = v),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Bahan-bahan (Ingredients)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: colorDarkBrown,
                    ),
                  ),
                  const SizedBox(height: 12),
                  buildGlassCard(
                    padding: const EdgeInsets.all(16),
                    radius: 20,
                    child: Column(
                      children: [
                        ..._ingredients.asMap().entries.map((entry) {
                          int idx = entry.key;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: buildGlassTextField(
                                    hint: 'Contoh: 15g Biji Kopi Gayo',
                                    initialValue: entry.value,
                                    onChanged: (val) => _ingredients[idx] = val,
                                  ),
                                ),
                                if (_ingredients.length > 1)
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                      color: Colors.redAccent,
                                    ),
                                    onPressed: () => setState(
                                      () => _ingredients.removeAt(idx),
                                    ),
                                  )
                              ],
                            ),
                          );
                        }),
                        TextButton.icon(
                          onPressed: () =>
                              setState(() => _ingredients.add('')),
                          icon: const Icon(
                            Icons.add_rounded,
                            color: colorDarkBrown,
                          ),
                          label: const Text(
                            'Tambah Bahan',
                            style: TextStyle(
                              color: colorDarkBrown,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Alat-alat (Tools)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: colorDarkBrown,
                    ),
                  ),
                  const SizedBox(height: 12),
                  buildGlassCard(
                    padding: const EdgeInsets.all(16),
                    radius: 20,
                    child: Column(
                      children: [
                        ..._tools.asMap().entries.map((entry) {
                          int idx = entry.key;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: buildGlassTextField(
                                    hint: 'Contoh: V60 Dripper, Timbangan',
                                    initialValue: entry.value,
                                    onChanged: (val) => _tools[idx] = val,
                                  ),
                                ),
                                if (_tools.length > 1)
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                      color: Colors.redAccent,
                                    ),
                                    onPressed: () =>
                                        setState(() => _tools.removeAt(idx)),
                                  )
                              ],
                            ),
                          );
                        }),
                        TextButton.icon(
                          onPressed: () => setState(() => _tools.add('')),
                          icon: const Icon(
                            Icons.add_rounded,
                            color: colorDarkBrown,
                          ),
                          label: const Text(
                            'Tambah Alat',
                            style: TextStyle(
                              color: colorDarkBrown,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Tahapan Menyeduh (Steps)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: colorDarkBrown,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._steps.asMap().entries.map((entry) {
                    int idx = entry.key;
                    var step = entry.value;
                    return buildGlassCard(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      radius: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Tahap ${idx + 1} - ${_getStepTypeName(step['type'])}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: colorDarkBrown,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                onPressed: () => _removeStep(idx),
                              )
                            ],
                          ),
                          const SizedBox(height: 8),
                          buildGlassTextField(
                            hint: 'Judul Tahapan (Cth: Blooming)',
                            initialValue: step['title'],
                            onChanged: (val) => _steps[idx]['title'] = val,
                          ),
                          const SizedBox(height: 12),
                          if (step['type'] == 'text')
                            buildGlassTextField(
                              hint: 'Deskripsi detail langkah ini...',
                              maxLines: 3,
                              initialValue: step['content'],
                              onChanged: (val) => _steps[idx]['content'] = val,
                            )
                          else if (step['type'] == 'timer')
                            buildGlassTextField(
                              hint: 'Durasi dalam detik (Cth: 30)',
                              type: TextInputType.number,
                              initialValue: step['content'],
                              onChanged: (val) => _steps[idx]['content'] = val,
                            )
                          else ...[
                            if (step['content'].toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: Text(
                                  'Tautan: ${step['content']}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: colorWarmGray,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            Row(
                              children: [
                                if (step['type'] == 'image' ||
                                    step['type'] == 'local_video')
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: colorSoftPeach,
                                        elevation: 0,
                                      ),
                                      onPressed: () => _pickMediaLangkah(
                                        idx,
                                        isVideo: step['type'] == 'local_video',
                                      ),
                                      icon: const Icon(
                                        Icons.upload_file_rounded,
                                        size: 16,
                                        color: colorDarkBrown,
                                      ),
                                      label: const Text(
                                        'Upload Media',
                                        style: TextStyle(
                                          color: colorDarkBrown,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                if (step['type'] == 'video')
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: colorSoftPeach,
                                        elevation: 0,
                                      ),
                                      onPressed: () =>
                                          _showYouTubeInputDialog(idx),
                                      icon: const Icon(
                                        Icons.link_rounded,
                                        size: 16,
                                        color: colorDarkBrown,
                                      ),
                                      label: const Text(
                                        'Link YouTube',
                                        style: TextStyle(
                                          color: colorDarkBrown,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          ]
                        ],
                      ),
                    );
                  }),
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
                  const SizedBox(height: 100),
                ],
              ),
            ),
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              child: SizedBox(
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorDarkBrown,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                  onPressed: _isSaving ? null : _saveRecipe,
                  child: _isSaving
                      ? const CircularProgressIndicator(color: colorLightPeach)
                      : const Text(
                          'Simpan Resep',
                          style: TextStyle(
                            color: colorLightPeach,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}