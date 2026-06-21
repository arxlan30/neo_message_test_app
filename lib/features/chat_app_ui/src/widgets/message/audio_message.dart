import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as type;
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../../../../../services/state_service.dart';
import '../../../../../widgets/neo_media_image.dart';

/// Audio message widget with download, cache, and waveform support
class AudioMessageWidget extends StatefulWidget {
  final type.Message message;
  final Color senderColor;
  final Color inActiveAudioSliderColor;
  final Color activeAudioSliderColor;

  const AudioMessageWidget({
    Key? key,
    required this.message,
    required this.senderColor,
    required this.inActiveAudioSliderColor,
    required this.activeAudioSliderColor,
  }) : super(key: key);

  @override
  _AudioMessageWidgetState createState() => _AudioMessageWidgetState();
}

class _AudioMessageWidgetState extends State<AudioMessageWidget> {
  AudioPlayer player = AudioPlayer();
  bool isPlaying = false;
  Duration? _duration;
  Duration? _position;
  PlayerState? _playerState;

  StreamSubscription? _durationSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _playerCompleteSubscription;
  StreamSubscription? _playerStateChangeSubscription;

  // Download & Cache related
  bool isDownloading = false;
  bool isDownloaded = false;
  double downloadProgress = 0.0;
  String? localFilePath;
  bool loading = false;

  // Waveform data
  List<double> _waveformData = [];
  Timer? _amplitudeTimer;
  final int _maxBars = 30;

  bool get _isPlaying => _playerState == PlayerState.playing;
  bool get _isPaused => _playerState == PlayerState.paused;

  String get _durationText =>
      _duration?.toString().split('.').first ?? '0:00';

  String get _positionText =>
      _position?.toString().split('.').first ?? '0:00';

  @override
  void initState() {
    super.initState();
    _checkIfDownloaded();
  }

  /// Check if audio is already downloaded/cached
  Future<void> _checkIfDownloaded() async {
    final audioMessage = widget.message as type.AudioMessage;

    // If it's already a local path, mark as downloaded
    if (StateService.isLocalPath(audioMessage.uri)) {
      setState(() {
        isDownloaded = true;
        localFilePath = audioMessage.uri;
      });
      await _initializePlayer();
    } else {
      // Check if file exists in cache
      final cachedPath = await _getCachedFilePath(audioMessage.uri);
      final file = File(cachedPath);

      if (await file.exists()) {
        setState(() {
          isDownloaded = true;
          localFilePath = cachedPath;
        });
        await _initializePlayer();
      }
    }
  }

  /// Get cached file path for the audio
  Future<String> _getCachedFilePath(String uri) async {
    final directory = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${directory.path}/audio_cache');

    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    // Create unique filename from URI
    final fileName = uri.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_') + '.m4a';
    return '${cacheDir.path}/$fileName';
  }

  /// Download audio file and cache it
  Future<void> _downloadAudio() async {
    final audioMessage = widget.message as type.AudioMessage;

    setState(() {
      isDownloading = true;
      downloadProgress = 0.0;
    });

    try {
      final cachedPath = await _getCachedFilePath(audioMessage.uri);
      final resolved = await resolveNeoMediaPath(audioMessage.uri);

      if (resolved.startsWith('file://') ||
          (!resolved.startsWith('http') && File(resolved).existsSync())) {
        final sourcePath =
            resolved.startsWith('file://') ? Uri.parse(resolved).path : resolved;
        await File(sourcePath).copy(cachedPath);
        setState(() {
          isDownloading = false;
          isDownloaded = true;
          localFilePath = cachedPath;
        });
        await _initializePlayer();
        return;
      }

      // Create HTTP request
      final request = http.Request('GET', Uri.parse(resolved));
      final response = await request.send();

      if (response.statusCode == 200) {
        final contentLength = response.contentLength ?? 0;
        int received = 0;

        // Create file to write
        final file = File(cachedPath);
        final sink = file.openWrite();

        // Stream download with progress
        await for (var chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;

          if (contentLength > 0) {
            setState(() {
              downloadProgress = received / contentLength;
            });
          }
        }

        await sink.close();

        setState(() {
          isDownloading = false;
          isDownloaded = true;
          localFilePath = cachedPath;
        });

        await _initializePlayer();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Audio downloaded successfully')),
        );
      } else {
        throw Exception('Failed to download: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        isDownloading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download failed: $e')),
      );
      print('Download error: $e');
    }
  }

  /// Initialize audio player
  Future<void> _initializePlayer() async {
    if (localFilePath == null) return;

    setState(() {
      loading = true;
    });

    try {
      player = AudioPlayer();
      await player.setVolume(1);
      player.setReleaseMode(ReleaseMode.stop);

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await player.setSource(DeviceFileSource(localFilePath!));
      });

      _playerState = player.state;

      await player.getDuration().then((value) {
        if (mounted) {
          setState(() {
            _duration = value;
          });
        }
      });

      await player.getCurrentPosition().then((value) {
        if (mounted) {
          setState(() {
            _position = value;
          });
        }
      });

      _initStreams();
      _generateWaveformData();
    } catch (e) {
      print('Player initialization error: $e');
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  @override
  void setState(VoidCallback fn) {
    if (mounted) {
      super.setState(fn);
    }
  }

  @override
  void dispose() {
    _durationSubscription?.cancel();
    _positionSubscription?.cancel();
    _playerCompleteSubscription?.cancel();
    _playerStateChangeSubscription?.cancel();
    _amplitudeTimer?.cancel();
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audioMessage = widget.message as type.AudioMessage;
    bool sender = widget.message.author.id == StateService.currentUser!.userId!;

    return Column(
      crossAxisAlignment:
      sender ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          width: MediaQuery.of(context).size.width * 0.7,
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: (widget.senderColor).withOpacity(sender ? 1 : 0.1),
          ),
          child: Row(
            children: [
              // Download/Play/Loading Button
              _buildActionButton(sender),

              const SizedBox(width: 8),

              // Waveform or Slider
              Expanded(
                child: isDownloaded
                    ? _buildAudioSlider(sender)
                    : _buildDownloadIndicator(sender),
              ),

              const SizedBox(width: 8),

              // Duration Text
              Text(
                isDownloaded ? _formatDuration() : _durationText,
                style: TextStyle(
                  fontSize: 12,
                  color: sender ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Build action button (download/play/pause/loading)
  Widget _buildActionButton(bool sender) {
    if (loading) {
      return SizedBox(
        width: 40,
        height: 40,
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: sender ? Colors.white : widget.senderColor,
          ),
        ),
      );
    }

    if (isDownloading) {
      return SizedBox(
        width: 40,
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: downloadProgress,
              strokeWidth: 2,
              color: sender ? Colors.white : widget.senderColor,
            ),
            Text(
              '${(downloadProgress * 100).toInt()}%',
              style: TextStyle(
                fontSize: 8,
                color: sender ? Colors.white : widget.senderColor,
              ),
            ),
          ],
        ),
      );
    }

    if (!isDownloaded) {
      return IconButton(
        onPressed: _downloadAudio,
        icon: Icon(
          Icons.download_rounded,
          color: sender ? Colors.white : widget.senderColor,
        ),
        tooltip: 'Download audio',
      );
    }

    return IconButton(
      onPressed: () {
        isPlaying ? _pause() : _play();
        setState(() {
          isPlaying = !isPlaying;
        });
      },
      icon: Icon(
        isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
        color: sender ? Colors.white : widget.senderColor,
      ),
    );
  }

  /// Build audio slider for playback
  Widget _buildAudioSlider(bool sender) {
    return SizedBox(
      height: 40,
      child: CustomPaint(
        painter: WaveformPainter(
          waveformData: _waveformData,
          progress: _duration != null && _duration!.inMilliseconds > 0
              ? (_position?.inMilliseconds ?? 0) / _duration!.inMilliseconds
              : 0.0,
          color: sender ? Colors.white : widget.senderColor,
          backgroundColor: (sender ? Colors.white : widget.senderColor).withOpacity(0.3),
        ),
        child: Container(),
      ),
    );
  }

  /// Build download progress indicator
  Widget _buildDownloadIndicator(bool sender) {
    return Container(
      height: 2,
      decoration: BoxDecoration(
        color: (sender ? Colors.white : widget.senderColor).withOpacity(0.3),
        borderRadius: BorderRadius.circular(1),
      ),
      child: Row(
        children: List.generate(
          20,
              (index) => Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: (sender ? Colors.white : widget.senderColor)
                    .withOpacity(0.5),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Format duration for display
  String _formatDuration() {
    if (_position != null && _duration != null) {
      return '${_printDuration(_position!)} / ${_printDuration(_duration!)}';
    }
    return _durationText;
  }

  /// Initialize audio streams
  void _initStreams() {
    _durationSubscription = player.onDurationChanged.listen((duration) {
      setState(() => _duration = duration);
    });

    _positionSubscription = player.onPositionChanged.listen(
          (p) => setState(() => _position = p),
    );

    _playerCompleteSubscription = player.onPlayerComplete.listen((event) {
      setState(() {
        _playerState = PlayerState.stopped;
        _position = Duration.zero;
        isPlaying = false;
      });
    });

    _playerStateChangeSubscription = player.onPlayerStateChanged.listen((state) {
      setState(() {
        _playerState = state;
      });
    });
  }

  Future<void> _play() async {
    await player.resume();
    setState(() => _playerState = PlayerState.playing);
  }

  Future<void> _pause() async {
    await player.pause();
    setState(() => _playerState = PlayerState.paused);
  }

  Future<void> _stop() async {
    await player.stop();
    setState(() {
      _playerState = PlayerState.stopped;
      _position = Duration.zero;
    });
  }

  String _printDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    String hoursString =
    duration.inHours == 0 ? '' : "${twoDigits(duration.inHours)}:";
    return "$hoursString$twoDigitMinutes:$twoDigitSeconds";
  }

  /// Generate waveform data (simulated based on duration)
  void _generateWaveformData() {
    // Generate random waveform data for visualization
    // In a real app, you'd analyze the actual audio file
    final random = Random();
    _waveformData = List.generate(
      _maxBars,
          (index) {
        // Create varied heights for realistic waveform
        double baseHeight = 0.3 + random.nextDouble() * 0.7;
        // Add some pattern to make it look more natural
        if (index % 3 == 0) baseHeight *= 0.8;
        if (index % 5 == 0) baseHeight *= 1.2;
        return baseHeight.clamp(0.2, 1.0);
      },
    );
  }
}

/// Custom painter for audio waveform visualization
class WaveformPainter extends CustomPainter {
  final List<double> waveformData;
  final double progress;
  final Color color;
  final Color backgroundColor;

  WaveformPainter({
    required this.waveformData,
    required this.progress,
    required this.color,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (waveformData.isEmpty) return;

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..strokeCap = StrokeCap.round;

    final barWidth = 3.0;
    final spacing = 2.0;
    final totalBarWidth = barWidth + spacing;
    final availableWidth = size.width;
    final numberOfBars = (availableWidth / totalBarWidth).floor().clamp(0, waveformData.length);
    final startX = (availableWidth - (numberOfBars * totalBarWidth)) / 2;

    for (int i = 0; i < numberOfBars; i++) {
      final x = startX + (i * totalBarWidth);
      final normalizedIndex = (i / numberOfBars * waveformData.length).floor().clamp(0, waveformData.length - 1);
      final barHeight = (waveformData[normalizedIndex] * size.height * 0.8).clamp(4.0, size.height * 0.8);
      final y = (size.height - barHeight) / 2;

      // Determine color based on playback progress
      final barProgress = i / numberOfBars;
      paint.color = barProgress <= progress ? color : backgroundColor;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(1.5),
      );

      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(WaveformPainter oldDelegate) {
    return oldDelegate.waveformData != waveformData ||
        oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}