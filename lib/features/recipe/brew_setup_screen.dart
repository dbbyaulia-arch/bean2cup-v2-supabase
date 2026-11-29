import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/theme/app_theme.dart';

class BrewSetupScreen extends StatefulWidget {
  final Map<String, dynamic>? recipeData;

  const BrewSetupScreen({super.key, this.recipeData});

  @override
  State<BrewSetupScreen> createState() => _BrewSetupScreenState();
}

class _BrewSetupScreenState extends State<BrewSetupScreen> {
  YoutubePlayerController? _ytController;
  VideoPlayerController? _localVideoController;
  Timer? _timer;
  int _currentStepIndex = 0;
  int _timeLeft = 0;
  bool _isRunning = false;
  bool _showOverview = true;
  List<dynamic> _steps = [];
  List<String> _ingredients = [];
  List<String> _tools = [];

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();

    if (widget.recipeData != null) {
      if (widget.recipeData!['ingredients'] != null) {
        _ingredients = List<String>.from(widget.recipeData!['ingredients']);
      }
      if (widget.recipeData!['tools'] != null) {
        _tools = List<String>.from(widget.recipeData!['tools']);
      }
    }

    if (widget.recipeData != null && widget.recipeData!['steps'] != null) {
      try {
        final rawList = widget.recipeData!['steps'] as List<dynamic>;
        _steps = rawList.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {
        _steps = [];
      }
    }

    if (_steps.isEmpty) {
      _steps = [
        {
          'type': 'text',
          'title': 'Resep Kosong',
          'content': 'Maaf, sepertinya pembuat tidak menyertakan panduan.',
        }
      ];
    }
    _loadCurrentStepSetup();
  }

  void _loadCurrentStepSetup() {
    if (_showOverview) return;
    final step = _steps[_currentStepIndex];
    _timer?.cancel();
    _isRunning = false;
    _timeLeft = 0;

    _ytController?.pause();
    _localVideoController?.dispose();
    _localVideoController = null;

    if (step['type'] == 'timer') {
      _timeLeft = int.tryParse(step['content'].toString()) ?? 0;
    } else if (step['type'] == 'video') {
      final videoId = YoutubePlayer.convertUrlToId(step['content'].toString()) ??
          step['content'].toString();
      if (_ytController == null) {
        _ytController = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(autoPlay: false),
        );
      } else {
        _ytController!.load(videoId);
        _ytController!.pause();
      }
    } else if (step['type'] == 'local_video' &&
        step['content'].toString().isNotEmpty) {
      _localVideoController = VideoPlayerController.networkUrl(
        Uri.parse(step['content'].toString()),
      )..initialize().then((_) {
          if (mounted) {
            setState(() {});
            _localVideoController!.play();
            _localVideoController!.setLooping(true);
          }
        });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ytController?.dispose();
    _localVideoController?.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_timeLeft > 0) {
          setState(() => _timeLeft--);
        } else {
          _timer?.cancel();
          setState(() => _isRunning = false);
        }
      });
    }
  }

  void _nextStep() {
    if (_currentStepIndex < _steps.length - 1) {
      setState(() {
        _currentStepIndex++;
        _loadCurrentStepSetup();
      });
    } else {
      Navigator.popUntil(context, (route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selesai! Enjoy your coffee ☕')),
      );
    }
  }

  void _prevStep() {
    if (_currentStepIndex > 0) {
      setState(() {
        _currentStepIndex--;
        _loadCurrentStepSetup();
      });
    }
  }

  String _formatTime(int seconds) {
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final titleRecipe = widget.recipeData?['title']?.toString() ?? 'Brewing';
    final thumbnailRecipe = widget.recipeData?['thumbnail']?.toString() ?? '';

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(titleRecipe, style: textTheme.titleLarge),
          backgroundColor: Colors.transparent,
          foregroundColor: colorScheme.onSurface,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        body: _showOverview
            ? _buildOverview(
                context,
                thumbnailRecipe,
                colorScheme,
                textTheme,
              )
            : _buildBrewingStep(context, colorScheme, textTheme),
      ),
    );
  }

  Widget _buildOverview(
    BuildContext context,
    String thumbnailRecipe,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return Column(
      children: [
        if (thumbnailRecipe.isNotEmpty)
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.network(
              thumbnailRecipe,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: colorScheme.surfaceContainerHighest,
                child: Icon(
                  Icons.coffee_rounded,
                  size: 52,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28),
            color: colorScheme.surfaceContainer.withValues(alpha: 0.65),
            child: Icon(
              Icons.coffee_rounded,
              size: 48,
              color: colorScheme.primary,
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: buildGlassCard(
              padding: const EdgeInsets.all(24),
              radius: 28,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Persiapan Menyeduh', style: textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    'Pastikan semua bahan dan alat sudah siap sebelum memulai.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildChecklistSection(
                    context,
                    title: 'Bahan-bahan',
                    subtitle: 'Ingredients',
                    items: _ingredients,
                    emptyMessage: 'Tidak ada bahan khusus yang dicantumkan.',
                    icon: Icons.grain_rounded,
                    colorScheme: colorScheme,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: 24),
                  _buildChecklistSection(
                    context,
                    title: 'Alat yang diperlukan',
                    subtitle: 'Tools',
                    items: _tools,
                    emptyMessage: 'Tidak ada alat khusus yang dicantumkan.',
                    icon: Icons.coffee_maker_rounded,
                    colorScheme: colorScheme,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lightbulb_outline_rounded,
                            color: colorScheme.onPrimaryContainer),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Ikuti setiap tahap secara berurutan untuk mendapatkan hasil seduhan terbaik.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                onPressed: () {
                  setState(() => _showOverview = false);
                  _loadCurrentStepSetup();
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Mulai Menyeduh'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChecklistSection(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<String> items,
    required String emptyMessage,
    required IconData icon,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: colorScheme.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleLarge),
                  Text(
                    subtitle,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (items.isNotEmpty)
              Text(
                '${items.length} item',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Text(
            emptyMessage,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          )
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 19,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item,
                      style: textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBrewingStep(
    BuildContext context,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    final step = _steps[_currentStepIndex];
    final stepType = step['type']?.toString() ?? 'text';
    final stepTitle = step['title']?.toString() ?? '';
    final stepContent = step['content']?.toString() ?? '';

    return Column(
      children: [
        if (stepType == 'video' && _ytController != null)
          YoutubePlayer(
            controller: _ytController!,
            showVideoProgressIndicator: true,
          ),
        if (stepType == 'local_video' &&
            _localVideoController != null &&
            _localVideoController!.value.isInitialized)
          AspectRatio(
            aspectRatio: _localVideoController!.value.aspectRatio,
            child: VideoPlayer(_localVideoController!),
          ),
        if (stepType == 'image' && stepContent.isNotEmpty)
          Image.network(
            stepContent,
            height: 240,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              height: 180,
              color: colorScheme.surfaceContainerHighest,
              child: Icon(Icons.broken_image_outlined,
                  color: colorScheme.onSurfaceVariant, size: 40),
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: buildGlassCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          'TAHAP ${_currentStepIndex + 1} DARI ${_steps.length}',
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${((_currentStepIndex + 1) / _steps.length * 100).round()}%',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: (_currentStepIndex + 1) / _steps.length,
                      minHeight: 6,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(stepTitle, style: textTheme.headlineSmall),
                  const SizedBox(height: 18),
                  if (stepType == 'text')
                    Text(
                      stepContent,
                      style: textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurface,
                        height: 1.65,
                      ),
                    ),
                  if (stepType == 'timer') ...[
                    const SizedBox(height: 16),
                    Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 34,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _formatTime(_timeLeft),
                            style: textTheme.displayLarge?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isRunning ? 'Timer sedang berjalan' : 'Siap untuk memulai timer',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _toggleTimer,
                            icon: Icon(_isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded),
                            label: Text(_isRunning ? 'Jeda timer' : 'Mulai timer'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          decoration: BoxDecoration(
            color: colorScheme.surface.withValues(alpha: 0.92),
            border: Border(
              top: BorderSide(color: colorScheme.outlineVariant),
            ),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      if (_currentStepIndex == 0) {
                        setState(() => _showOverview = true);
                      } else {
                        _prevStep();
                      }
                    },
                    child: const Text('Sebelumnya'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _nextStep,
                    child: Text(
                      _currentStepIndex < _steps.length - 1
                          ? 'Selanjutnya'
                          : 'Selesai',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
