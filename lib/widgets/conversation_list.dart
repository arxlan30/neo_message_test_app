import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/features/chat_app_ui/chat_main_page.dart';
import 'package:neo_messaging_app/models/chat_models/chat_user.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';

class ConversationList extends StatefulWidget {
  final ChatUsers chatUsers;

  ConversationList({required this.chatUsers});

  @override
  _ConversationListState createState() => _ConversationListState();
}

class _ConversationListState extends State<ConversationList> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final viewModel = context.read(ProviderService.keyboardProvider);
        final homeViewModel = context.read(ProviderService.homeScreenProvider);

        viewModel.isKeyboardVisible = false;
        try {
          viewModel.searchTextController.clear();
          viewModel.controllerKeyboard.clear();
          homeViewModel.filteredChatUsers = chatUsers;
          homeViewModel.setState();
          viewModel.setState();
        } catch (e) {
          log(e.toString());
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatPage(
              chatUsers: widget.chatUsers,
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
                  CircleAvatar(
                    backgroundImage:

                        ///TODO: Will change it
                        AssetImage(
                      widget.chatUsers.image,
                    ),
                    maxRadius: 25.r,
                  ),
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
                            widget.chatUsers.name,
                            style: const TextStyle(fontSize: 16),
                          ),
                          SizedBox(
                            height: 4.h,
                          ),
                          Text(
                            widget.chatUsers.message,
                            style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              widget.chatUsers.time,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
