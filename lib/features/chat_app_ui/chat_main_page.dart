import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:flutter_chat_types/flutter_chat_types.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/chat.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/file_picker_screen.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/message/pdf_reader.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/message/video_message.dart';
import 'package:neo_messaging_app/models/chat_models/chat_user.dart';
import 'package:neo_messaging_app/models/chat_models/message_model.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/test3.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';
import '../../models/chat_models/chat_model.dart';

class ChatPage extends ConsumerStatefulWidget {
  final ChatModel chatUsers;

  ChatPage({super.key, required this.chatUsers});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  List<types.Message> _messages = [];

  types.User _user() {
    return types.User(
      id: StateService.currentUser!.userId!,
      firstName: StateService.currentUser!.name,
      lastName: "",
    );
  }

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMessages();

      _timer = Timer.periodic(const Duration(seconds: 3), (_) {
        _loadBackgroundMessages();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // cancel background polling when screen closes
    super.dispose();
  }

  Future<void> _addMessage(types.Message message) async {
    setState(() {
      _messages.insert(0, message);
    });

    final otherParticipant = widget.chatUsers.participants.firstWhere(
        (participant) => participant.id != StateService.currentUser!.userId!);

    if (message.type == MessageType.text) {
      await ref.read(ProviderService.chatProvider).sendMessage(
          receiver: otherParticipant,
          message: MessageModel(
              messageId: '',
              senderId: StateService.currentUser!.userId!,
              receiverId: otherParticipant.id,
              message: message,
              timestamp: Timestamp.now(),
              type: message.type.toString(),
              status: "delivered"),
          chatId: widget.chatUsers.chatId);
    } else {
      await ref.read(ProviderService.chatProvider).sendMessage(
          receiver: otherParticipant,
          message: MessageModel(
              messageId: '',
              senderId: StateService.currentUser!.userId!,
              receiverId: otherParticipant.id,
              message: message,
              timestamp: Timestamp.now(),
              type: message.type.toString(),
              status: "delivered"),
          chatId: widget.chatUsers.chatId);
    }
  }

  Future<void> openAssetFile(String assetPath) async {
    try {
      await OpenFilex.open(assetPath);
    } catch (e) {
      print("Error opening asset file: $e");
    }
  }

  void _handleAttachmentPressed() {
    final viewModel = context.read(ProviderService.keyboardProvider);
    viewModel.isKeyboardVisible = false;
    viewModel.setState();
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: SizedBox(
          height: 235,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _handleImageSelection();
                  },
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('Photo'),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _handleVideoSelection();
                  },
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('Video'),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _handleFileSelection();
                  },
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('File'),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('Cancel'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleFileSelection() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );
    if (result != null && result.files.single.path != null) {
      bool shouldSend = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FilePickerPreviewScreen(
              selectedFile: File(result.files.single.path!)),
        ),
      );
      if (shouldSend) {
        final mimeType = lookupMimeType(result.files.single.path!);
        var message;
        if (mimeType != null) {
          if (mimeType.startsWith('image/')) {
            message = types.ImageMessage(
              author: _user(),
              createdAt: DateTime.now().millisecondsSinceEpoch,
              id: const Uuid().v4(),
              name: result.files.single.name,
              size: result.files.single.size,
              type: MessageType.image,
              uri: result.files.single.path!,
            );
          } else if (mimeType.startsWith('video/')) {
            message = types.VideoMessage(
                author: _user(),
                createdAt: DateTime.now().millisecondsSinceEpoch,
                id: const Uuid().v4(),
                name: result.files.single.name,
                size: result.files.single.size,
                uri: result.files.single.path!,
                type: MessageType.video);
          } else {
            message = types.FileMessage(
              author: _user(),
              createdAt: DateTime.now().millisecondsSinceEpoch,
              id: const Uuid().v4(),
              mimeType: lookupMimeType(result.files.single.path!),
              name: result.files.single.name,
              size: result.files.single.size,
              uri: result.files.single.path!,
            );
          }
        } else {
          print('Could not detect file type.');
        }

        _addMessage(message);
      }
    }
  }

  void _handleImageSelection() async {
    final result = await ImagePicker().pickImage(
      imageQuality: 70,
      maxWidth: 1440,
      source: ImageSource.gallery,
    );

    if (result != null) {
      bool shouldSend = await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => FilePickerPreviewScreen(
                  selectedFile: File(result.path),
                )),
      );
      if (shouldSend) {
        final bytes = await result.readAsBytes();
        final image = await decodeImageFromList(bytes);

        final message = types.ImageMessage(
          author: _user(),
          createdAt: DateTime.now().millisecondsSinceEpoch,
          height: image.height.toDouble(),
          id: const Uuid().v4(),
          name: result.name,
          size: bytes.length,
          uri: result.path,
          width: image.width.toDouble(),
        );

        // String encryptionKey = 'my32charactersupersecurekey!';
        //
        // String encryptedFilePath =    await encryptFile(File(result!.path), encryptionKey);
        // String decryptedFilePath = await decryptFile(File(encryptedFilePath), encryptionKey);

        _addMessage(message);
      }
    }
  }

  void _handleVideoSelection() async {
    final result = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
    );
    if (result != null) {
      bool shouldSend = await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => FilePickerPreviewScreen(
                  selectedFile: File(result.path),
                )),
      );
      if (shouldSend) {
        final bytes = await result.readAsBytes();
        // final image = await decodeImageFromList(bytes);

        final message = types.VideoMessage(
            author: _user(),
            createdAt: DateTime.now().millisecondsSinceEpoch,
            id: const Uuid().v4(),
            name: result.name,
            size: bytes.length,
            uri: result.path,
            type: MessageType.video);

        _addMessage(message);
      }
    }
  }

  void _handleMessageTap(BuildContext _, types.Message message) async {
    if (message is types.FileMessage) {
      var localPath = message.uri;
      if (message.uri.startsWith('http')) {
        try {
          final index =
              _messages.indexWhere((element) => element.id == message.id);
          final updatedMessage =
              (_messages[index] as types.FileMessage).copyWith(
            isLoading: true,
          );

          setState(() {
            _messages[index] = updatedMessage;
          });

          final client = http.Client();
          final request = await client.get(Uri.parse(
              "${StateService.windowsIpAddress!.trim()}:8080/media?url=${message.uri}"));
          final bytes = request.bodyBytes;
          final documentsDir = (await getApplicationDocumentsDirectory()).path;
          localPath = '$documentsDir/${message.name}';

          if (!File(localPath).existsSync()) {
            final file = File(localPath);
            await file.writeAsBytes(bytes);
          }
        } finally {
          final index =
              _messages.indexWhere((element) => element.id == message.id);
          final updatedMessage =
              (_messages[index] as types.FileMessage).copyWith(
            isLoading: null,
          );

          setState(() {
            _messages[index] = updatedMessage;
          });
        }
      }
      try {
        if (message.uri.endsWith('.pdf')) {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => PdfReader(
                      path: message.uri,
                    )),
          );
        } else {
          openAssetFile(
            localPath,
          );
        }
      } catch (e) {
        openAssetFile(
          localPath,
        );

        // await OpenFilex.open(localPath);
      }
    } else if (message is types.VideoMessage) {
      // await OpenFilex.open(message.uri);

      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => VideoScreen(
                  video: message.uri,
                )),
      );
    } else {
      if (message is types.TextMessage) {
        var text = message.text;
        RegExp urlPattern = RegExp(
          r'(https?:\/\/[^\s]+)',
          caseSensitive: false,
        );

        // Find all matches in the text
        Iterable<RegExpMatch> matches = urlPattern.allMatches(text);

        // Extract the first URL found, if any
        if (matches.isNotEmpty) {
          String url = matches.first.group(0)!;
          _launchUrl(url);
        }
      }
    }
  }

  Future<void> _launchUrl(String url) async {
    print(url);
    if (!await launchUrl(Uri.parse(url))) {
      throw Exception('Could not launch $url');
    }
  }

  void _handlePreviewDataFetched(
    types.TextMessage message,
    types.PreviewData previewData,
  ) {
    final index = _messages.indexWhere((element) => element.id == message.id);
    final updatedMessage = (_messages[index] as types.TextMessage).copyWith(
      previewData: previewData,
    );

    setState(() {
      _messages[index] = updatedMessage;
    });
  }

  void _handleSendPressed(types.PartialText message) {
    final textMessage = types.TextMessage(
      author: _user(),
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: const Uuid().v4(),
      text: message.text,
    );
    _addMessage(textMessage);
  }

  void _handleVoiceSendPressed(types.AudioMessage message) {
    final audioMessage = types.AudioMessage(
      author: _user(),
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: const Uuid().v4(),
      duration: message.duration,
      name: message.name,
      size: message.size,
      uri: message.uri,
    );

    _addMessage(audioMessage);
  }

  bool loader = false;

  void _loadMessages() async {
    setState(() {
      loader = true;
    });
    final messages = await ref.read(ProviderService.chatProvider).getChats(
        widget.chatUsers.chatId,
        widget.chatUsers.participants
            .where((e) => e.id != StateService.currentUser!.userId)
            .first);

    // final response = await rootBundle.loadString('assets/messages.json');
    //
    // final messages = (jsonDecode(response) as List)
    //     .map((e) => types.Message.fromJson(e))
    //     .toList();
    // messages.shuffle();

    setState(() {
      _messages.clear();
      // messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      for (int i = 0; i < messages.length; i++) {
        _messages.add(messages[i].message);
      }
      loader = false;
    });
  }

  void _loadBackgroundMessages() async {
    final messages = await ref.read(ProviderService.chatProvider).getChats(
        widget.chatUsers.chatId,
        widget.chatUsers.participants
            .where((e) => e.id != StateService.currentUser!.userId)
            .first);

    // final response = await rootBundle.loadString('assets/messages.json');
    //
    // final messages = (jsonDecode(response) as List)
    //     .map((e) => types.Message.fromJson(e))
    //     .toList();
    // messages.shuffle();
    if (!mounted) return; // widget disposed, skip setState

    setState(() {
      // _messages.clear();
      // messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      final existingIds = _messages.map((m) => m.id).toSet();
      for (final msg in messages) {
        final newMsg = msg.message;
        if (!existingIds.contains(newMsg.id)) {
          _messages.insert(0, newMsg);

          // ✅ Vibrate only if this message is from the OTHER participant
          // if (newMsg.author.id != StateService.currentUser!.userId) {
          //   _triggerVibration();
          // }
        }
      }
    });
  }

  // Future<void> _triggerVibration() async {
  //   HapticFeedback.vibrate(); // fallback
  // }

  @override
  Widget build(BuildContext context) {
    ChatParticipant otherParticipant = widget.chatUsers.participants
        .where((e) => e.id != StateService.currentUser!.userId)
        .first;
    return Scaffold(
      body: Chat(
        loader: loader,
        messages: _messages,
        chatUsers: ChatUsers(
            name: otherParticipant.name,
            message: widget.chatUsers.lastMessage,
            image: otherParticipant.image,
            time: "Now"),
        onVoiceSendPressed: _handleVoiceSendPressed,
        onAttachmentPressed: _handleAttachmentPressed,
        onMessageTap: _handleMessageTap,
        onPreviewDataFetched: _handlePreviewDataFetched,
        onSendPressed: _handleSendPressed,
        showUserAvatars: true,
        showUserNames: true,
        user: _user(),
      ),
    );
  }
}
