import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/architecture/app_parent_widget.dart';
import 'package:neo_messaging_app/constants/app_strings.dart';
import 'package:neo_messaging_app/features/keyboard/virtual_keyboard_custom_layout_onex.dart';
import 'package:neo_messaging_app/services/provider_service.dart';

class KeyboardScreen extends ConsumerWidget {
  const KeyboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(ProviderService.keyboardProvider);
    final orientation = MediaQuery.of(context).orientation;

    return AppParentWidget(
        viewModel: viewModel,
        buildMethod: (context, ref) {
          return GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
              viewModel.isKeyboardVisible = false;
              viewModel.setState();
            },
            child: Scaffold(
              appBar: AppBar(
                title: const Text(AppStrings.demoKeyboard),
                actions: [
                  IconButton(
                      onPressed: () {
                        viewModel.showSelectionDialog();
                      },
                      icon: const Icon(
                        Icons.one_k,
                      ))
                ],
              ),
              body: Stack(
                children: [
                  Center(
                    child: Column(
                      children: <Widget>[
                        TextFormField(
                          // To prevent overflow with android and ios native keyboard
                          keyboardType: TextInputType.none,
                          controller: viewModel.controllerField01,
                          maxLines: null,
                          minLines: null,
                          onTap: () {
                            viewModel.isKeyboardVisible = true;
                            viewModel.controllerKeyboard =
                                viewModel.controllerField01;
                            viewModel.setState();
                          },
                        ),
                        TextFormField(
                          keyboardType: TextInputType.none,
                          controller: viewModel.controllerField02,
                          maxLines: null,
                          minLines: null,
                          onTap: () {
                            viewModel.isKeyboardVisible = true;
                            viewModel.controllerKeyboard =
                                viewModel.controllerField02;
                            viewModel.setState();
                          },
                        ),
                        Expanded(
                          child: Container(),
                        ),
                      ],
                    ),
                  ),
                  //
                  //
                  //  special keyboard
                  //
                  //
                  if (viewModel.isKeyboardVisible)
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                        height:orientation == Orientation.portrait ?  182.h: 200.h,
                        child: KeyboardAux(
                          languageChangeCallback: () {
                            viewModel.showSelectionDialog();
                          },
                          controller: viewModel.controllerKeyboard,
                          typeLayout: viewModel.typeLayout,
                          keyboardLanguage: viewModel.userLanguage,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        });
  }
}
