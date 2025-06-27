import 'dart:developer';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/features/chat_app_ui/chat_main_page.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/widgets/snack_bar.dart';
import '../models/chat_models/chat_model.dart';

class ConversationList extends StatefulWidget {
  final ChatModel chat;

  ConversationList({required this.chat});

  @override
  _ConversationListState createState() => _ConversationListState();
}

class _ConversationListState extends State<ConversationList> {
  @override
  Widget build(BuildContext context) {
    ChatParticipant otherParticipant = widget.chat.participants
        .where((e) => e.id != StateService.currentUser!.userId)
        .first;
    return GestureDetector(
      onTap: () {
        final viewModel = context.read(ProviderService.keyboardProvider);
        FocusScope.of(context).unfocus();

        viewModel.isKeyboardVisible = false;
        try {
          viewModel.searchTextController.clear();
          viewModel.controllerKeyboard.clear();
          viewModel.setState();
        } catch (e) {
          log(e.toString());
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatPage(
              chatUsers: widget.chat,
            ),
          ),
        );
      },
      child: Container(
        padding:
            const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 10),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Row(
                children: <Widget>[
                  ClipOval(
                    child: CachedNetworkImage(
                      imageUrl:
                      "${StateService.windowsIpAddress!.trim()}:8080/media?url=${otherParticipant.image.trim()}",
                      width: 40.r,
                      height: 40.r,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => CircularProgressIndicator(), // optional
                      errorWidget: (context, urlurl, error) {
                        print("object===");
                        print(error);
                        print(urlurl);
                        print("object===");
                        snackBar(error.toString(), "Error", ContentType.failure);

                        return Icon(Icons.error); // or fallback avatar
                      },
                    ),
                  ),
                  // CircleAvatar(
                  //   backgroundImage: CachedNetworkImageProvider(
                  //       "${StateService.windowsIpAddress!.trim()}:8080/media?url=${otherParticipant.image.trim()}"),
                  //   maxRadius: 25.r,
                  // ),
                  SizedBox(
                    width: 14.w,
                  ),
                  Expanded(
                    child: Container(
                      color: Colors.transparent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            otherParticipant.name,
                            style: const TextStyle(fontSize: 16),
                          ),
                          SizedBox(
                            height: 4.h,
                          ),
                          Row(
                            children: [
                              Text(
                                widget.chat.lastMessage,
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(
                                width: 10,
                              ),
                              widget.chat.unreadCount[
                                          StateService.currentUser!.userId] !=
                                      0
                                  ? Container(
                                      width: 20,
                                      height: 20,
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          widget
                                              .chat
                                              .unreadCount[StateService
                                                  .currentUser!.userId]
                                              .toString(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    )
                                  : const SizedBox(),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              context
                  .read(ProviderService.conversationChatProvider)
                  .formatChatDate(widget.chat.lastMessageTimestamp),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            )
          ],
        ),
      ),
    );
  }
}
