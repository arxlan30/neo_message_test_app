import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/features/chat_app_ui/flutter_chat_ui.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/input/message_queue_service.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/view_models/keyboard_viewmodel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../../../../../test.dart';
import '../../util.dart';
import '../state/inherited_chat_theme.dart';
import '../state/inherited_l10n.dart';

/// Enhanced Input widget with offline queue support
class Input extends StatefulWidget {
  const Input({
    super.key,
    this.isAttachmentUploading,
    this.onAttachmentPressed,
    required this.onSendPressed,
    required this.onVoiceSendPressed,
    this.options = const InputOptions(),
    this.chatId,
    this.receiver,
  });

  final bool? isAttachmentUploading;
  final VoidCallback? onAttachmentPressed;
  final void Function(types.PartialText) onSendPressed;
  final void Function(types.AudioMessage) onVoiceSendPressed;
  final InputOptions options;
  final String? chatId;
  final dynamic receiver; // ChatParticipant

  @override
  State<Input> createState() => _InputState();
}

class _InputState extends State<Input> with AudioRecorderMixin {
  Timer? _timer;
  int _recordDuration = 0;
  bool _isRecording = false;
  String? _recordingPath;

  late final AudioRecorder record;
  StreamSubscription<RecordState>? _recordSub;
  RecordState _recordState = RecordState.stop;
  StreamSubscription<Amplitude>? _amplitudeSub;
  Amplitude? _amplitude;

  late TextEditingController _textController;
  late final FocusNode _inputFocusNode;
  bool _sendButtonVisible = false;

  // Queue service
  final _queueService = MessageQueueService();
  int _queuedMessagesCount = 0;
  bool _isServerConnected = false;

  @override
  void initState() {
    super.initState();

    _textController = widget.options.textEditingController ?? InputTextFieldController();
    _inputFocusNode = FocusNode(onKeyEvent: _handleKeyEvent);

    _handleSendButtonVisibilityModeChange();
    _initializeAudioRecorder();
    _initializeQueueService();
  }

  /// Initialize audio recorder
  void _initializeAudioRecorder() {
    record = AudioRecorder();

    _recordSub = record.onStateChanged().listen((recordState) {
      _updateRecordState(recordState);
    });

    _amplitudeSub = record
        .onAmplitudeChanged(const Duration(milliseconds: 300))
        .listen((amp) {
      if (mounted) {
        setState(() => _amplitude = amp);
      }
    });
  }

  /// Initialize queue service
  void _initializeQueueService() {
    _queueService.initialize();

    // Listen to queue count changes
    _queueService.onQueueCountChanged = (count) {
      if (mounted) {
        setState(() {
          _queuedMessagesCount = count;
        });
      }
    };

    // Listen to connection status
    _queueService.onConnectionStatusChanged = (isConnected) {
      if (mounted) {
        setState(() {
          _isServerConnected = isConnected;
        });

        if (isConnected) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Server connected! Sending queued messages...'),
              duration: Duration(seconds: 2),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    };
  }

  void _updateRecordState(RecordState recordState) {
    if (mounted) {
      setState(() => _recordState = recordState);
    }

    switch (recordState) {
      case RecordState.pause:
        _timer?.cancel();
        break;
      case RecordState.record:
        _startTimer();
        break;
      case RecordState.stop:
        _timer?.cancel();
        _recordDuration = 0;
        break;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (mounted) {
        setState(() => _recordDuration++);
      }
    });
  }

  /// Start audio recording
  Future<void> _startRecording() async {
    try {
      if (mounted) {
        setState(() {
          _isRecording = true;
          _recordDuration = 0;
        });
      }

      if (await record.hasPermission()) {
        const encoder = AudioEncoder.aacLc;

        if (!await _isEncoderSupported(encoder)) {
          return;
        }

        // Generate unique file path
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final dir = (await getApplicationDocumentsDirectory()).path;
        _recordingPath = '$dir/audio_$timestamp.m4a';

        const config = RecordConfig(
          encoder: encoder,
          numChannels: 1,
          sampleRate: 44100,
          bitRate: 128000,
        );

        await record.start(config, path: _recordingPath!);

        print('🎙️ Recording started: $_recordingPath');
      }
    } catch (e) {
      print('Error starting recording: $e');
      if (mounted) {
        setState(() {
          _isRecording = false;
        });
      }
    }
  }

  Future<bool> _isEncoderSupported(AudioEncoder encoder) async {
    final isSupported = await record.isEncoderSupported(encoder);

    if (!isSupported) {
      debugPrint('${encoder.name} is not supported on this platform.');
    }

    return isSupported;
  }

  /// Stop recording
  Future<void> _stopRecording() async {
    _timer?.cancel();

    if (mounted) {
      setState(() {
        _isRecording = false;
      });
    }

    await record.stop();
    _recordingPath = null;
  }

  /// Send voice message (with offline queue support)
  Future<void> _handleVoiceSendPressed() async {
    _timer?.cancel();

    if (mounted) {
      setState(() {
        _isRecording = false;
      });
    }

    final path = await record.stop();

    if (path == null || !await File(path).exists()) {
      print('❌ Recording file not found');
      return;
    }

    // Get file size
    final file = File(path);
    final fileSize = await file.length();

    final audioMessage = types.AudioMessage(
      author: types.User(
        id: StateService.currentUser!.userId!,
        firstName: StateService.currentUser!.name,
      ),
      duration: Duration(seconds: _recordDuration),
      id: 'audio_${DateTime.now().millisecondsSinceEpoch}',
      name: 'audio_${DateTime.now().millisecondsSinceEpoch}.m4a',
      mimeType: "audio/m4a",
      size: fileSize,
      uri: path,
    );

    // ALWAYS show message in UI first (optimistic update)
    widget.onVoiceSendPressed(audioMessage);
    print('📱 Audio message added to UI');

    // Then handle sending/queueing
    if (_queueService.isServerReachable) {
      // Server is online - message will be sent via normal flow
      print('✅ Server online - message will send normally');
    } else {
      // Server is offline - queue for later
      if (widget.chatId != null && widget.receiver != null) {
        await _queueService.queueMessage(
          message: audioMessage,
          chatId: widget.chatId!,
          receiver: widget.receiver,
          filePath: path,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.schedule, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Server offline. Message queued for sending.'),
                  ),
                ],
              ),
              duration: Duration(seconds: 3),
              backgroundColor: Colors.orange,
              action: SnackBarAction(
                label: 'OK',
                textColor: Colors.white,
                onPressed: () {},
              ),
            ),
          );
        }

        print('📥 Audio message queued for sending when server is available');
      } else {
        print('⚠️ Warning: chatId or receiver is null, cannot queue message');
      }
    }

    _recordingPath = null;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event.physicalKey == PhysicalKeyboardKey.enter &&
        !HardwareKeyboard.instance.physicalKeysPressed.any(
              (el) => <PhysicalKeyboardKey>{
            PhysicalKeyboardKey.shiftLeft,
            PhysicalKeyboardKey.shiftRight,
          }.contains(el),
        )) {
      if (kIsWeb && _textController.value.isComposingRangeValid) {
        return KeyEventResult.ignored;
      }
      if (event is KeyDownEvent) {
        _handleSendPressed();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handleSendButtonVisibilityModeChange() {
    _textController.removeListener(_handleTextControllerChange);
    if (widget.options.sendButtonVisibilityMode == SendButtonVisibilityMode.hidden) {
      _sendButtonVisible = false;
    } else if (widget.options.sendButtonVisibilityMode == SendButtonVisibilityMode.editing) {
      _sendButtonVisible = _textController.text.trim() != '';
      _textController.addListener(_handleTextControllerChange);
    } else {
      _sendButtonVisible = true;
    }
  }

  void _handleSendPressed() {
    final trimmedText = _textController.text.trim();
    if (trimmedText != '') {
      final partialText = types.PartialText(text: trimmedText);
      widget.onSendPressed(partialText);

      if (widget.options.inputClearMode == InputClearMode.always) {
        _textController.clear();
      }
    }
  }

  void _handleTextControllerChange() {
    if (mounted) {
      setState(() {
        _sendButtonVisible = _textController.text.trim() != '';
      });
    }
  }

  Widget _inputBuilder(KeyboardViewModel viewModel) {
    final query = MediaQuery.of(context);
    final buttonPadding = InheritedChatTheme.of(context)
        .theme
        .inputPadding
        .copyWith(left: 16, right: 16);
    final safeAreaInsets = widget.options.usesSafeArea && isMobile
        ? EdgeInsets.fromLTRB(
      query.padding.left,
      0,
      query.padding.right,
      query.viewInsets.bottom + query.padding.bottom,
    )
        : EdgeInsets.zero;
    final textPadding = InheritedChatTheme.of(context)
        .theme
        .inputPadding
        .copyWith(left: 0, right: 0)
        .add(
      EdgeInsets.fromLTRB(
        widget.onAttachmentPressed != null ? 0 : 24,
        0,
        _sendButtonVisible ? 0 : 24,
        0,
      ),
    );

    return Focus(
      autofocus: !widget.options.autofocus,
      child: Padding(
        padding: InheritedChatTheme.of(context).theme.inputMargin,
        child: Material(
          borderRadius: InheritedChatTheme.of(context).theme.inputBorderRadius,
          color: InheritedChatTheme.of(context).theme.inputBackgroundColor,
          surfaceTintColor: InheritedChatTheme.of(context).theme.inputSurfaceTintColor,
          elevation: InheritedChatTheme.of(context).theme.inputElevation,
          child: Column(
            children: [
              // Queue status indicator
              if (_queuedMessagesCount > 0)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  color: _isServerConnected ? Colors.green : Colors.orange,
                  child: Row(
                    children: [
                      Icon(
                        _isServerConnected ? Icons.cloud_upload : Icons.schedule,
                        size: 16,
                        color: Colors.white,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isServerConnected
                              ? 'Sending $_queuedMessagesCount queued message(s)...'
                              : '$_queuedMessagesCount message(s) queued (server offline)',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (!_isServerConnected && _queuedMessagesCount > 0)
                        TextButton(
                          onPressed: () async {
                            await _queueService.retryQueue();
                          },
                          child: Text(
                            'Retry',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                ),

              Container(
                decoration: InheritedChatTheme.of(context).theme.inputContainerDecoration,
                padding: safeAreaInsets,
                child: Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    if (widget.onAttachmentPressed != null && !_isRecording)
                      AttachmentButton(
                        isLoading: widget.isAttachmentUploading ?? false,
                        onPressed: widget.onAttachmentPressed,
                        padding: buttonPadding,
                      ),
                    Expanded(
                      child: _isRecording
                          ? _buildRecordingIndicator()
                          : _buildTextField(textPadding, viewModel),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: buttonPadding.bottom + buttonPadding.top + 24,
                      ),
                      child: (_sendButtonVisible || _isRecording)
                          ? SendButton(
                        onPressed: _isRecording
                            ? _handleVoiceSendPressed
                            : _handleSendPressed,
                        padding: buttonPadding,
                      )
                          : Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: IconButton(
                          onPressed: _startRecording,
                          icon: const Icon(
                            Icons.mic,
                            size: 28,
                            color: secondary,
                          ),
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
    );
  }

  Widget _buildRecordingIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        const SizedBox(width: 8),
        IconButton(
          onPressed: _stopRecording,
          icon: const Icon(Icons.stop_circle_rounded, color: secondary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Recording...',
                    style: InheritedChatTheme.of(context)
                        .theme
                        .inputTextStyle
                        .copyWith(
                      color: InheritedChatTheme.of(context).theme.inputTextColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                _formatDuration(_recordDuration),
                style: InheritedChatTheme.of(context).theme.inputTextStyle.copyWith(
                  color: InheritedChatTheme.of(context)
                      .theme
                      .inputTextColor
                      .withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(EdgeInsetsGeometry textPadding, KeyboardViewModel viewModel) {
    return Padding(
      padding: textPadding,
      child: TextField(
        enabled: widget.options.enabled,
        autocorrect: widget.options.autocorrect,
        autofocus: widget.options.autofocus,
        enableSuggestions: widget.options.enableSuggestions,
        controller: _textController,
        cursorColor: InheritedChatTheme.of(context).theme.inputTextCursorColor,
        decoration: InheritedChatTheme.of(context).theme.inputTextDecoration.copyWith(
          hintStyle: InheritedChatTheme.of(context).theme.inputTextStyle.copyWith(
            color: InheritedChatTheme.of(context)
                .theme
                .inputTextColor
                .withOpacity(0.5),
          ),
          hintText: InheritedL10n.of(context).l10n.inputPlaceholder,
        ),
        focusNode: _inputFocusNode,
        keyboardType: widget.options.keyboardType,
        maxLines: 5,
        minLines: 1,
        onChanged: widget.options.onTextChanged,
        onTap: () {
          viewModel.isKeyboardVisible = true;
          viewModel.controllerKeyboard = _textController;
          viewModel.setState();
        },
        style: InheritedChatTheme.of(context).theme.inputTextStyle.copyWith(
          color: InheritedChatTheme.of(context).theme.inputTextColor,
        ),
        textCapitalization: TextCapitalization.sentences,
      ),
    );
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  void didUpdateWidget(covariant Input oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.options.sendButtonVisibilityMode !=
        oldWidget.options.sendButtonVisibilityMode) {
      _handleSendButtonVisibilityModeChange();
    }
  }

  @override
  void dispose() {
    _inputFocusNode.dispose();
    _textController.dispose();
    _timer?.cancel();
    _recordSub?.cancel();
    _amplitudeSub?.cancel();
    record.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final viewModel = ref.watch(ProviderService.keyboardProvider);
        return GestureDetector(
          onTap: () => _inputFocusNode.requestFocus(),
          child: _inputBuilder(viewModel),
        );
      },
    );
  }
}

@immutable
class InputOptions {
  const InputOptions({
    this.inputClearMode = InputClearMode.always,
    this.keyboardType = TextInputType.multiline,
    this.onTextChanged,
    this.onTextFieldTap,
    this.sendButtonVisibilityMode = SendButtonVisibilityMode.editing,
    this.textEditingController,
    this.autocorrect = true,
    this.autofocus = false,
    this.enableSuggestions = true,
    this.enabled = true,
    this.usesSafeArea = true,
  });

  final InputClearMode inputClearMode;
  final TextInputType keyboardType;
  final void Function(String)? onTextChanged;
  final VoidCallback? onTextFieldTap;
  final SendButtonVisibilityMode sendButtonVisibilityMode;
  final TextEditingController? textEditingController;
  final bool autocorrect;
  final bool autofocus;
  final bool enableSuggestions;
  final bool enabled;
  final bool usesSafeArea;
}