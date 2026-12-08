import 'dart:ui';

import 'package:get/get.dart';

import '../../../LanguageSupport.dart';
import '/app/core/base/base_controller.dart';
import '/app/modules/main/model/menu_code.dart';

class MainController extends BaseController {
  final _selectedMenuCodeController = MenuCode.HOME.obs;

  MenuCode get selectedMenuCode => _selectedMenuCodeController.value;

  final lifeCardUpdateController = false.obs;

  @override
  void onInit() async {
    super.onInit();

    var code = await getLocale();
    if (supportedLanguages.containsKey(code)) {
      setLocale(code);
      Get.updateLocale(Locale(code));
    }
  }

  onMenuSelected(MenuCode menuCode) async {
    _selectedMenuCodeController(menuCode);
  }
}
