import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Data Wallet SDK settings chosen in Developer Options.
///
/// Kept in shared preferences under [keyPrefix] and sent to the native SDK at every launch
/// (InitWallet) and whenever they change (ConfigureWallet). The SDK does not keep the batch
/// setting between app starts, so it has to be sent each time.
class WalletSettings {
  static const keyPrefix = 'dev.wallet.';
  static const channel = MethodChannel('io.igrant.data4diabetes.channel');

  static const stagingWalletProviderUrl =
      'https://staging-oid4vc.igrant.io/organisation/4264f05a-e0cd-49cb-bb32-b664e1d0f448/service';
  static const stagingCloudProjectNumber = '872246932852';

  /// disabled, display or enforce
  String trustMode;

  /// ignore, prefer or require
  String signedMetadata;
  bool batchEnabled;
  bool batchKeyAttestation;
  bool batchShowCopiesLeft;
  bool wuaEnabled;
  String wuaBaseUrl;
  String wuaCloudProjectNumber;

  /// bottomSheet or fullScreen; applied when the wallet is initialised.
  String viewMode;

  WalletSettings({
    this.trustMode = 'display',
    this.signedMetadata = 'ignore',
    this.batchEnabled = false,
    this.batchKeyAttestation = true,
    this.batchShowCopiesLeft = false,
    this.wuaEnabled = true,
    this.wuaBaseUrl = stagingWalletProviderUrl,
    this.wuaCloudProjectNumber = stagingCloudProjectNumber,
    this.viewMode = 'bottomSheet',
  });

  /// Whether a shared preference key survives logout and account deletion.
  static bool isKeptOnLogout(String key) =>
      key == 'languageCode' || key.startsWith(keyPrefix);

  static Future<WalletSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final defaults = WalletSettings();
    return WalletSettings(
      trustMode: prefs.getString('${keyPrefix}trustMode') ?? defaults.trustMode,
      signedMetadata:
          prefs.getString('${keyPrefix}signedMetadata') ?? defaults.signedMetadata,
      batchEnabled: prefs.getBool('${keyPrefix}batchEnabled') ?? defaults.batchEnabled,
      batchKeyAttestation:
          prefs.getBool('${keyPrefix}batchKeyAttestation') ?? defaults.batchKeyAttestation,
      batchShowCopiesLeft:
          prefs.getBool('${keyPrefix}batchShowCopiesLeft') ?? defaults.batchShowCopiesLeft,
      wuaEnabled: prefs.getBool('${keyPrefix}wuaEnabled') ?? defaults.wuaEnabled,
      wuaBaseUrl: prefs.getString('${keyPrefix}wuaBaseUrl') ?? defaults.wuaBaseUrl,
      wuaCloudProjectNumber: prefs.getString('${keyPrefix}wuaCloudProjectNumber') ??
          defaults.wuaCloudProjectNumber,
      viewMode: prefs.getString('${keyPrefix}viewMode') ?? defaults.viewMode,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${keyPrefix}trustMode', trustMode);
    await prefs.setString('${keyPrefix}signedMetadata', signedMetadata);
    await prefs.setBool('${keyPrefix}batchEnabled', batchEnabled);
    await prefs.setBool('${keyPrefix}batchKeyAttestation', batchKeyAttestation);
    await prefs.setBool('${keyPrefix}batchShowCopiesLeft', batchShowCopiesLeft);
    await prefs.setBool('${keyPrefix}wuaEnabled', wuaEnabled);
    await prefs.setString('${keyPrefix}wuaBaseUrl', wuaBaseUrl);
    await prefs.setString('${keyPrefix}wuaCloudProjectNumber', wuaCloudProjectNumber);
    await prefs.setString('${keyPrefix}viewMode', viewMode);
  }

  /// Removes the saved settings, so the defaults apply again.
  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith(keyPrefix)).toList()) {
      await prefs.remove(key);
    }
  }

  Map<String, dynamic> toArguments() => {
        'trustMode': trustMode,
        'signedMetadata': signedMetadata,
        'batchEnabled': batchEnabled,
        'batchKeyAttestation': batchKeyAttestation,
        'batchShowCopiesLeft': batchShowCopiesLeft,
        'wuaEnabled': wuaEnabled,
        'wuaBaseUrl': wuaBaseUrl,
        'wuaCloudProjectNumber': wuaCloudProjectNumber,
        'viewMode': viewMode,
      };

  /// Initialises the wallet with the saved settings. Returns "walletReadyToUse" when it opens.
  static Future<dynamic> initWallet() async {
    final settings = await load();
    return channel.invokeMethod('InitWallet', settings.toArguments());
  }

  /// Sends these settings to the SDK without reopening the wallet.
  Future<void> apply() => channel.invokeMethod('ConfigureWallet', toArguments());

  /// Asks the wallet provider for the wallet unit's status. Only when the attestation is on.
  static Future<String?> checkWalletStatus() async {
    final settings = await load();
    if (!settings.wuaEnabled) return null;
    try {
      return await channel.invokeMethod<String>('CheckWalletStatus');
    } on PlatformException {
      return null;
    }
  }
}
