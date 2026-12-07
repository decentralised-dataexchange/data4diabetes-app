import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../Constants/Palette.dart';
import '../../../core/base/base_view.dart';
import '../../../core/values/app_colors.dart';
import '../../../core/widget/app_bar_title.dart';
import '../controllers/credentials_controller.dart';

/// Developer Options: Data Wallet SDK settings, services and wallet tools.
/// Opened with five taps on the version text in Settings.
class CredentailsView extends BaseView<CredentialsController> {
  final CredentialsController _c = Get.find();
  static const double _radius = 20;

  @override
  PreferredSizeWidget? appBar(BuildContext context) {
    return AppBar(
      backgroundColor: Palette.backgroundColor,
      elevation: 0,
      automaticallyImplyLeading: true,
      leading: IconButton(
        onPressed: () => Get.back(),
        icon: const Icon(Icons.arrow_back_ios),
      ),
      iconTheme: const IconThemeData(color: AppColors.appBarIconColor),
      title: const AppBarTitle(text: 'Developer Options'),
    );
  }

  @override
  Widget body(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.backgroundColor,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Obx(() => ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                _header('Wallet SDK'),
                _card([
                  _segmentedRow(
                    title: 'Trust check',
                    subtitle: _trustHelp(_c.trustMode.value),
                    value: _c.trustMode.value,
                    options: const {'disabled': 'Off', 'display': 'Show', 'enforce': 'Enforce'},
                    onChanged: _c.setTrustMode,
                  ),
                  _divider(),
                  _segmentedRow(
                    title: 'Signed issuer metadata',
                    subtitle: _metadataHelp(_c.signedMetadata.value),
                    value: _c.signedMetadata.value,
                    options: const {'ignore': 'Ignore', 'prefer': 'Prefer', 'require': 'Require'},
                    onChanged: _c.setSignedMetadata,
                  ),
                  _divider(),
                  _segmentedRow(
                    title: 'Wallet screens',
                    subtitle: 'How the wallet screens open. Applies from the next app start.',
                    value: _c.viewMode.value,
                    options: const {'bottomSheet': 'Bottom sheet', 'fullScreen': 'Full screen'},
                    onChanged: _c.setViewMode,
                  ),
                ]),
                _header('Batch issuance'),
                _card([
                  _switchRow(
                    title: 'Batch issuance',
                    subtitle: "Ask the issuer for its batch of credentials, kept as copies of one card.",
                    value: _c.batchEnabled.value,
                    onChanged: _c.setBatchEnabled,
                  ),
                  if (_c.batchEnabled.value) ...[
                    _divider(),
                    _switchRow(
                      title: 'Key attestation for the batch',
                      subtitle: 'One key attestation covers every key of the batch.',
                      value: _c.batchKeyAttestation.value,
                      onChanged: _c.setBatchKeyAttestation,
                    ),
                    _divider(),
                    _switchRow(
                      title: 'Show copies left',
                      subtitle: 'Shows "4 of 5 copies left" on the card details.',
                      value: _c.batchShowCopiesLeft.value,
                      onChanged: _c.setBatchShowCopiesLeft,
                    ),
                  ],
                ]),
                _header('Wallet unit attestation'),
                _card([
                  _switchRow(
                    title: 'Wallet unit attestation',
                    subtitle: 'Proves to issuers that credentials are held in a genuine wallet.',
                    value: _c.wuaEnabled.value,
                    onChanged: _c.setWuaEnabled,
                  ),
                  if (_c.wuaEnabled.value) ..._wuaFields(),
                ]),
                _header('Services'),
                _card([
                  _navRow('Privacy Dashboard', _c.setPrivacyDashboardCred),
                  _divider(),
                  _navRow('Dexcom', _c.setDexcomCred),
                ]),
                _header('Wallet'),
                _card([
                  _navRow('Open wallet', _c.openWallet),
                  _divider(),
                  _navRow('Back up wallet', _c.backup),
                  _divider(),
                  _navRow('Delete wallet', () => _confirmDelete(context), destructive: true),
                ]),
                _header('About'),
                _card([
                  _infoRow('App version', _c.appVersion.value),
                  _divider(),
                  _infoRow('Data Wallet SDK', _c.walletSdkVersion.value),
                  _divider(),
                  _infoRow('Environment', _c.environmentName),
                  _divider(),
                  _navRow('Reset wallet settings', () => _confirmReset(context)),
                ]),
              ],
            )),
      ),
    );
  }

  List<Widget> _wuaFields() {
    return [
      _divider(),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: _textField(
          controller: _c.wuaBaseUrlController,
          label: 'Wallet provider URL',
          keyboardType: TextInputType.url,
        ),
      ),
      if (_c.showsCloudProjectNumber)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: _textField(
            controller: _c.wuaCloudProjectController,
            label: 'Google Cloud project number (Play Integrity)',
            hint: 'Empty: from the build',
            keyboardType: TextInputType.number,
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
        child: Row(
          children: [
            TextButton(
              onPressed: _c.useStagingWalletProvider,
              child: const Text('Use staging'),
            ),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Palette.primaryColor),
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                _c.saveWua();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
      _divider(),
      ListTile(
        dense: true,
        title: const Text('Wallet status', style: TextStyle(fontSize: 14)),
        subtitle: _c.wuaStatus.value.isEmpty
            ? null
            : Text(_c.wuaStatus.value,
                style: const TextStyle(fontSize: 12, color: Palette.textColorLight)),
        trailing: _c.checkingStatus.value
            ? const SizedBox(
                width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : TextButton(onPressed: _c.checkWalletStatus, child: const Text('Check')),
      ),
    ];
  }

  String _trustHelp(String mode) {
    switch (mode) {
      case 'disabled':
        return 'No trust lookups for issuers and verifiers.';
      case 'enforce':
        return 'Untrusted issuers and verifiers are refused.';
      default:
        return 'Trust is shown but never blocks.';
    }
  }

  String _metadataHelp(String mode) {
    switch (mode) {
      case 'prefer':
        return 'Use signed metadata when the issuer has it.';
      case 'require':
        return 'Issuers without signed metadata cannot issue.';
      default:
        return 'Ask for unsigned issuer metadata.';
    }
  }

  Widget _header(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(36, 20, 20, 8),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: Palette.textColorLight,
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: const BoxDecoration(
          color: Palette.white,
          borderRadius: BorderRadius.all(Radius.circular(_radius)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      ),
    );
  }

  Widget _divider() => const Divider(height: 1, indent: 16, endIndent: 16);

  Widget _segmentedRow({
    required String title,
    required String subtitle,
    required String value,
    required Map<String, String> options,
    required ValueChanged<String> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<String>(
              groupValue: value,
              thumbColor: Palette.white,
              backgroundColor: Palette.backgroundColor,
              children: options.map((key, label) => MapEntry(
                    key,
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(label, style: const TextStyle(fontSize: 13)),
                    ),
                  )),
              onValueChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(subtitle,
              style: const TextStyle(fontSize: 12, color: Palette.textColorLight)),
        ],
      ),
    );
  }

  Widget _switchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile.adaptive(
      dense: true,
      activeColor: Palette.primaryColor,
      title: Text(title, style: const TextStyle(fontSize: 14)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: Palette.textColorLight)),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _navRow(String title, VoidCallback onTap, {bool destructive = false}) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(horizontal: 0, vertical: -2),
      title: Text(title,
          style: TextStyle(fontSize: 14, color: destructive ? Palette.red : null)),
      trailing: destructive ? null : const Icon(Icons.arrow_forward_ios, size: 15.0),
      onTap: onTap,
    );
  }

  Widget _infoRow(String title, String value) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(horizontal: 0, vertical: -2),
      title: Text(title, style: const TextStyle(fontSize: 14)),
      trailing: Text(value.isEmpty ? '–' : value,
          style: const TextStyle(fontSize: 14, color: Palette.textColorLight)),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      autocorrect: false,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        floatingLabelBehavior: hint == null ? null : FloatingLabelBehavior.always,
        isDense: true,
        filled: true,
        fillColor: Palette.backgroundColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete wallet'),
        content: const Text('All credentials in the wallet are deleted. This cannot be undone.'),
        actions: [
          CupertinoDialogAction(child: const Text('Cancel'), onPressed: () => Get.back()),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Delete'),
            onPressed: _c.deleteWallet,
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Reset wallet settings'),
        content: const Text('The wallet SDK settings go back to their defaults.'),
        actions: [
          CupertinoDialogAction(child: const Text('Cancel'), onPressed: () => Get.back()),
          CupertinoDialogAction(
            child: const Text('Reset'),
            onPressed: () {
              Get.back();
              _c.resetToDefaults();
            },
          ),
        ],
      ),
    );
  }
}
