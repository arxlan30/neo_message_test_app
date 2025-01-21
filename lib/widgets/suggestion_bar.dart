import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import '../services/provider_service.dart';


class SuggestionsBar extends ConsumerWidget {
  final List<String> suggestions;
  final Function(String) onSuggestionSelected;
  final String currentWord;

  const SuggestionsBar({
    super.key,
    required this.suggestions,
    required this.onSuggestionSelected,
    required this.currentWord,
  });

  @override
  Widget build(BuildContext context,WidgetRef ref) {
    final theme =ref.watch(ProviderService.keyboardThemeProvider).currentTheme;
    List<String> mySuggestions =
    suggestions.where((suggestion) => suggestion != currentWord).toList();
    String suggestion0;
    String suggestion1;
    try {
      suggestion0 = mySuggestions[0];
      suggestion1 = mySuggestions[1];
    } catch (e) {
      suggestion0 = '';
      suggestion1 = '';
    }
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(
        color: theme.buttonBackgroundColor,
        border: Border(
          bottom: BorderSide(width: 0.2, color: theme.borderColor),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildSuggestion(suggestion0, context),
          _buildSuggestion(currentWord, context),
          _buildSuggestion(suggestion1, context),
        ],
      ),
    );
  }

  _buildSuggestion(String suggestion, BuildContext context) {
    final theme =context.read(ProviderService.keyboardThemeProvider).currentTheme;

    // return SizedBox(
    //   height: double.infinity,
    //   width: MediaQuery.of(context).size.width / 3,
    //   child: TextButton(
    //     style: theme.textButtonStyle.copyWith(
    //       shape: WidgetStateProperty.resolveWith<RoundedRectangleBorder?>(
    //             (Set<WidgetState> states) {
    //           return RoundedRectangleBorder(
    //             borderRadius: BorderRadius.circular(0),
    //           );
    //         },
    //       ),
    //       backgroundColor: WidgetStateProperty.resolveWith<Color?>(
    //             (Set<WidgetState> states) {
    //           if (suggestion == currentWord && currentWord != '') {
    //             return theme
    //                 .highlightColor; // Color when the suggestion is the current word
    //           }
    //           return theme.buttonBackgroundColor
    //               .withOpacity(0); // Default color
    //         },
    //       ),
    //     ),
    //     onPressed:
    //     suggestion == '' ? null : () => onSuggestionSelected(suggestion),
    //     child: AutoSizeText(
    //       maxLines: 1,
    //       overflow: TextOverflow.ellipsis,
    //       suggestion,
    //       style: TextStyle(color: theme.buttonForegroundColor),
    //     ),
    //   ),
    // );
  }
}
