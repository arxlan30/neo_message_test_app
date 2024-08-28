import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/features/chat_app_ui/chat_main_page.dart';
import 'package:neo_messaging_app/models/chat_models/chat_user.dart';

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
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const ChatPage(),
          ),
        );
      },
      child: Container(
        padding:const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 10),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Row(
                children: <Widget>[
                   CircleAvatar(
                    backgroundImage: const NetworkImage("https://i.pravatar.cc/300?u=e52552f4-835d-4dbe-ba77-b076e659774d"),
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
                            style:const TextStyle(fontSize: 16),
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
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight:
                       FontWeight.bold
                      ),
            ),
          ],
        ),
      ),
    );
  }
}
