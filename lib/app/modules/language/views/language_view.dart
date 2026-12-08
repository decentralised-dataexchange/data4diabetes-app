import 'package:Data4Diabetes/app/Constants/Palette.dart';
import 'package:Data4Diabetes/app/LanguageSupport.dart';
import 'package:Data4Diabetes/app/modules/language/controllers/language_controller.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '/app/core/base/base_view.dart';
import '/app/core/widget/custom_app_bar.dart';

class LanguageView extends BaseView<LanguageController> {
  static const double containerHeight = 400;
  static const double containerRaduis = 20;
  static const double switchScaleSize = 0.9;
  static const double imagelogoHeight = 100;

  @override
  PreferredSizeWidget? appBar(BuildContext context) {
    return CustomAppBar(
      appBarTitleText: controller.appLocalization.settingsLanguage,
    );
  }

  @override
  Widget body(BuildContext context) {
    return  Obx(() => Scaffold(
      backgroundColor: Palette.backgroundColor,
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Container(
                decoration: BoxDecoration(
                    color: Palette.white,
                    border: Border.all(color: Palette.white),
                    borderRadius:
                        BorderRadius.all(Radius.circular(containerRaduis))),
                child: Column(
                  children: [
                    for (final entry in supportedLanguages.entries) ...[
                      if (entry.key != supportedLanguages.keys.first)
                        const Divider(),
                      _languageWidget(controller, context, entry.key, entry.value),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  Widget _languageWidget(LanguageController controller, BuildContext context,
      String code, String name) {
    return ListTile(
        dense: true,
        visualDensity: VisualDensity(horizontal: 0, vertical: -3),
        title: Text(
          name,
          style: const TextStyle(
            fontSize: 14,
          ),
        ),
        onTap: () {
          controller.updateLanguage(context, code);
        },
        trailing: Visibility(
            visible: controller.languageCode.value == code,
            child: Icon(Icons.check_circle_outline)));
  }
}
