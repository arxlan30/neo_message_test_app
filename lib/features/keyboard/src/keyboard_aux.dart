part of virtual_keyboard_custom_layout_onex;

// ignore: must_be_immutable
class KeyboardAux extends StatefulWidget {
  final TextEditingController? controller;
  final VirtualKeyboardType typeKeyboard;
  TypeLayout typeLayout;
  final bool alwaysCaps;
  String text = "";
  FocusNode? focus;
  final VoidCallback? languageChangeCallback;

  final VoidCallback? onKeyPressFunction;

  // custom sumit
  String? keyboardLanguage = 'english';

  // custom end
  KeyboardAux(
      {Key? key,
      this.alwaysCaps = false,
      this.controller,
      this.focus,
      this.onKeyPressFunction,
      this.typeLayout = TypeLayout.alphaEmail,
      this.keyboardLanguage,
      this.typeKeyboard = VirtualKeyboardType.Custom,
      this.languageChangeCallback})
      : super(key: key);

  @override
  State<KeyboardAux> createState() => _KeyboardAuxState();
}

bool shiftEnabled = true;

class _KeyboardAuxState extends State<KeyboardAux> {
// Function to check the screen orientation
  bool isLandscape(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.landscape;
  }

  @override
  Widget build(BuildContext context) {
    final keyboardProvider = context.read(ProviderService.keyboardProvider);

    return GestureDetector(
      onTap: () {},
      child: Container(
        color: backgroundColor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // SizedBox(
            //   height: 33.h,
            //   child: SuggestionsBar(
            //     suggestions: keyboardProvider.suggestions,
            //     onSuggestionSelected: (e){
            //       keyboardProvider.replaceTextWithSuggestion(e);
            //     },
            //     currentWord: keyboardProvider.currentWord,
            //   ),
            // ),
            Expanded(
              child: VirtualKeyboard(
                  height: isLandscape(context)
                      ? MediaQuery.of(context).size.height *
                          0.6 // Landscape mode
                      : MediaQuery.of(context).size.height * 0.33,
                  // Portrait mode
                  width: MediaQuery.of(context).size.width,
                  fontSize: 20,
                  textColor: Colors.white,
                  keyboardLanguage: widget.keyboardLanguage,
                  textController: widget.controller,
                  defaultLayouts: const [
                    VirtualKeyboardDefaultLayouts.English,
                  ],
                  alwaysCaps: widget.alwaysCaps,
                  borderColor: const Color.fromARGB(255, 151, 151, 151),
                  type: widget.typeKeyboard,
                  keys: (widget.typeKeyboard == VirtualKeyboardType.Custom)
                      ? widget.typeLayout.keyboard
                      : [],
                  onKeyPress: onKeyPress,
                  spaceLongPressCallback: widget.languageChangeCallback),
            ),
          ],
        ),
      ),
    );
  }

  onKeyPress(VirtualKeyboardKey key) {
    if (widget.onKeyPressFunction != null) {
      widget.onKeyPressFunction!();
    }
    if (!widget.focus!.hasFocus) {
      widget.focus!.requestFocus();
    }
    if (key.keyType == VirtualKeyboardKeyType.String) {
      widget.text = widget.text + (shiftEnabled ? key.capsText! : key.text!);
    } else if (key.keyType == VirtualKeyboardKeyType.Action) {
      switch (key.action) {
        case VirtualKeyboardKeyAction.Backspace:
          if (widget.text.isEmpty) return;
          widget.text = widget.text.substring(0, widget.text.length - 1);
          break;
        case VirtualKeyboardKeyAction.Return:
          // widget.text = '${widget.text}\n';
          return widget.text;
          break;
        // custom sumit
        case VirtualKeyboardKeyAction.NumbersAndSymbols:
          if (widget.typeLayout == TypeLayout.alphabet) {
            context.read(ProviderService.keyboardProvider).typeLayout =
                TypeLayout.alphaEmail;
            widget.typeLayout = TypeLayout.alphaEmail;
          } else if (widget.typeLayout == TypeLayout.alphaEmail) {
            context.read(ProviderService.keyboardProvider).typeLayout =
                TypeLayout.alphabet;
            context.read(ProviderService.keyboardProvider).setState();
            widget.typeLayout = TypeLayout.alphabet;
          }

        // custom end
        case VirtualKeyboardKeyAction.Space:
          widget.text = widget.text + key.text!;
          break;
        case VirtualKeyboardKeyAction.Shift:
          // shiftEnabled = !shiftEnabled;
          break;
        default:
      }
      setState(() {});
    }
    // Update the screen
  }
}
