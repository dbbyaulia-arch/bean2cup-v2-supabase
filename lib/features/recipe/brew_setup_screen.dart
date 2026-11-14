import 'dart:async';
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
      } catch (e) {
        _steps = [];
      }
    }
    if (_steps.isEmpty) {
      _steps = [
        {
          'type': 'text',
          'title': 'Resep Kosong',
          'content': 'Maaf, sepertinya pembuat tidak menyertakan panduan.'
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

    if (_ytController != null) {
      _ytController!.pause();
    }
    if (_localVideoController != null) {
      _localVideoController!.dispose();
      _localVideoController = null;
    }

    if (step['type'] == 'timer') {
      _timeLeft = int.tryParse(step['content'].toString()) ?? 0;
    } else if (step['type'] == 'video') {
      String videoId = YoutubePlayer.convertUrlToId(step['content'].toString()) ??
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
      _localVideoController =
          VideoPlayerController.networkUrl(Uri.parse(step['content'].toString()))
            ..initialize().then((_) {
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
        const SnackBar(content: Text("Selesai! Enjoy your coffee ☕")),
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
    final titleRecipe = widget.recipeData?['title']?.toString() ?? 'Brewing';
    final thumbnailRecipe = widget.recipeData?['thumbnail']?.toString() ?? '';

    if (_showOverview) {
      return AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(titleRecipe)),
          body: Column(
            children: [
              if (thumbnailRecipe.isNotEmpty)
                Image.network(
                  thumbnailRecipe,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => Container(
                    height: 200,
                    color: Colors.white.withAlpha((0.3 * 255).toInt()),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: buildGlassCard(
                    padding: const EdgeInsets.all(24),
                    radius: 28,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bahan-bahan (Ingredients)',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorDarkBrown,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_ingredients.isEmpty)
                          const Text(
                            'Tidak ada bahan khusus yang dicantumkan.',
                            style: TextStyle(
                              color: colorWarmGray,
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          )
                        else
                          ..._ingredients.map(
                            (ing) => Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.blur_on_rounded,
                                    color: colorSoftPeach,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      ing,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: colorDarkBrown,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),
                        const Text(
                          'Alat yang Diperlukan (Tools)',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorDarkBrown,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_tools.isEmpty)
                          const Text(
                            'Tidak ada alat khusus yang dicantumkan.',
                            style: TextStyle(
                              color: colorWarmGray,
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          )
                        else
                          ..._tools.map(
                            (tool) => Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.coffee_maker_rounded,
                                    color: colorDarkBrown,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      tool,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: colorDarkBrown,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorDarkBrown,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        setState(() {
                          _showOverview = false;
                        });
                        _loadCurrentStepSetup();
                      },
                      icon: const Icon(
                        Icons.play_circle_fill_rounded,
                        color: colorLightPeach,
                      ),
                      label: const Text(
                        'Mulai Menyeduh ☕',
                        style: TextStyle(
                          color: colorLightPeach,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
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

    final step = _steps[_currentStepIndex];
    final stepType = step['type']?.toString() ?? 'text';

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(titleRecipe)),
        body: Column(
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
            if (stepType == 'image' && step['content'].toString().isNotEmpty)
              Image.network(
                step['content'],
                height: 280,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: buildGlassCard(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colorDarkBrown,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'TAHAP ${_currentStepIndex + 1} DARI ${_steps.length}',
                          style: const TextStyle(
                            color: colorLightPeach,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        step['title']?.toString() ?? '',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: colorDarkBrown,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (stepType == 'text')
                        Text(
                          step['content']?.toString() ?? '',
                          style: const TextStyle(fontSize: 16, height: 1.6),
                        ),
                      if (stepType == 'timer')
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 36.0),
                            child: Text(
                              _formatTime(_timeLeft),
                              style: const TextStyle(
                                fontSize: 76,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                color: colorDarkBrown,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.only(
                top: 24,
                bottom: 40,
                left: 24,
                right: 24,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha((0.6 * 255).toInt()),
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withAlpha((0.8 * 255).toInt()),
                    width: 1.5,
                  ),
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(40),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () {
                          if (_currentStepIndex == 0) {
                            setState(() {
                              _showOverview = true;
                            });
                          } else {
                            _prevStep();
                          }
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: colorDarkBrown,
                        ),
                        child: const Text('Sebelumnya'),
                      ),
                      if (stepType == 'timer')
                        Container(
                          height: 64,
                          width: 64,
                          decoration: const BoxDecoration(
                            color: colorDarkBrown,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            color: colorLightPeach,
                            icon: Icon(
                              _isRunning
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            onPressed: _toggleTimer,
                          ),
                        ),
                      TextButton(
                        onPressed: _nextStep,
                        style: TextButton.styleFrom(
                          foregroundColor: colorDarkBrown,
                        ),
                        child: Text(
                          _currentStepIndex < _steps.length - 1
                              ? 'Selanjutnya'
                              : 'Selesai',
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
    );
  }
}