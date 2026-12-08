import 'package:Data4Diabetes/app/modules/settings/controllers/settings_controller.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../LanguageSupport.dart';
import '/app/core/base/base_controller.dart';

class LanguageController extends BaseController {
  RxString languageCode = ''.obs;

  @override
  void onInit() {
    super.onInit();
      languageCode.value = Get.locale?.languageCode ?? '';
  }
  void updateLanguage(BuildContext context, String code) async {
    setLocale(code);
    await Get.updateLocale(Locale(code));
    languageCode.value = code;
    final SettingsController sideMenuController = Get.find();
    sideMenuController.refreshLanguage();
  }
}
