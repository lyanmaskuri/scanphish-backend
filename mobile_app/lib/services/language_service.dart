import 'package:flutter/foundation.dart';

class LanguageService {
  // Global singleton
  static final LanguageService instance = LanguageService._internal();
  LanguageService._internal();

  final ValueNotifier<bool> isBm = ValueNotifier<bool>(false);

  bool get isMalay => isBm.value;

  void toggle() {
    isBm.value = !isBm.value;
  }

  void setMalay(bool value) {
    isBm.value = value;
  }

  String tr({required String en, required String ms}) {
    return isBm.value ? ms : en;
  }
}

