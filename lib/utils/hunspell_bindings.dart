import 'dart:ffi' as ffi;
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as path;

typedef HunspellCreateNative = ffi.Pointer<ffi.Void> Function(
    ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);
typedef HunspellCreate = ffi.Pointer<ffi.Void> Function(
    ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);

typedef HunspellSpellNative = ffi.Int32 Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<Utf8>);
typedef HunspellSpell = int Function(ffi.Pointer<ffi.Void>, ffi.Pointer<Utf8>);

typedef HunspellSuggestNative = ffi.Int32 Function(ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Pointer<ffi.Pointer<Utf8>>>, ffi.Pointer<Utf8>);
typedef HunspellSuggest = int Function(ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Pointer<ffi.Pointer<Utf8>>>, ffi.Pointer<Utf8>);

typedef HunspellFreeListNative = ffi.Void Function(ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Pointer<ffi.Pointer<Utf8>>>, ffi.Int32);
typedef HunspellFreeList = void Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Pointer<ffi.Pointer<Utf8>>>, int);

class HunspellFFI {
  late ffi.DynamicLibrary _dylib;
  late HunspellCreate _hunspellCreate;
  late HunspellSpell _hunspellSpell;
  late HunspellSuggest _hunspellSuggest;
  late HunspellFreeList _hunspellFreeList;
  late ffi.Pointer<ffi.Void> _hunspell;

  HunspellFFI(String affPath, String dicPath) {
    _dylib = ffi.DynamicLibrary.open(
        path.join(Directory.current.path, 'lib/libhunspell-1.7.so'));

    _hunspellCreate =
        _dylib.lookupFunction<HunspellCreateNative, HunspellCreate>(
            'Hunspell_create');

    _hunspellSpell = _dylib
        .lookupFunction<HunspellSpellNative, HunspellSpell>('Hunspell_spell');

    _hunspellSuggest =
        _dylib.lookupFunction<HunspellSuggestNative, HunspellSuggest>(
            'Hunspell_suggest');

    _hunspellFreeList =
        _dylib.lookupFunction<HunspellFreeListNative, HunspellFreeList>(
            'Hunspell_free_list');

    final affPointer = affPath.toNativeUtf8();
    final dicPointer = dicPath.toNativeUtf8();

    _hunspell = _hunspellCreate(affPointer, dicPointer);
    calloc.free(affPointer);
    calloc.free(dicPointer);
  }

  bool checkSpelling(String word) {
    final wordPointer = word.toNativeUtf8();
    final result = _hunspellSpell(_hunspell, wordPointer);
    calloc.free(wordPointer);
    return result != 0;
  }

  List<String> suggestSpelling(String word) {
    List<String> suggestions = [];
    using((Arena arena) {
      final wordPointer = word.toNativeUtf8(allocator: arena);
      final suggestionsPointer = arena<ffi.Pointer<ffi.Pointer<Utf8>>>();

      final suggestionCount =
          _hunspellSuggest(_hunspell, suggestionsPointer, wordPointer);

      if (suggestionCount > 0) {
        suggestions = List<String>.generate(suggestionCount, (index) {
          return suggestionsPointer[0][index].toDartString();
        });

        _hunspellFreeList(_hunspell, suggestionsPointer, suggestionCount);
        print(suggestions);
        return suggestions;
      }
    });

    return suggestions;
  }
}
