import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String LAGUAGE_CODE = 'languageCode';

Future<String> setLocale(String languageCode) async {
  SharedPreferences _prefs = await SharedPreferences.getInstance();
  await _prefs.setString(LAGUAGE_CODE, languageCode);
  var platform = const MethodChannel('io.igrant.data4diabetes.channel');
  platform.invokeMethod('SetLanguage', {
    "code": languageCode
  });

  return languageCode;
}

Future<String> getLocale() async {
  Locale deviceLocale = window.locale;
 var langCode = deviceLocale.languageCode;
  SharedPreferences _prefs = await SharedPreferences.getInstance();
  String languageCode = _prefs.getString(LAGUAGE_CODE) ??langCode;

  return languageCode;
}

const String ENGLISH = 'en';
const String SWEDISH = 'sv';

/// The languages of the app, the same as the Data Wallet SDK, each with its
/// name in that language for the language picker.
const Map<String, String> supportedLanguages = {
  'en': 'English',
  'sv': 'Svenska',
  'bg': 'Български',
  'da': 'Dansk',
  'de': 'Deutsch',
  'el': 'Ελληνικά',
  'es': 'Español',
  'et': 'Eesti',
  'fi': 'Suomi',
  'fr': 'Français',
  'it': 'Italiano',
  'nb': 'Norsk',
  'nl': 'Nederlands',
  'pl': 'Polski',
  'pt': 'Português',
  'ro': 'Română',
};

/// The name of a language in that language, or English when unknown.
String languageName(String? code) =>
    supportedLanguages[code] ?? supportedLanguages[ENGLISH]!;

Locale _locale(String languageCode) {
  switch (languageCode) {
    case ENGLISH:
      return Locale(ENGLISH, 'US');
    case SWEDISH:
      return Locale(SWEDISH, "SV");
    default:
      return Locale(ENGLISH, 'US');
  }
}
