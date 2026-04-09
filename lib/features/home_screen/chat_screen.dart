import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/architecture/app_parent_widget.dart';
import 'package:neo_messaging_app/services/api_service.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/widgets/conversation_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../distriubuted_files/distributed_network_sharing_screen.dart';

import '../../services/state_service.dart';
import '../../widgets/pop_up_connection.dart';
import '../../widgets/snack_bar.dart';

class ChatScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(ProviderService.keyboardProvider);
    final viewModelChat = ref.watch(ProviderService.conversationChatProvider);
    final homeViewModel = ref.watch(ProviderService.homeScreenProvider);

    final sortedList = List.from(
      viewModelChat.conversations,
    )..sort((a, b) => b.lastMessageTimestamp
        .toDate()
        .compareTo(a.lastMessageTimestamp.toDate()));
    return AppParentWidget(
        viewModel: homeViewModel,
        buildMethod: (context, ref) {
          return GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();

              viewModelChat.getChatsConversation(context);
            },
            child: Scaffold(
              floatingActionButton: !viewModelChat.usbCheck ||
                      !viewModelChat.connectionResponse
                  ? FloatingActionButton.extended(
                      onPressed: () {
                        showNeoCodeDialog(context, (code) async {
                          StateService.windowsIpAddress =
                              "http://192.168.$code";
                          try {
                            if (viewModelChat.usbCheck) {
                              final response =
                                  await ApiService.isConnectionAvailable(
                                '${StateService.windowsIpAddress!.trim()}:8080',
                              );

                              if (response == false) {
                                final response =
                                    await ApiService.isConnectionAvailable(
                                  'http://10.13.$code:8080',
                                );
                                if (response) {
                                  StateService.windowsIpAddress = StateService
                                      .windowsIpAddress2 = "http://10.13.$code";

                                  viewModelChat.connectionResponse = true;
                                  snackBar("Connection Resumed Successfully",
                                      "Success", ContentType.success);
                                } else {

                                  snackBar("You entering wrong code", "Error",
                                      ContentType.failure);
                                }
                              } else {
                                if (response) {
                                  viewModelChat.connectionResponse = true;
                                  snackBar("Connection Resumed Successfully",
                                      "Success", ContentType.success);
                                } else {

                                  snackBar("You entering wrong code", "Error",
                                      ContentType.failure);
                                }
                              }
                            } else {
                              StateService.pop();

                              snackBar(
                                  "Connect your NEO device with windows app",
                                  "Error",
                                  ContentType.failure);
                            }
                          } catch (e) {
                            StateService.pop();
                          }
                        });
                        viewModelChat.setState();
                      },
                      label: const Text(
                        "Connect",
                        style: TextStyle(
                          color: Colors.white, // White text
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      icon: const Icon(
                        Icons.cable,
                        color: Colors.white, // White icon
                      ),
                      backgroundColor: Colors.red,
                      // Red background
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(30), // Rounded (pill-shaped)
                      ),
                    )
                  : const SizedBox(),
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
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    // viewModel.isKeyboardVisible = false;
                                    // viewModel.searchTextController.clear();
                                    // viewModel.controllerKeyboard.clear();
                                    // viewModel.setState();
                                    // viewModelChat.getChatsConversation(context);
                                    // homeViewModel.onItemTapped(1);
                                    // FocusScope.of(context).unfocus();

                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const DistributedNetworkSharingScreen(),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.only(
                                        left: 8, right: 10, top: 5, bottom: 5),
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
                                          "Share File",
                                          style: TextStyle(
                                              fontSize: 12,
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
                          padding: const EdgeInsets.only(
                              top: 16, left: 16, right: 16),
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
                            onChanged: (e) {
                              viewModelChat.filterSearchResults(e);
                            },
                            onTap: () {
                              viewModel.isKeyboardVisible = true;
                              viewModel.controllerKeyboard =
                                  viewModel.searchTextController;
                              viewModel.setState();
                            },
                          ),
                        ),
                        // viewModelChat.loader
                        //     ? const Center(child: CircularProgressIndicator())
                        //     :
                        ListView.builder(
                          itemCount:
                              viewModel.searchTextController.text.isNotEmpty
                                  ? viewModelChat.filteredChatUsers.length
                                  : sortedList.length,
                          shrinkWrap: true,
                          padding: const EdgeInsets.only(top: 16),
                          physics: const NeverScrollableScrollPhysics(),
                          itemBuilder: (context, index) {
                            return ConversationList(
                              chat:
                                  viewModel.searchTextController.text.isNotEmpty
                                      ? viewModelChat.filteredChatUsers[index]
                                      : sortedList[index],
                            );
                          },
                        )
                      ],
                    )),
              ),
            ),
          );
        });
  }
}
