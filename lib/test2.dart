import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import 'dart:math';


class MyApp3 extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Audio Waveform Recorder',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: AudioRecorderScreen(),
    );
  }
}

class AudioRecorderScreen extends StatefulWidget {
  @override
  _AudioRecorderScreenState createState() => _AudioRecorderScreenState();
}

class _AudioRecorderScreenState extends State<AudioRecorderScreen> {
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isRecording = false;
  bool _isPlaying = false;
  String? _audioPath;
  Duration _recordDuration = Duration.zero;
  Duration _playPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  Timer? _recordTimer;
  Timer? _amplitudeTimer;

  // Waveform data
  List<double> _waveformData = [];
  final int _maxBars = 50;

  @override
  void initState() {
    super.initState();
    _audioPlayer.onPositionChanged.listen((position) {
      setState(() {
        _playPosition = position;
      });
    });

    _audioPlayer.onDurationChanged.listen((duration) {
      setState(() {
        _totalDuration = duration;
      });
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      setState(() {
        _isPlaying = false;
        _playPosition = Duration.zero;
      });
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _amplitudeTimer?.cancel();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (await Permission.microphone.request().isGranted) {
        final path = '/storage/emulated/0/Download/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';

        await _audioRecorder.start(
          const RecordConfig(
            encoder: AudioEncoder.aacLc,
            bitRate: 128000,
            sampleRate: 44100,
          ),
          path: path,
        );

        setState(() {
          _isRecording = true;
          _audioPath = path;
          _recordDuration = Duration.zero;
          _waveformData.clear();
        });

        // Start recording timer
        _recordTimer = Timer.periodic(Duration(seconds: 1), (timer) {
          setState(() {
            _recordDuration = Duration(seconds: timer.tick);
          });
        });

        // Start amplitude monitoring for waveform
        _amplitudeTimer = Timer.periodic(Duration(milliseconds: 100), (timer) async {
          final amplitude = await _audioRecorder.getAmplitude();
          if (amplitude.current > -160) {
            // Normalize amplitude to 0-1 range
            double normalized = (amplitude.current + 160) / 160;
            normalized = normalized.clamp(0.0, 1.0);

            setState(() {
              _waveformData.add(normalized);
              if (_waveformData.length > _maxBars) {
                _waveformData.removeAt(0);
              }
            });
          }
        });
      }
    } catch (e) {
      print('Error starting recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      await _audioRecorder.stop();
      _recordTimer?.cancel();
      _amplitudeTimer?.cancel();

      setState(() {
        _isRecording = false;
      });
    } catch (e) {
      print('Error stopping recording: $e');
    }
  }

  Future<void> _playAudio() async {
    if (_audioPath != null) {
      try {
        await _audioPlayer.play(DeviceFileSource(_audioPath!));
        setState(() {
          _isPlaying = true;
        });
      } catch (e) {
        print('Error playing audio: $e');
      }
    }
  }

  Future<void> _pauseAudio() async {
    await _audioPlayer.pause();
    setState(() {
      _isPlaying = false;
    });
  }

  Future<void> _deleteRecording() async {
    await _audioPlayer.stop();
    setState(() {
      _audioPath = null;
      _isPlaying = false;
      _playPosition = Duration.zero;
      _totalDuration = Duration.zero;
      _waveformData.clear();
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Audio Recorder'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Waveform Display
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: _isRecording || _audioPath != null
                    ? WaveformWidget(
                  waveformData: _waveformData,
                  isRecording: _isRecording,
                  progress: _totalDuration.inMilliseconds > 0
                      ? _playPosition.inMilliseconds / _totalDuration.inMilliseconds
                      : 0.0,
                )
                    : Center(
                  child: Text(
                    'Press record to start',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 16,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 30),

              // Duration Display
              Text(
                _isRecording
                    ? _formatDuration(_recordDuration)
                    : _audioPath != null
                    ? '${_formatDuration(_playPosition)} / ${_formatDuration(_totalDuration)}'
                    : '00:00',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              SizedBox(height: 40),

              // Control Buttons
              if (_isRecording)
              // Recording Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _stopRecording,
                      icon: Icon(Icons.stop),
                      label: Text('Stop Recording'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ],
                )
              else if (_audioPath != null)
              // Playback Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _deleteRecording,
                      icon: Icon(Icons.delete),
                      iconSize: 40,
                      color: Colors.red,
                    ),
                    SizedBox(width: 20),
                    FloatingActionButton.large(
                      onPressed: _isPlaying ? _pauseAudio : _playAudio,
                      child: Icon(
                        _isPlaying ? Icons.pause : Icons.play_arrow,
                        size: 40,
                      ),
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                    SizedBox(width: 20),
                    IconButton(
                      onPressed: _startRecording,
                      icon: Icon(Icons.mic),
                      iconSize: 40,
                      color: Colors.blue,
                    ),
                  ],
                )
              else
              // Initial Record Button
                FloatingActionButton.large(
                  onPressed: _startRecording,
                  child: Icon(Icons.mic, size: 40),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class WaveformWidget extends StatelessWidget {
  final List<double> waveformData;
  final bool isRecording;
  final double progress;

  const WaveformWidget({
    Key? key,
    required this.waveformData,
    required this.isRecording,
    required this.progress,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: WaveformPainter(
        waveformData: waveformData,
        isRecording: isRecording,
        progress: progress,
      ),
      child: Container(),
    );
  }
}

class WaveformPainter extends CustomPainter {
  final List<double> waveformData;
  final bool isRecording;
  final double progress;

  WaveformPainter({
    required this.waveformData,
    required this.isRecording,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (waveformData.isEmpty) return;

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..strokeCap = StrokeCap.round;

    final barWidth = 4.0;
    final spacing = 6.0;
    final totalBarWidth = barWidth + spacing;
    final startX = (size.width - (waveformData.length * totalBarWidth)) / 2;

    for (int i = 0; i < waveformData.length; i++) {
      final x = startX + (i * totalBarWidth);
      final barHeight = (waveformData[i] * size.height * 0.8).clamp(4.0, size.height * 0.8);
      final y = (size.height - barHeight) / 2;

      // Color based on playback progress or recording state
      if (isRecording) {
        // Gradient effect for recent bars during recording
        final opacity = (i / waveformData.length) * 0.5 + 0.5;
        paint.color = Colors.blue.withOpacity(opacity);
      } else {
        // Color based on playback progress
        final barProgress = i / waveformData.length;
        paint.color = barProgress <= progress ? Colors.blue : Colors.grey[400]!;
      }

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        Radius.circular(2),
      );

      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(WaveformPainter oldDelegate) {
    return oldDelegate.waveformData != waveformData ||
        oldDelegate.progress != progress ||
        oldDelegate.isRecording != isRecording;
  }
}