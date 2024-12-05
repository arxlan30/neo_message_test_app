import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:flutter_riverpod/flutter_riverpod.dart';

// import 'package:metadata_god/metadata_god.dart';
import 'package:neo_messaging_app/features/chat_app_ui/flutter_chat_ui.dart';

// import 'package:neo_messaging_app/features/keyboard/virtual_keyboard_custom_layout_onex.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/test.dart';
import 'package:neo_messaging_app/view_models/keyboard_viewmodel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../util.dart';
import '../state/inherited_chat_theme.dart';
import '../state/inherited_l10n.dart';

/// A class that represents bottom bar widget with a text field, attachment and
/// send buttons inside. By default hides send button when text field is empty.
class Input extends StatefulWidget {
  /// Creates [Input] widget.
  const Input({
    super.key,
    this.isAttachmentUploading,
    this.onAttachmentPressed,
    required this.onSendPressed,
    required this.onVoiceSendPressed,
    this.options = const InputOptions(),
  });

  /// Whether attachment is uploading. Will replace attachment button with a
  /// [CircularProgressIndicator]. Since we don't have libraries for
  /// managing media in dependencies we have no way of knowing if
  /// something is uploading so you need to set this manually.
  final bool? isAttachmentUploading;

  /// See [AttachmentButton.onPressed].
  final VoidCallback? onAttachmentPressed;

  /// Will be called on [SendButton] tap. Has [types.PartialText] which can
  /// be transformed to [types.TextMessage] and added to the messages list.
  final void Function(types.PartialText) onSendPressed;
  final void Function(types.AudioMessage) onVoiceSendPressed;

  /// Customisation options for the [Input].
  final InputOptions options;

  @override
  State<Input> createState() => _InputState();
}

/// [Input] widget state.
class _InputState extends State<Input> with AudioRecorderMixin {
  Timer? _timer;
  int _recordDuration = 0;
  bool _isRecording = false;
  String audioExtension = '.wav';

  late final AudioRecorder record;
  StreamSubscription<RecordState>? _recordSub;
  RecordState _recordState = RecordState.stop;
  StreamSubscription<Amplitude>? _amplitudeSub;
  Amplitude? _amplitude;

  @override
  void initState() {
    _textController =
        widget.options.textEditingController ?? InputTextFieldController();
    _handleSendButtonVisibilityModeChange();
    record = AudioRecorder();

    _recordSub = record.onStateChanged().listen((recordState) {
      _updateRecordState(recordState);
    });
    _amplitudeSub = record
        .onAmplitudeChanged(const Duration(milliseconds: 300))
        .listen((amp) {
      setState(() => _amplitude = amp);
    });

    super.initState();
  }

  void _updateRecordState(RecordState recordState) {
    setState(() => _recordState = recordState);

    switch (recordState) {
      case RecordState.pause:
        _timer?.cancel();
        break;
      case RecordState.record:
        _startTimer();
        break;
      case RecordState.stop:
        _timer?.cancel();
        break;
    }
  }

  Future<void> _start() async {
    try {
      setState(() {
        _isRecording = true;
        _recordDuration = 0;
      });
      if (await record.hasPermission()) {
        const encoder = AudioEncoder.aacLc;

        if (!await _isEncoderSupported(encoder)) {
          return;
        }

        final devs = await record.listInputDevices();
        debugPrint(devs.toString());

        const config = RecordConfig(encoder: encoder, numChannels: 1);

        // Record to file
        await recordFile(record, config);

        // Record to stream
        // await recordStream(_audioRecorder, config);

        _recordDuration = 0;
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          setState(() {
            _recordDuration++;
          });
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print(e);
      }
    }
  }

  void _startTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      setState(() => _recordDuration++);
    });
  }

  Future<bool> _isEncoderSupported(AudioEncoder encoder) async {
    final isSupported = await record.isEncoderSupported(
      encoder,
    );

    if (!isSupported) {
      debugPrint('${encoder.name} is not supported on this platform.');
      debugPrint('Supported encoders are:');

      for (final e in AudioEncoder.values) {
        if (await record.isEncoderSupported(e)) {
          debugPrint('- ${e.name}');
        }
      }
    }

    return isSupported;
  }

  // void _startRecording() async {
  //   final viewModel = context.read(ProviderService.keyboardProvider);
  //   viewModel.isKeyboardVisible = false;
  //   viewModel.setState();
  //   setState(() {
  //     _isRecording = true;
  //     _recordDuration = 0;
  //   });
  //   String audioRecordId = DateTime.now().millisecondsSinceEpoch.toString();
  //
  //   String dir = (await getApplicationDocumentsDirectory()).path;
  //   // String dir = (await getTemporaryDirectory()).path;
  //   final String filePath = '$dir/$audioRecordId$audioExtension';
  //   print(filePath);
  //   final dev =await  record.listInputDevices();
  //   print(dev);
  //   _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
  //     setState(() {
  //       _recordDuration++;
  //     });
  //   });
  //   //
  //   await record.start(
  //     const RecordConfig(),
  //     path: filePath,
  //   );
  // }

  void _stopRecording() async {
    if (_timer != null) {
      _timer!.cancel();
    }

    setState(() {
      _isRecording = false;
    });
    await record.stop();
  }

  late final _inputFocusNode = FocusNode(
    onKeyEvent: (node, event) {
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
      } else {
        return KeyEventResult.ignored;
      }
    },
  );

  bool _sendButtonVisible = false;
  late TextEditingController _textController;

  void _handleSendButtonVisibilityModeChange() {
    _textController.removeListener(_handleTextControllerChange);
    if (widget.options.sendButtonVisibilityMode ==
        SendButtonVisibilityMode.hidden) {
      _sendButtonVisible = false;
    } else if (widget.options.sendButtonVisibilityMode ==
        SendButtonVisibilityMode.editing) {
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

  void _handleVoiceSendPressed() async {
    if (_timer != null) {
      _timer!.cancel();
    }

    /// for the time being
    const user = types.User(
      id: '82091008-a484-4a89-ae75-a22bf8d6f3ac',
    );
    setState(() {
      _isRecording = false;
    });

    final path = await record.stop();

    final voiceMessage = types.AudioMessage(
        author: user,
        duration: Duration(milliseconds: _recordDuration),
        id: '',
        name: '',
        mimeType: "audio/m4a",
        size: 1000,
        uri: path ?? "");

    widget.onVoiceSendPressed(voiceMessage);
  }

  void _handleTextControllerChange() {
    setState(() {
      _sendButtonVisible = _textController.text.trim() != '';
    });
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
          surfaceTintColor:
              InheritedChatTheme.of(context).theme.inputSurfaceTintColor,
          elevation: InheritedChatTheme.of(context).theme.inputElevation,
          child: Column(
            children: [
              Container(
                decoration: InheritedChatTheme.of(context)
                    .theme
                    .inputContainerDecoration,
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
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: _stopRecording,
                                  icon: const Icon(Icons.stop_circle_rounded,
                                      color: secondary),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Message recording...',
                                      style: InheritedChatTheme.of(context)
                                          .theme
                                          .inputTextStyle
                                          .copyWith(
                                            color:
                                                InheritedChatTheme.of(context)
                                                    .theme
                                                    .inputTextColor,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$_recordDuration seconds',
                                      style: InheritedChatTheme.of(context)
                                          .theme
                                          .inputTextStyle
                                          .copyWith(
                                            color:
                                                InheritedChatTheme.of(context)
                                                    .theme
                                                    .inputTextColor,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                              ],
                            )
                          : Padding(
                              padding: textPadding,
                              child: TextField(
                                enabled: widget.options.enabled,
                                autocorrect: widget.options.autocorrect,
                                autofocus: widget.options.autofocus,
                                enableSuggestions:
                                    widget.options.enableSuggestions,
                                controller: _textController,
                                cursorColor: InheritedChatTheme.of(context)
                                    .theme
                                    .inputTextCursorColor,
                                decoration: InheritedChatTheme.of(context)
                                    .theme
                                    .inputTextDecoration
                                    .copyWith(
                                      hintStyle: InheritedChatTheme.of(context)
                                          .theme
                                          .inputTextStyle
                                          .copyWith(
                                            color:
                                                InheritedChatTheme.of(context)
                                                    .theme
                                                    .inputTextColor
                                                    .withOpacity(0.5),
                                          ),
                                      hintText: InheritedL10n.of(context)
                                          .l10n
                                          .inputPlaceholder,
                                    ),
                                focusNode: _inputFocusNode,
                                keyboardType: widget.options.keyboardType,
                                maxLines: 5,
                                minLines: 1,
                                onChanged: widget.options.onTextChanged,
                                onTap: () {
                                  viewModel.isKeyboardVisible = true;
                                  viewModel.controllerKeyboard =
                                      _textController;
                                  viewModel.setState();
                                },
                                style: InheritedChatTheme.of(context)
                                    .theme
                                    .inputTextStyle
                                    .copyWith(
                                      color: InheritedChatTheme.of(context)
                                          .theme
                                          .inputTextColor,
                                    ),
                                textCapitalization:
                                    TextCapitalization.sentences,
                              ),
                            ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight:
                            buttonPadding.bottom + buttonPadding.top + 24,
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
                                onPressed: _start,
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

              /// TODO:
              // if (viewModel.isKeyboardVisible)
              //   Align(
              //     alignment: Alignment.bottomCenter,
              //     child: SizedBox(
              //       height: 182,
              //       child: KeyboardAux(
              //         languageChangeCallback: () {
              //           viewModel.showSelectionDialog();
              //         },
              //         focus: _inputFocusNode,
              //         controller: viewModel.controllerKeyboard,
              //         typeLayout: viewModel.typeLayout,
              //         keyboardLanguage: viewModel.userLanguage,
              //       ),
              //     ),
              //   ),
            ],
          ),
        ),
      ),
    );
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
    if (_timer != null) {
      _timer!.cancel();
    }
    record.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final viewModel = ref.watch(ProviderService.keyboardProvider);

      return GestureDetector(
        onTap: () => _inputFocusNode.requestFocus(),
        child: _inputBuilder(viewModel),
      );
    });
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

  /// Controls the [Input] clear behavior. Defaults to [InputClearMode.always].
  final InputClearMode inputClearMode;

  /// Controls the [Input] keyboard type. Defaults to [TextInputType.multiline].
  final TextInputType keyboardType;

  /// Will be called whenever the text inside [TextField] changes.
  final void Function(String)? onTextChanged;

  /// Will be called on [TextField] tap.
  final VoidCallback? onTextFieldTap;

  /// Controls the visibility behavior of the [SendButton] based on the
  /// [TextField] state inside the [Input] widget.
  /// Defaults to [SendButtonVisibilityMode.editing].
  final SendButtonVisibilityMode sendButtonVisibilityMode;

  /// Custom [TextEditingController]. If not provided, defaults to the
  /// [InputTextFieldController], which extends [TextEditingController] and has
  /// additional fatures like markdown support. If you want to keep additional
  /// features but still need some methods from the default [TextEditingController],
  /// you can create your own [InputTextFieldController] (imported from this lib)
  /// and pass it here.
  final TextEditingController? textEditingController;

  /// Controls the [TextInput] autocorrect behavior. Defaults to [true].
  final bool autocorrect;

  /// Whether [TextInput] should have focus. Defaults to [false].
  final bool autofocus;

  /// Controls the [TextInput] enableSuggestions behavior. Defaults to [true].
  final bool enableSuggestions;

  /// Controls the [TextInput] enabled behavior. Defaults to [true].
  final bool enabled;

  /// Controls the [Input] usesSafeArea behavior. Defaults to [true].
  final bool usesSafeArea;
}
