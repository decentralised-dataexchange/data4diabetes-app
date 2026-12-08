import 'package:Data4Diabetes/app/core/wallet/wallet_settings.dart';
import 'dart:ui';

import 'package:Data4Diabetes/app/LanguageSupport.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/app/bindings/initial_binding.dart';
import '/app/core/values/app_colors.dart';
import '/app/routes/app_pages.dart';
import '/flavors/build_config.dart';
import '/flavors/env_config.dart';
import 'Constants/privacy_dashboard.dart';

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final EnvConfig _envConfig = BuildConfig.instance.config;
  Locale? _locale;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _initLocale();
    _initPrivacyDashboard();
    // initialize wallet
    WalletSettings.initWallet().then((_) => WalletSettings.checkWalletStatus());
  }

  Future<void> _initLocale() async {
    SharedPreferences _prefs = await SharedPreferences.getInstance();
    List<Locale> supportedLanguages = _getSupportedLocal();
    bool isSupported(String? code) =>
        code != null && supportedLanguages.contains(Locale(code));

    // First install: take the phone's language if the app has it, else
    // English. After that the language chosen in the app is kept.
    String? langCode = _prefs.getString('languageCode');
    if (!isSupported(langCode)) {
      String deviceCode = window.locale.languageCode;
      langCode = isSupported(deviceCode) ? deviceCode : 'en';
      await setLocale(langCode);
    }
    setState(() {
      _locale = Locale(langCode!);
    });
  }

  @override
  Widget build(BuildContext context) {
    //SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [ SystemUiOverlay.bottom]);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        systemNavigationBarColor: AppColors.pageBackground,
      ),
    );
    getLocale().then((value) {
      var platform = const MethodChannel('io.igrant.data4diabetes.channel');
      platform.invokeMethod('SetLanguage', {"code": value});
    });

    return GetMaterialApp(
      title: _envConfig.appName,
      initialRoute: AppPages.INITIAL,
      initialBinding: InitialBinding(),
      getPages: AppPages.routes,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      locale: _locale,
      supportedLocales: _getSupportedLocal(),
      theme: ThemeData(
        primarySwatch: AppColors.colorPrimarySwatch,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        brightness: Brightness.light,
        primaryColor: AppColors.colorPrimary,
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            textStyle: const TextStyle(
              color: Colors.white,
              fontSize: 20.0,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        fontFamily: 'Roboto',
      ),
      debugShowCheckedModeBanner: false,
    );
  }

  List<Locale> _getSupportedLocal() {
    return [
      const Locale('en', ''),
      const Locale('sv', ''),
    ];
  }

  void _initPrivacyDashboard() async {
    SharedPreferences _prefs = await SharedPreferences.getInstance();
    // Follow the build's key, unless Developer Options set a different one
    var buildKey = PrivacyDashboard().apiKey;
    var storedKey = _prefs.getString('privacyDashboardApiKey');
    var lastBuildKey = _prefs.getString('privacyDashboardBuildApiKey');
    _prefs.setString('privacyDashboardBuildApiKey', buildKey);
    if (storedKey == null || lastBuildKey == null || storedKey == lastBuildKey) {
      _prefs.setString('privacyDashboardApiKey', PrivacyDashboard().apiKey);
      _prefs.setString('privacyDashboardbaseUrl', PrivacyDashboard().baseUrl);
      _prefs.setString('privacyDashboardorgId', PrivacyDashboard().organisationId);
    }
  }
}
