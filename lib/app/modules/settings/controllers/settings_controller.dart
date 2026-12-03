import '../../developerOptions/controllers/credentials_controller.dart';
import '../../developerOptions/views/credentials_view.dart';
import 'package:Data4Diabetes/app/core/wallet/wallet_settings.dart';
import 'package:Data4Diabetes/app/data/model/deleteAccount/deleteAccountRequest.dart';
import 'package:flutter/cupertino.dart';

import 'package:Data4Diabetes/app/modules/Dexcom/controllers/dexcom_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../flavors/build_config.dart';
import '../../../data/local/preference/preference_manager_impl.dart';
import '../../../data/repository/user_repository_impl.dart';
import '../../Dexcom/controllers/dexcom_controller.dart';
import '../../Dexcom/views/dexcom_view.dart';
import '../../launcher/views/launcher_view.dart';
import '/app/core/base/base_controller.dart';

class SettingsController extends BaseController {
  var platform = const MethodChannel('io.igrant.data4diabetes.channel');
  final ver = Rx<String>("");
  final build = Rx<String>("");
  RxString languageCode = ''.obs;
  final UserRepositoryImpl _impl = UserRepositoryImpl();
  int successWithoutContent = 204;
  int unauthorizedStatusCode = 400;

  var firstRadioButtonSelected = true.obs;
  final DexcomController _dexcomController = Get.find();
  @override
  void onInit() {
    packageInfo();
    super.onInit();
    languageCode.value = Get.locale?.languageCode ?? '';
  }

  packageInfo() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    ver.value = packageInfo?.version ?? "";
    build.value = packageInfo?.buildNumber ?? "";
  }

  // Developer Options open after this many taps on the version text.
  static const int developerOptionsTaps = 5;
  static const Duration _tapWindow = Duration(seconds: 2);
  int _versionTaps = 0;
  DateTime? _lastVersionTap;

  void onVersionTapped() {
    final now = DateTime.now();
    if (_lastVersionTap == null || now.difference(_lastVersionTap!) > _tapWindow) {
      _versionTaps = 0;
    }
    _lastVersionTap = now;
    _versionTaps++;
    final left = developerOptionsTaps - _versionTaps;
    Get.closeAllSnackbars();
    if (left <= 0) {
      _versionTaps = 0;
      if (Get.isRegistered<CredentialsController>()) {
        Get.find<CredentialsController>().load();
      }
      Get.to(() => CredentailsView());
    } else if (_versionTaps >= 2) {
      Get.rawSnackbar(
        message: left == 1
            ? 'Tap once more to open Developer Options'
            : 'Tap $left more times to open Developer Options',
        duration: const Duration(milliseconds: 900),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void refreshLanguage() async {
    languageCode.value = Get.locale?.languageCode ?? '';
  }

  Future<void> logout() async {
    SharedPreferences _prefs = await SharedPreferences.getInstance();
    // _prefs.clear();
    Set<String> keys = _prefs.getKeys();

    for (String key in keys) {
      if (!WalletSettings.isKeptOnLogout(key)) {
        await _prefs.remove(key);
      }
    }
    Get.offAll(const LauncherView());
  }

  void deleteAccount() async {
    try {
      showLoading(); // 🔥 Show loader

      SharedPreferences _prefs = await SharedPreferences.getInstance();
      var mobileNumber = _prefs.getString('userMobileNumber');
      print("user mobile number with code is : $mobileNumber");

      var deleteWalletResponse = await platform.invokeMethod('DeleteWallet');

      if (deleteWalletResponse == "WalletDeleted") {
        DeleteAccountRequest request =
        DeleteAccountRequest(mobile_number: mobileNumber);

        int response = await _impl.deleteUserAccount(request);
        debugPrint('this is the response: $response');

        if (response == successWithoutContent) {
          GetSnackToast(
            message: appLocalization.settingsDeleteAccountSuccess,
            color: Colors.green,
          );

          await _prefs.clear();

          hideLoading(); // ⬅️ Stop loader before navigation
          Get.offAll(const LauncherView());
        } else {
          GetSnackToast(message: appLocalization.settingsDeleteAccountFail);
        }
      } else {
        GetSnackToast(message: "Wallet deletion failed");
      }
    } catch (e) {
      GetSnackToast(message: "Something went wrong");
    } finally {
      // ⬅️ ALWAYS hide loader even if exception occurred
      hideLoading();
    }
  }


  void dexcomLoginWidget(BuildContext context) async {
    SharedPreferences _prefs = await SharedPreferences.getInstance();
    var token = _prefs.getString('access_token');
    if (token == null) {
      Get.to(DexcomView());
    } else {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return CupertinoAlertDialog(
            title: Text(appLocalization.settingsAlert),
            content: Text(appLocalization.settingsDexcomAlert),
            actions: [
              CupertinoDialogAction(
                child: Text(appLocalization.settingsDexcomLoginYes),
                onPressed: () {
                  _prefs.remove('access_token');
                  Get.back();
                },
              ),
              CupertinoDialogAction(
                child: Text(appLocalization.settingsDexcomLoginNo),
                onPressed: () {
                  Get.back();
                },
              ),
            ],
          );
        },
      );
    }
  }

  void defaultDexcomEnvironment() {
    _dexcomController.dexComBaseUrl.value =
    BuildConfig.instance.config.dexComBaseUrl!;
  }

  void limitedDexcomEnvironment() {
    _dexcomController.dexComBaseUrl.value = 'https://api.dexcom.com';
    print('changed url${_dexcomController.dexComBaseUrl.value}');
  }
}
