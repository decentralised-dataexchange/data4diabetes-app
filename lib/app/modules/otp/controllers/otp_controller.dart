import 'dart:convert';
import 'dart:io';

import 'package:Data4Diabetes/app/core/wallet/wallet_settings.dart';
import 'package:Data4Diabetes/app/data/local/preference/preference_manager_impl.dart';
import 'package:Data4Diabetes/app/data/model/verifyOTP/VerifyOtpRequest.dart';
import 'package:Data4Diabetes/app/data/model/verifyOTP/VerifyOtpResponse.dart';
import 'package:Data4Diabetes/app/modules/Register/controllers/register_controller.dart';
import 'package:Data4Diabetes/app/modules/Restore/views/restore_view.dart';
import 'package:Data4Diabetes/app/modules/login/controllers/login_controller.dart';
import 'package:Data4Diabetes/app/network/exceptions/api_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../push_helper.dart';
import '../../../Constants/privacy_dashboard.dart';
import '../../../data/model/login/LoginRequest.dart';
import '../../../data/model/login/LoginResponse.dart';
import '../../../data/model/register/RegisterRequest.dart';
import '../../../data/model/register/RegisterResponse.dart';
import '../../../data/repository/user_repository_impl.dart';
import '../../language/controllers/language_controller.dart';
import '../../main/views/main_view.dart';
import '/app/core/base/base_controller.dart';

class OtpController extends BaseController {
  final RegisterController registerController = Get.find();
  final LoginController loginController = Get.find();
  final TextEditingController verifyOtpController = TextEditingController();
  final UserRepositoryImpl _impl = UserRepositoryImpl();
  final PreferenceManagerImpl _preferenceManagerImpl = PreferenceManagerImpl();
  final int statusCode = 200;
  final LanguageController _languageController= Get.find();

  void verifyOTP() async {
    showLoading();
    VerifyOtpRequest request = VerifyOtpRequest(
      otp: verifyOtpController.text,
    );

    VerifyOtpResponse response;

    // 1. Verify the OTP. Only this step decides "Invalid otp".
    try {
      response = await _impl.verifyOTP(request);
    } catch (e, st) {
      debugPrint('verifyOTP failed: $e\n$st');
      GetSnackToast(
        message: e is ApiException ? e.message : 'Invalid otp',
      );
      hideLoading();

      return;
    }

    if (response.token == null) {
      GetSnackToast(message: 'Invalid otp');
      hideLoading();

      return;
    }

    try {
      // 2. Save the login data
      _preferenceManagerImpl.setString('token', response.token);
      SharedPreferences _prefs = await SharedPreferences.getInstance();
      _prefs.setString('privacyDashboarduserId', response.lastname);
      _prefs.setString('privacyDashboardApiKey', PrivacyDashboard().apiKey);
      _prefs.setString('privacyDashboardbaseUrl', PrivacyDashboard().baseUrl);
      _prefs.setString('privacyDashboardorgId', PrivacyDashboard().organisationId);
      if(loginController.sharePhoneNumber.value!=""){
        _prefs.setString('userMobileNumber', loginController.sharePhoneNumber.value);
      }else if(registerController.sharePhoneNumber.value!=""){
        _prefs.setString('userMobileNumber', registerController.sharePhoneNumber.value);
      }

      var platform = const MethodChannel('io.igrant.data4diabetes.channel');

      // 3. Privacy Dashboard sync is optional. A failure must not block login.
      if (loginController.isControl.value) {
        try {
          var fetchUserResponse = await platform.invokeMethod('GetIndividual', {
            "apiKey": PrivacyDashboard().apiKey,
            "baseUrl": PrivacyDashboard().baseUrl,
            "individualId":  response.lastname
          });

          Map<String, dynamic> responseMap = json.decode(fetchUserResponse);
          Map<String, dynamic> individual = responseMap['individual'];
          String? id = individual['id'];
          String? name = individual['name'];
          String? phone = individual['phone'];
          var languageCode = _languageController.languageCode.value;

          await platform.invokeMethod('UpdateIndividual', {
            "apiKey": PrivacyDashboard().apiKey,
            "baseUrl": PrivacyDashboard().baseUrl,
            "individualId": id,
            "name": name,
            "phone":  phone,
            "languageCode": languageCode,
            "fcmToken": PushHelper.fcmToken,
            "deviceType": Platform.isIOS? "ios" : "android"
          });
        } catch (e, st) {
          // Log only and carry on
          debugPrint('Privacy Dashboard sync failed (login continues): $e\n$st');
        }
      }

      hideLoading();
      verifyOtpController.clear();

      // 4. Initialize wallet with the Developer Options settings and continue
      WalletSettings.initWallet();
      Get.to(RestoreView());
    } catch (e, st) {
      debugPrint('Post-login setup failed: $e\n$st');
      GetSnackToast(message: 'Something went wrong. Please try again.');
    } finally {
      hideLoading();
    }
  }

  void resendOTP() async {
    showLoading();
    loginController.isControl.value ? resendLoginOTP() : resendRegisterOTP();
  }

  void resendLoginOTP() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int currentTime = DateTime.now().millisecondsSinceEpoch;
    int lastMessageTime = prefs.getInt('last_message_time_$sessionToken') ?? 0;
    int messageCount = prefs.getInt('message_count_$sessionToken') ?? 0;
    if (currentTime - lastMessageTime >= timeWindow) {
      // Reset the rate limit if the time window has elapsed
      messageCount = 0;
      lastMessageTime = currentTime;
    }
    if (messageCount >= maxMessagesPerWindow) {
      // Rate limit exceeded, display an error message or take appropriate action
      hideLoading();
      GetSnackToast(
          message: "OTP request limit exceeded. Please try again after sometime.");
    }
    else{
      messageCount++;
      lastMessageTime = currentTime;

      await prefs.setInt('message_count_$sessionToken', messageCount);
      await prefs.setInt('last_message_time_$sessionToken', lastMessageTime);
      LoginRequest request =
      LoginRequest(mobile_number: loginController.sharePhoneNumber.value);
      try {
        LoginResponse response = await _impl.login(request);
        if (response.msg == "OTP send") {
          hideLoading();
        }
      } catch (e) {
        GetSnackToast(message: (e as ApiException).message);
        hideLoading();
      } finally {
        hideLoading();
      }
    }
  }

  void resendRegisterOTP() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int currentTime = DateTime.now().millisecondsSinceEpoch;
    int lastMessageTime = prefs.getInt('last_message_time_$sessionToken') ?? 0;
    int messageCount = prefs.getInt('message_count_$sessionToken') ?? 0;
    if (currentTime - lastMessageTime >= timeWindow) {
      // Reset the rate limit if the time window has elapsed
      messageCount = 0;
      lastMessageTime = currentTime;
    }
    if (messageCount >= maxMessagesPerWindow) {
      // Rate limit exceeded, display an error message or take appropriate action
      hideLoading();
      GetSnackToast(
          message: "OTP request limit exceeded. Please try again after sometime.");
    }else{
      messageCount++;
      lastMessageTime = currentTime;
      await prefs.setInt('message_count_$sessionToken', messageCount);
      await prefs.setInt('last_message_time_$sessionToken', lastMessageTime);
      debugPrint("shared Register Resend number:" +
          registerController.sharePhoneNumber.value);
      debugPrint(
          "shared Register firstname:" + registerController.shareFirstName.value);
      debugPrint(
          "shared Register lastname:" + registerController.shareLastName.value);
      SharedPreferences _prefs = await SharedPreferences.getInstance();
      var userId = _prefs.getString('privacyDashboarduserId');
      RegisterRequest request = RegisterRequest(
          firstname: registerController.shareFirstName.value,
          lastname: userId,
          mobile_number: registerController.sharePhoneNumber.value);
      try {
        RegisterResponse response = await _impl.register(request);

        if (response.msg == "OTP sent") {
          hideLoading();
        }
      } catch (e) {
        GetSnackToast(message: (e as ApiException).message);

        hideLoading();
      } finally {
        hideLoading();
      }

    }
  }
}