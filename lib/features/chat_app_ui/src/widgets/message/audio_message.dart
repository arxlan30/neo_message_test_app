import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as type;
import 'package:neo_messaging_app/features/chat_app_ui/flutter_chat_ui.dart';

import '../../../../../services/state_service.dart';

/// this widget is used to render voice note container
/// with ist full functionality

class AudioMessageWidget extends StatefulWidget {
  final type.Message message;
  final Color senderColor;
  final Color inActiveAudioSliderColor;
  final Color activeAudioSliderColor;

  AudioMessageWidget({Key? key,
    required this.message,
    required this.senderColor,
    required this.inActiveAudioSliderColor,
    required this.activeAudioSliderColor})
      : super(key: key);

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

  bool get _isPlaying => _playerState == PlayerState.playing;

  bool get _isPaused => _playerState == PlayerState.paused;

  String get _durationText =>
      _duration
          ?.toString()
          .split('.')
          .first ?? '';

  String get _positionText =>
      _position
          ?.toString()
          .split('.')
          .first ?? '';

  @override
  void initState() {
    setData();
    super.initState();
  }

  bool loading = false;
  final _user = const type.User(
    id: '82091008-a484-4a89-ae75-a22bf8d6f3ac',
  );

  void setData() async {
    setState(() {
      loading = true;
    });
    final audioMessage = widget.message as type.AudioMessage;
    player = AudioPlayer();
    await player.setVolume(1);

    // Set the release mode to keep the source after playback has completed.
    player.setReleaseMode(ReleaseMode.stop);

    // Start the player as soon as the app is displayed.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // await player.setSource(UrlSource(audioMessage.uri));
      print(audioMessage.uri);
      if(StateService.isLocalPath(audioMessage.uri)) {
        await player.setSource(DeviceFileSource(audioMessage.uri,));
      }else{
        await player.setSource(UrlSource("${StateService.windowsIpAddress!.trim()}:8080/media?url=${audioMessage.uri}",));

      }
      // await player.();
    });

    _playerState = player.state;
    await player.getDuration().then(
          (value) =>
          setState(() {
            _duration = value;
          }),
    );
    await player.getCurrentPosition().then(
          (value) =>
          setState(() {
            _position = value;
          }),
    );
    _initStreams();
    setState(() {
      loading = false;
    });
  }

  @override
  void setState(VoidCallback fn) {
    // Subscriptions only can be closed asynchronously,
    // therefore events can occur after widget has been disposed.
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audioMessage = widget.message as type.AudioMessage;
print(widget.message.author.id );
print(StateService.currentUser!.userId!);
    bool sender = widget.message.author.id == StateService.currentUser!.userId!;
    return Column(
      crossAxisAlignment:
      sender ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          width: MediaQuery
              .of(context)
              .size
              .width * 0.7,
          padding: const EdgeInsets.symmetric(
            horizontal: 10 * 0.75,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: (widget.senderColor).withOpacity(sender ? 1 : 0.1),
          ),
          child: Row(

            /// mainAxisAlignment: MainAxisAlignment.end,
            children: [
              loading ? const Center(child: CircularProgressIndicator(
                strokeWidth: 2, color: secondary,)) : IconButton(
                onPressed: () {
                  isPlaying ? _pause() : _play();
                  setState(() {
                    isPlaying = !isPlaying;
                  });
                },
                icon: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  color: sender ? Colors.white : (widget.senderColor),
                  // size: 25,
                ),
              ),
              Expanded(
                child: Slider(
                  activeColor: widget.activeAudioSliderColor,
                  inactiveColor: widget.inActiveAudioSliderColor,
                  max: _duration?.inMilliseconds.toDouble() ?? 1,
                  value: (_position?.inMilliseconds.toDouble() ?? 0).clamp(0.0, _duration?.inMilliseconds.toDouble() ?? 1),
                  onChanged: (d) {
                    setState(() {
                      player.seek(Duration(milliseconds: d.toInt()));
                    });
                  },
                ),
              ),
              // _position != null
              //     ? Text(
              //   _printDuration(audioMessage.duration),
              //   style: TextStyle(
              //       fontSize: 12, color: sender ? Colors.white : null),
              // )
              //     : SizedBox(),
            ],
          ),
        ),
      ],
    );
  }

  /// this function is used to play audio wither its from url or path file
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

    _playerStateChangeSubscription =
        player.onPlayerStateChanged.listen((state) {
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

  /// function used to print the duration of the current audio duration
  String _printDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    String hoursString =
    duration.inHours == 0 ? '' : "${twoDigits(duration.inHours)}:";
    return "$hoursString$twoDigitMinutes:$twoDigitSeconds";
  }
}
