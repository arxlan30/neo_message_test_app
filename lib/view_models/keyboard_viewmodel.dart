import 'package:flutter/material.dart';
import 'package:neo_messaging_app/features/keyboard/virtual_keyboard_custom_layout_onex.dart';
import '../architecture/base_view_model.dart';
import '../services/state_service.dart';
import '../../../utils/hunspell_bindings.dart';

class KeyboardViewModel extends BaseViewModel {
  // Holds the text that user typed.
  String text = '';

  // True if shift enabled.
  bool shiftEnabled = false;

  // is true will show the numeric keyboard.
  bool isNumericMode = false;

  late final HunspellFFI _hunspell;

  // necessary to maintain the focus and to insert letters in the
  // middle of the string.
  TextEditingController controllerField01 = TextEditingController();
  TextEditingController controllerField02 = TextEditingController();
  TextEditingController controllerField03 = TextEditingController();
  TextEditingController controllerField05 = TextEditingController();

  // key variables to utilize the keyboard with the class KeyboardAux
  var isKeyboardVisible = false;
  var controllerKeyboard = TextEditingController();
  TextEditingController searchTextController = TextEditingController();
  FocusNode searchFocusNode = FocusNode();
  // custom sumit half specify keyboard default language layout
  TypeLayout typeLayout = TypeLayout.alphabet;

  // custom sumit
  late String userLanguage = "english";

  // custom ends
  List<String> suggestions = [];
  String currentWord = '';

  void showSelectionDialog() {
    showDialog(
      context: StateService.context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Select Language'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                horizontalTitleGap: 0,
                contentPadding: EdgeInsets.zero,
                title: const Text(' English Language '),
                onTap: () {
                  typeLayout = TypeLayout.alphabet;
                  userLanguage = "english";
                  isKeyboardVisible = true;
                  setState();
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void updateSuggestions() {
    print("ss");
    print(controllerKeyboard.text);
    final text = controllerKeyboard.text;
    final selection = controllerKeyboard.selection;
    final start = text.lastIndexOf(RegExp(r'\s'), selection.start - 1) + 1;
    final _currentWord = text.substring(start, selection.start);

    print(_hunspell.checkSpelling(text));
    currentWord = _currentWord;
    print(currentWord);
    suggestions = _hunspell.suggestSpelling(currentWord);
    setState();
  }

  void replaceTextWithSuggestion(String suggestion) {
    final text = controllerKeyboard.text;
    final selection = controllerKeyboard.selection;
    final start = text.lastIndexOf(RegExp(r'\s'), selection.start - 1) + 1;
    final end = selection.start;
    final newText = text.replaceRange(start, end, suggestion);

    controllerKeyboard.text = newText + " ";
    controllerKeyboard.selection =
        TextSelection.collapsed(offset: start + suggestion.length);
    suggestions = [];
    setState();
  }

  @override
  void callDispose() {
    controllerKeyboard.removeListener(updateSuggestions);

  }

  @override
  void callInitState() {
    controllerKeyboard.addListener(updateSuggestions);
    _hunspell =
        HunspellFFI('assets/hunspell/en_US.aff', 'assets/hunspell/en_US.dic');
  }
}
