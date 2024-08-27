import 'package:flutter/material.dart';

import '../architecture/base_view_model.dart';

const padding = 0.0;
const borderRadius = 4.6;
const elevation = 3.0;

enum KeyboardThemeType {
  dark,
  light,
}

class KeyboardThemeViewmodel extends BaseViewModel {
  static final Map<KeyboardThemeType, KeyboardTheme> themes = {
    KeyboardThemeType.dark: DarkTheme(),
    KeyboardThemeType.light: LightTheme(),
  };

  static KeyboardThemeType _currentThemeType = KeyboardThemeType.dark;
  KeyboardTheme _currentTheme = themes[_currentThemeType]!;

  KeyboardTheme get currentTheme => _currentTheme;

  void setTheme(KeyboardThemeType themeType) {
    if (themes.containsKey(themeType)) {
      _currentThemeType = themeType;
      _currentTheme = themes[themeType]!;
      notifyListeners();
    }
  }

  KeyboardThemeType get currentThemeType => _currentThemeType;

  @override
  void callDispose() {
    // TODO: implement callDispose
  }

  @override
  void callInitState() {
    // TODO: implement callInitState
  }
}

abstract class KeyboardTheme {
  Color get buttonForegroundColor;
  Color get buttonBackgroundColor;
  Color get keyboardBackgroundColor;
  Color get borderColor;
  Color get highlightColor;
  Color get iconColor;
  Color get iconActiveColor;
  Color get overlayBackgroundColor;
  double get iconSize;

  ButtonStyle get textButtonStyle => TextButton.styleFrom(
    elevation: elevation,
    foregroundColor: buttonForegroundColor,
    backgroundColor: buttonBackgroundColor,
    padding: const EdgeInsets.all(padding),
    alignment: Alignment.center,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
    ),
  );

  ButtonStyle get iconButtonStyle => IconButton.styleFrom(
    elevation: elevation,
    foregroundColor: buttonForegroundColor,
    backgroundColor: buttonBackgroundColor,
    padding: const EdgeInsets.all(padding),
    alignment: Alignment.center,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
    ),
    iconSize: iconSize,
  );
}

class DarkTheme extends KeyboardTheme {
  @override
  Color get buttonForegroundColor => Colors.white;

  @override
  Color get buttonBackgroundColor => const Color.fromARGB(209, 20, 19, 19);

  @override
  Color get keyboardBackgroundColor => const Color.fromARGB(209, 122, 122, 122);

  @override
  Color get borderColor => const Color.fromARGB(133, 41, 40, 40);

  @override
  Color get highlightColor => Colors.orange;

  @override
  Color get iconColor => Colors.white;

  @override
  Color get iconActiveColor => Colors.orange;

  @override
  Color get overlayBackgroundColor => const Color.fromARGB(255, 33, 33, 33);

  @override
  double get iconSize => 15.0;
}

class LightTheme extends KeyboardTheme {
  @override
  Color get buttonForegroundColor => const Color.fromARGB(133, 41, 40, 40);

  @override
  Color get buttonBackgroundColor => Colors.white;

  @override
  Color get keyboardBackgroundColor => const Color.fromARGB(209, 255, 255, 255);

  @override
  Color get borderColor => Colors.grey;

  @override
  Color get highlightColor => Colors.orange;

  @override
  Color get iconColor => const Color.fromARGB(133, 41, 40, 40);

  @override
  Color get iconActiveColor => Colors.orange;

  @override
  Color get overlayBackgroundColor => const Color.fromARGB(255, 33, 33, 33);

  @override
  double get iconSize => 15.0;
}
