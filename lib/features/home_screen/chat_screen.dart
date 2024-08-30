import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/architecture/app_parent_widget.dart';
import 'package:neo_messaging_app/features/keyboard/virtual_keyboard_custom_layout_onex.dart';
import 'package:neo_messaging_app/models/chat_models/chat_user.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/widgets/conversation_list.dart';

import '../chat_app_ui/chat_main_page.dart';

class ChatScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(ProviderService.keyboardProvider);
    final homeViewModel = ref.watch(ProviderService.homeScreenProvider);

    return AppParentWidget(
        viewModel: homeViewModel,
        buildMethod: (context, ref) {
          return Scaffold(
            body: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: GestureDetector(
                  onTap: () {
                    viewModel.isKeyboardVisible = false;
                    viewModel.setState();
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.only(
                              left: 16, right: 16, top: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              const Text(
                                "Conversations",
                                style: TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.bold),
                              ),
                              GestureDetector(
                                onTap: () {
                                  viewModel.isKeyboardVisible = false;
                                  viewModel.searchTextController.clear();
                                  viewModel.controllerKeyboard.clear();
                                  viewModel.setState();
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const ChatPage(),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.only(
                                      left: 8, right: 8, top: 2, bottom: 2),
                                  height: 26.h,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(30),
                                    color: Colors.pink[50],
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.add,
                                        color: Colors.pink,
                                        size: 17.sp,
                                      ),
                                      SizedBox(
                                        width: 2.w,
                                      ),
                                      const Text(
                                        "Add New",
                                        style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding:
                            const EdgeInsets.only(top: 16, left: 16, right: 16),
                        child: TextField(
                          focusNode: viewModel.searchFocusNode,
                          decoration: InputDecoration(
                            hintText: "Search...",
                            hintStyle: TextStyle(color: Colors.grey.shade600),
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.grey.shade600,
                              size: 20,
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            contentPadding: const EdgeInsets.all(8),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade100)),
                          ),
                          controller: viewModel.searchTextController,
                          onTap: () {
                            viewModel.isKeyboardVisible = true;
                            viewModel.controllerKeyboard =
                                viewModel.searchTextController;
                            viewModel.setState();
                          },
                        ),
                      ),
                      ListView.builder(
                        itemCount: homeViewModel.filteredChatUsers.length,
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(top: 16),
                        physics: const NeverScrollableScrollPhysics(),
                        itemBuilder: (context, index) {
                          return ConversationList(
                            chatUsers: homeViewModel.filteredChatUsers[index],
                          );
                        },
                      ),
                    ],
                  )),
            ),
          );
        });
  }
}
