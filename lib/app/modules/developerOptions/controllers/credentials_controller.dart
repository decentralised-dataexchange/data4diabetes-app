import 'dart:io' show Platform;

import 'package:Data4Diabetes/app/core/base/base_controller.dart';
import 'package:Data4Diabetes/app/core/wallet/wallet_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../flavors/build_config.dart';
import '../../../../flavors/environment.dart';
import '../../launcher/views/launcher_view.dart';
import '../views/dexcom_credential_view.dart';
import '../views/privacy_dashboard_credential_view.dart';

class CredentialsController extends BaseController {
  final platform = const MethodChannel('io.igrant.data4diabetes.channel');

  final trustMode = 'enforce'.obs;
  final signedMetadata = 'prefer'.obs;
  final viewMode = 'bottomSheet'.obs;
  final batchEnabled = true.obs;
  final batchKeyAttestation = true.obs;
  final batchShowCopiesLeft = false.obs;
  final wuaEnabled = true.obs;
  final wuaStatus = ''.obs;
  final checkingStatus = false.obs;

  final appVersion = ''.obs;
  final walletSdkVersion = ''.obs;

  final wuaBaseUrlController = TextEditingController();
  final wuaCloudProjectController = TextEditingController();

  bool get showsCloudProjectNumber => Platform.isAndroid;

  String get environmentName =>
      BuildConfig.instance.environment == Environment.PRODUCTION ? 'Production' : 'Development';

  @override
  void onInit() {
    super.onInit();
    load();
  }

  @override
  void onClose() {
    wuaBaseUrlController.dispose();
    wuaCloudProjectController.dispose();
    super.onClose();
  }

  Future<void> load() async {
    final settings = await WalletSettings.load();
    trustMode.value = settings.trustMode;
    signedMetadata.value = settings.signedMetadata;
    viewMode.value = settings.viewMode;
    batchEnabled.value = settings.batchEnabled;
    batchKeyAttestation.value = settings.batchKeyAttestation;
    batchShowCopiesLeft.value = settings.batchShowCopiesLeft;
    wuaEnabled.value = settings.wuaEnabled;
    wuaBaseUrlController.text = settings.wuaBaseUrl;
    wuaCloudProjectController.text = settings.wuaCloudProjectNumber;
    wuaStatus.value = '';

    final info = await PackageInfo.fromPlatform();
    appVersion.value = '${info.version} (${info.buildNumber})';
    try {
      final sdkInfo = await platform.invokeMapMethod<String, dynamic>('GetSdkInfo');
      walletSdkVersion.value = sdkInfo?['walletSdk']?.toString() ?? '';
    } on PlatformException {
      walletSdkVersion.value = '';
    } on MissingPluginException {
      walletSdkVersion.value = '';
    }
  }

  WalletSettings _current() => WalletSettings(
        trustMode: trustMode.value,
        signedMetadata: signedMetadata.value,
        viewMode: viewMode.value,
        batchEnabled: batchEnabled.value,
        batchKeyAttestation: batchKeyAttestation.value,
        batchShowCopiesLeft: batchShowCopiesLeft.value,
        wuaEnabled: wuaEnabled.value,
        wuaBaseUrl: wuaBaseUrlController.text.trim(),
        wuaCloudProjectNumber: wuaCloudProjectController.text.trim(),
      );

  /// Saves the settings and sends them to the SDK at once.
  Future<void> _saveAndApply() async {
    final settings = _current();
    await settings.save();
    await settings.apply();
  }

  void setTrustMode(String value) {
    trustMode.value = value;
    _saveAndApply();
  }

  void setSignedMetadata(String value) {
    signedMetadata.value = value;
    _saveAndApply();
  }

  void setViewMode(String value) {
    viewMode.value = value;
    _saveAndApply();
    _toast('Screens open this way from the next app start');
  }

  void setBatchEnabled(bool value) {
    batchEnabled.value = value;
    _saveAndApply();
  }

  void setBatchKeyAttestation(bool value) {
    batchKeyAttestation.value = value;
    _saveAndApply();
  }

  void setBatchShowCopiesLeft(bool value) {
    batchShowCopiesLeft.value = value;
    _saveAndApply();
  }

  /// Returns the problem with the attestation fields, or null when they can be saved.
  String? _wuaProblem() {
    if (!wuaEnabled.value) return null;
    final url = Uri.tryParse(wuaBaseUrlController.text.trim());
    if (url == null || !url.isAbsolute || !url.scheme.startsWith('http')) {
      return 'Enter the wallet provider URL';
    }
    final projectNumber = wuaCloudProjectController.text.trim();
    if (showsCloudProjectNumber &&
        projectNumber.isNotEmpty &&
        (int.tryParse(projectNumber) ?? 0) <= 0) {
      return 'Enter a valid Google Cloud project number, or leave it empty';
    }
    return null;
  }

  void setWuaEnabled(bool value) {
    wuaEnabled.value = value;
    wuaStatus.value = '';
    final problem = _wuaProblem();
    if (problem != null) {
      _toast(problem, error: true);
      return;
    }
    _saveAndApply();
  }

  Future<void> saveWua() async {
    final problem = _wuaProblem();
    if (problem != null) {
      _toast(problem, error: true);
      return;
    }
    await _saveAndApply();
    _toast('Wallet unit attestation saved');
  }

  void useStagingWalletProvider() {
    wuaBaseUrlController.text = WalletSettings.stagingWalletProviderUrl;
    wuaCloudProjectController.clear();
    saveWua();
  }

  Future<void> checkWalletStatus() async {
    checkingStatus.value = true;
    try {
      final status = await platform.invokeMethod<String>('CheckWalletStatus');
      wuaStatus.value = _statusText(status);
    } on PlatformException catch (e) {
      wuaStatus.value = e.message ?? 'Status not available';
    } finally {
      checkingStatus.value = false;
    }
  }

  String _statusText(String? status) {
    switch (status) {
      case 'ACTIVE':
        return 'Active';
      case 'UPDATE_APP':
        return 'App update needed';
      case 'DEVICE_NOT_ACCEPTED':
        return 'Device not accepted';
      case 'REVOKED':
        return 'Revoked; the wallet was reset';
      case 'UNAVAILABLE':
        return 'Wallet provider not reachable';
      case 'NOT_CONFIGURED':
        return 'Not configured';
      case 'NO_WALLET_UNIT_ATTESTATION':
        return 'No attestation yet; open the wallet first';
      default:
        return status ?? 'Unknown';
    }
  }

  Future<void> resetToDefaults() async {
    await WalletSettings.reset();
    await load();
    await _saveAndApply();
    _toast('Wallet settings reset to defaults');
  }

  void openWallet() => platform.invokeMethod('Wallet').catchError((e) {
        _toast(e is PlatformException ? (e.message ?? 'Wallet not configured') : '$e',
            error: true);
      });

  void backup() => platform.invokeMethod('Backup');

  setPrivacyDashboardCred() {
    Get.to(PrivacyDashboardCredentialView());
  }

  setDexcomCred() {
    Get.to(DexcomCredentialView());
  }

  deleteWallet() async {
    // Close the confirm dialog, then show the loader until the native deletion
    // has finished (it can take a while with many cards).
    Get.back();
    showLoading();
    try {
      await platform.invokeMethod('DeleteWallet');
    } on PlatformException catch (e) {
      hideLoading();
      _toast(e.message ?? 'The wallet could not be deleted', error: true);

      return;
    } catch (e) {
      hideLoading();
      _toast('The wallet could not be deleted', error: true);

      return;
    }
    hideLoading();
    Get.rawSnackbar(message: "Wallet deleted successfully", backgroundColor: Colors.green);
    SharedPreferences _prefs = await SharedPreferences.getInstance();
    Set<String> keys = _prefs.getKeys();

    for (String key in keys) {
      if (!WalletSettings.isKeptOnLogout(key)) {
        await _prefs.remove(key);
      }
    }
    Get.offAll(const LauncherView());
  }

  void _toast(String message, {bool error = false}) {
    Get.closeAllSnackbars();
    Get.rawSnackbar(
      message: message,
      backgroundColor: error ? const Color(0XFFff4040) : const Color(0xFF303030),
      duration: const Duration(seconds: 2),
    );
  }
}
