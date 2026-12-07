import UIKit
import Flutter
import PrivacyDashboardiOS
import data_wallet_ios_sdk
import SwiftMessages
import Firebase

private let walletSdkVersion = "2026.12.2"
// Sign-in redirect for authorization code offers. The scheme is registered under
// CFBundleURLTypes in Info-Debug.plist and Info-Release.plist.
private let signInRedirectScheme = "data4diabetes-wallet"
private let signInRedirectURI = "\(signInRedirectScheme)://callback"

@main
@objc class AppDelegate: FlutterAppDelegate, MessagingDelegate {

    // Wallet unit attestation settings from Developer Options, used when the wallet opens.
    private var wuaEnabled = false
    private var wuaBaseURL: String?
    private var walletViewMode: data_wallet_ios_sdk.ViewMode = .BottomSheet
    
    override func application(_ application: UIApplication,
                       didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
      }

    // The issuer sends the user back here after signing in in the browser.
    override func application(_ app: UIApplication, open url: URL,
                              options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        if url.scheme?.lowercased() == signInRedirectScheme {
            DataWallet.shared.processDeepLink(url.absoluteString)
            return true
        }
        return super.application(app, open: url, options: options)
    }

    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        DataWallet.shared.updatePushToken(fcmToken)
    }
    
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        FirebaseApp.configure()
        
        Messaging.messaging().delegate = self
            UNUserNotificationCenter.current().delegate = self
        
        GeneratedPluginRegistrant.register(with: self)
        let flutterViewController : FlutterViewController = window?.rootViewController as! FlutterViewController

        let flutterChannel = FlutterMethodChannel(name: "io.igrant.data4diabetes.channel",
                                                   binaryMessenger: flutterViewController.binaryMessenger)
        flutterChannel.setMethodCallHandler({
            (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
            switch call.method{
            case "InitWallet":
                self.configureWallet(call.arguments as? [String: Any])
                // configureWallet(delegate:) is deprecated, but it is the only way to set the
                // delegate that gets the SDK's "credential added" messages.
                AriesMobileAgent.shared.configureWallet(delegate: self, viewMode: self.walletViewMode) { success in
                    result(success == true ? "walletReadyToUse" : FlutterError(code: "InitWallet failed", message: nil, details: nil))
                }
            case "ConfigureWallet":
                self.configureWallet(call.arguments as? [String: Any])
                result(nil)
            case "DeleteWallet":
                DataWallet.shared.deleteWallet { deleteResult in
                    switch deleteResult {
                    case .success: result("WalletDeleted")
                    case .error(let message): result(FlutterError(code: "DeleteWallet failed", message: message, details: nil))
                    }
                }
            case "ArchivedDocuments":
                DataWallet.shared.showArchivedDocuments()
                result(nil)
            case "CheckWalletStatus":
                DataWallet.shared.checkWalletStatus { statusResult in
                    switch statusResult {
                    case .success(let status): result(Self.walletStatusName(status))
                    case .failure(let error): result(error == .notConfigured ? "NOT_CONFIGURED" : "NO_WALLET_UNIT_ATTESTATION")
                    }
                }
            case "GetSdkInfo":
                result(["walletSdk": walletSdkVersion])
            case "Preferences":
                let arguments = call.arguments as? [String: Any]
                let apiKey = arguments?["ApiKey"] as? String
                let orgId = arguments?["orgId"] as? String
                let baseUrl = arguments?["baseUrl"] as? String
                let userId = arguments?["userId"] as? String
                let languageCode = arguments?["languageCode"] as? String

                PrivacyDashboard.showPrivacyDashboard(withApiKey: apiKey ?? "",
                                       withUserId: userId ?? "",
                                       withOrgId: orgId ?? "68f02498a925e3c4c2a92b15",
                                       withBaseUrl: baseUrl ?? "https://demo-api.igrant.io/v2",
                                       withLocale: languageCode ?? "en",
                                       turnOnAskme: false,
                                       turnOnUserRequest: false,
                                       turnOnAttributeDetail: false,
                                       onConsentChange: { success, resultVal, consentRecordID in
                      debugPrint("Consent change here:\(success) - \(resultVal) \(consentRecordID)")
                    }, viewMode: .bottomSheet)
                break
            case "Wallet":
                do {
                    try DataWallet.shared.showWallet(enableWUA: self.wuaEnabled, baseURL: self.wuaBaseURL)
                    result(nil)
                } catch {
                    result(FlutterError(code: "WALLET_NOT_CONFIGURED", message: error.localizedDescription, details: nil))
                }
            case "Connections":
                DataWallet.shared.showConnections()
            case "MySharedData":
                DataWallet.shared.showMySharedData()
            case "Notifications":
                DataWallet.shared.showNotifications()
            case "DataAgreementPolicy":
                guard let arguments = call.arguments as? [String: Any],
                      let apiKey = arguments["ApiKey"] as? String,
                      let orgId = arguments["orgId"] as? String,
                      let dataAgreementId = arguments["dataAgreementId"] as? String else {
                    result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
                    return
                }
                DataWallet.shared.showDataAgreementScreen(dataAgreementID: dataAgreementId, apiKey: apiKey, orgId: orgId)
            case "SetLanguage":
                guard let arguments = call.arguments as? [String: Any],
                      let code = arguments["code"] as? String else {
                    result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
                    return
                }
                DataWallet.shared.changeLanguage(languageCode: code)
                result(nil)
            case "SharedData":
                DataWallet.shared.openShareData()
            case "DataSharing":
                    let arguments = call.arguments as? [String: Any]
                    let apiKey = arguments?["apiKey"] as? String
                    let userId = arguments?["userId"] as? String
                    let dataAgreementID = arguments?["dataAgreementID"] as? String
                    let baseUrl = arguments?["baseUrl"] as? String
                    let accessToken = arguments?["accessToken"] as? String
                    let languageCode = arguments?["languageCode"] as? String
                    var data: String? = nil

                    PrivacyDashboard.configure(withApiKey: apiKey ?? "", withUserId: userId ?? "", withOrgId: "", withBaseUrl: String(baseUrl ?? ""), withLocale: languageCode ?? "en", accessToken: accessToken ?? "")
                    PrivacyDashboard.updateDataAgreementStatus(dataAgreementId: dataAgreementID ?? "", status: true)
                    PrivacyDashboard.receiveDataBackFromPrivacyDashboard = { dataReceived in
                      let dict = dataReceived["consentRecord"] as? [String: Any]
                      if let theJSONData = try? JSONSerialization.data(withJSONObject: dict ?? [:], options: .prettyPrinted),
                        let theJSONText = String(data: theJSONData, encoding: String.Encoding.ascii) {
                        print("JSON string = \n\(theJSONText)")
                        data = theJSONText
                      }

                      if data != nil {
                        result(data)
                      } else {
                        result(FlutterError(code: "DataSharing error", message: "Error occurred. Data: \(data ?? "")", details: nil))
                      }
                    }
            case "GetDataAgreement":
                    let arguments = call.arguments as? [String: Any]
                    let apiKey = arguments?["apiKey"] as? String
                    let userId = arguments?["userId"] as? String
                    let dataAgreementID = arguments?["dataAgreementID"] as? String
                    let baseUrl = arguments?["baseUrl"] as? String
                    let accessToken = arguments?["accessToken"] as? String
                    let languageCode = arguments?["languageCode"] as? String
                    var data: String? = nil

                    PrivacyDashboard.configure(withApiKey: apiKey ?? "", withUserId: userId ?? "", withOrgId: "", withBaseUrl: String(baseUrl ?? ""), withLocale: languageCode ?? "en", accessToken: accessToken ?? "")
                    PrivacyDashboard.readDataAgreementApi(dataAgreementId: dataAgreementID ?? "") { success, resultVal in
                      debugPrint("Data receieved here:\(resultVal)")
                      let dict = resultVal["dataAgreement"] as? [String: Any]
                      if let theJSONData = try? JSONSerialization.data(withJSONObject: dict ?? [:], options: .prettyPrinted),
                        let theJSONText = String(data: theJSONData, encoding: String.Encoding.ascii) {
                        debugPrint("JSON string = \n\(theJSONText)")
                        data = theJSONText
                      }

                      if data != nil {
                        result(data)
                      } else {
                        result(FlutterError(code: "DataSharing error", message: "Error occurred. Data: \(data ?? "")", details: nil))
                      }
                    }
            case "GetDataAgreementWithApiKey":
                    let arguments = call.arguments as? [String: Any]
                    let apiKey = arguments?["apiKey"] as? String
                    let userId = arguments?["userId"] as? String
                    let dataAgreementID = arguments?["dataAgreementID"] as? String
                    let baseUrl = arguments?["baseUrl"] as? String
                    let accessToken = arguments?["accessToken"] as? String
                    let languageCode = arguments?["languageCode"] as? String
                    var data: String? = nil

                PrivacyDashboard.configure(withApiKey: apiKey ?? "", withUserId: userId ?? "", withOrgId: "", withBaseUrl: String(baseUrl ?? ""), withLocale: languageCode ?? "en", accessToken: accessToken ?? "")
                    PrivacyDashboard.readDataAgreementApi(dataAgreementId: dataAgreementID ?? "") { success, resultVal in
                      debugPrint("Data receieved here:\(resultVal)")
                      let dict = resultVal["dataAgreement"] as? [String: Any]
                      if let theJSONData = try? JSONSerialization.data(withJSONObject: dict ?? [:], options: .prettyPrinted),
                        let theJSONText = String(data: theJSONData, encoding: String.Encoding.ascii) {
                        debugPrint("JSON string = \n\(theJSONText)")
                        data = theJSONText
                      }

                      if data != nil {
                        result(data)
                      } else {
                        result(FlutterError(code: "DataSharing error", message: "Error occurred. Data: \(data ?? "")", details: nil))
                      }
                    }
            case "GetIndividual":
                var data: String? = nil
                let arguments = call.arguments as? [String: Any]
                let apiKey = arguments?["apiKey"] as? String
                let accessToken = arguments?["accessToken"] as? String
                let baseUrl = arguments?["baseUrl"] as? String
                let userId = arguments?["userId"] as? String
                let languageCode = arguments?["languageCode"] as? String
                let individualId = arguments?["individualId"] as? String
                
                PrivacyDashboard.configure(withApiKey: apiKey ?? "", withUserId: userId ?? "", withOrgId: "", withBaseUrl: String(baseUrl ?? ""), withLocale: languageCode ?? "en" , accessToken: accessToken ?? "")
                
                PrivacyDashboard.readAnIndividual(individualId: individualId ?? "") { success, resultVal in
                  if success {
                    if let jsonData = try? JSONSerialization.data(withJSONObject: resultVal, options: .prettyPrinted),
                      let theJSONText = String(data: jsonData, encoding: String.Encoding.ascii) {
                      debugPrint("JSON string = \n\(theJSONText)")
                      data = theJSONText
                    }

                    if data != nil {
                      result(data)
                    } else {
                      result(FlutterError(code: "DataSharing error", message: "Error occurred. Data: \(data ?? "")", details: nil))
                    }
                  }
                }
            case "CreateIndividual":
                    var data: String? = nil
                    let arguments = call.arguments as? [String: Any]
                    let apiKey = arguments?["apiKey"] as? String
                    let userId = arguments?["userId"] as? String
                    let accessToken = arguments?["accessToken"] as? String
                    let baseUrl = arguments?["baseUrl"] as? String
                    let languageCode = arguments?["languageCode"] as? String
                    let name = arguments?["name"] as? String
                    let phone = arguments?["phone"] as? String
                    let fcmToken = arguments?["fcmToken"] as? String
                    let deviceType = "ios"

                    PrivacyDashboard.configure(withApiKey: apiKey ?? "", withUserId: userId ?? "", withOrgId: "", withBaseUrl: String(baseUrl ?? ""), withLocale: languageCode ?? "en" , accessToken: accessToken ?? "")
                    PrivacyDashboard.createAnIndividual(name: name ?? "",
                                                        email: "",
                                                        phone: phone ?? "",
                                                        pushNotificationToken: fcmToken ?? "",
                                                        deviceType: deviceType ?? "",
                                                        externalID: nil) { success, resultVal in
                      if success {
                        if let jsonData = try? JSONSerialization.data(withJSONObject: resultVal, options: .prettyPrinted),
                          let theJSONText = String(data: jsonData, encoding: String.Encoding.ascii) {
                          debugPrint("JSON string = \n\(theJSONText)")
                          data = theJSONText
                        }

                        if data != nil {
                          result(data)
                        } else {
                          result(FlutterError(code: "DataSharing error", message: "Error occurred. Data: \(data ?? "")", details: nil))
                        }
                      }
                    }
                
            case "UpdateIndividual":
                var data: String? = nil
                let arguments = call.arguments as? [String: Any]
                let apiKey = arguments?["apiKey"] as? String
                let userId = arguments?["userId"] as? String
                let accessToken = arguments?["accessToken"] as? String
                let baseUrl = arguments?["baseUrl"] as? String
                let languageCode = arguments?["languageCode"] as? String
                let individualId = arguments?["individualId"] as? String
                let name = arguments?["name"] as? String
                let phone = arguments?["phone"] as? String
                let fcmToken = arguments?["fcmToken"] as? String
                let deviceType = "ios"
                
                PrivacyDashboard.configure(withApiKey: apiKey ?? "", withUserId: userId ?? "", withOrgId: "", withBaseUrl: String(baseUrl ?? ""), withLocale: languageCode ?? "en" , accessToken: accessToken ?? "")
                PrivacyDashboard.updateAnIndividual(individualId: individualId ?? "", externalId: "", externalIdType: "", identityProviderId: "", name: name ?? "", iamId: "", email: "", phone: phone ?? "", pushNotificationToken: fcmToken ?? "", deviceType: deviceType ?? "") { success, resultVal in
                    if success {
                        if let jsonData = try? JSONSerialization.data(withJSONObject: resultVal, options: .prettyPrinted),
                           let theJSONText = String(data: jsonData, encoding: String.Encoding.ascii) {
                            debugPrint("JSON string = \n\(theJSONText)")
                            data = theJSONText
                        }
                        
                        if data != nil {
                            result(data)
                        } else {
                            result(FlutterError(code: "DataSharing error", message: "Error occurred. Data: \(data ?? "")", details: nil))
                        }
                    }
                }
            case "handleNotification":
                var data: String? = nil
                let arguments = call.arguments as? [String: Any]
                
                DataWallet.shared.handlePushNotification(data: arguments ?? [:]) { type, continueFlow in
                    DispatchQueue.main.async {
                        if type == .PinEntryDuringIssuance {
                            let success = MessageView.viewFromNib(layout: .messageView)
                            success.configureTheme(.success)
                            success.backgroundColor = #colorLiteral(red: 0.2666666667, green: 0.5803921569, blue: 0.2666666667, alpha: 1)
                            success.configureContent(title: "", body: "Please enter PIN to proceed")
                            success.configureDropShadow()
                            success.button?.isHidden = true
                            // When user taps on the snackbar, continue the flow
                            success.tapHandler = { _ in
                                SwiftMessages.hide()
                                continueFlow()
                            }
                            SwiftMessages.show(view: success)
                        } else if type == .Verification {
                            let success = MessageView.viewFromNib(layout: .messageView)
                            success.configureTheme(.success)
                            success.backgroundColor = #colorLiteral(red: 0.2666666667, green: 0.5803921569, blue: 0.2666666667, alpha: 1)
                            success.configureContent(title: "", body: "Verification request received")
                            success.configureDropShadow()
                            success.button?.isHidden = true
                            // When user taps on the snackbar, continue the flow
                            success.tapHandler = { _ in
                                SwiftMessages.hide()
                                continueFlow()
                            }
                            SwiftMessages.show(view: success)
                        }
                    }
                }
            case "addSelfAttestedCredential":
                var data: String? = nil
                let arguments = call.arguments as? [String: Any]
                let title = arguments?["title"] as? String
                let description = arguments?["description"] as? String
                let attributesMap = arguments?["attributesMap"] as? [String: String]
                let connectionName = arguments?["connectionName"] as? String
                let location = arguments?["location"] as? String
                let vct = arguments?["vct"] as? String
                let issuedDate = arguments?["issuedDate"] as? String
                
                var attributesArray: [[String: String]] = []
                      if let attributesDict = attributesMap {
                        for (key, value) in attributesDict {
                          attributesArray.append([key: value])
                        }
                      }
                Task {
                    do {
                        let id = try await SelfAttestedOpenIDCredential().add(title: title, description: description, attributes: attributesArray, connectionName: connectionName, connectionLocation: location, vct: vct, logo: "https://storage.googleapis.com/igrant-api-images/data4diabetes_final.jpeg")
                        result(id)
                    } catch {
                        debugPrint(error)
                        result(FlutterError(code: "SELF_ATTESTED_FAILED", message: error.localizedDescription, details: nil))
                    }
                }
                    
            case "ShowDataAgreementPolicy":
                    let arguments = call.arguments as? [String: Any]
                    do {
                      let agreement = arguments?["dataAgreementResponse"] as! String
                      let dict = try JSONSerialization.jsonObject(with: agreement.data(using: .utf8)!, options: []) as! [String:Any]
                      PrivacyDashboard.showDataAgreementPolicy(dataAgreementDic: dict, viewMode: .bottomSheet)
                    } catch {
                      debugPrint(error)
                    }
            case "Backup":
                DataWallet.shared.initiateBackUp()
                result(nil)
            case "Restore":
                DataWallet.shared.deleteWallet { _ in
                    DataWallet.shared.initiateRestore(viewMode: self.walletViewMode,
                                                      callback: FlutterRestoreCallback(result: result))
                }
            default:
                result(FlutterMethodNotImplemented)
            }
        })

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    /// Applies the wallet settings Dart sends with InitWallet and ConfigureWallet.
    private func configureWallet(_ arguments: [String: Any]?) {
        DataWallet.shared.configureSignInRedirect(signInRedirectURI)
        guard let arguments else { return }
        switch arguments["trustMode"] as? String {
        case "disabled": DataWallet.shared.configureTrust(.disabled)
        case "display": DataWallet.shared.configureTrust(.display)
        default: DataWallet.shared.configureTrust(.enforce)
        }
        switch arguments["signedMetadata"] as? String {
        case "ignore": DataWallet.shared.configureSignedMetadata(.ignore)
        case "require": DataWallet.shared.configureSignedMetadata(.require)
        default: DataWallet.shared.configureSignedMetadata(.prefer)
        }
        DataWallet.shared.configureBatchIssuance(
            enabled: arguments["batchEnabled"] as? Bool ?? true,
            keyAttestation: arguments["batchKeyAttestation"] as? Bool ?? true,
            showCopiesLeft: arguments["batchShowCopiesLeft"] as? Bool ?? false)
        wuaEnabled = arguments["wuaEnabled"] as? Bool ?? false
        let url = (arguments["wuaBaseUrl"] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        wuaBaseURL = url.isEmpty ? nil : url
        walletViewMode = (arguments["viewMode"] as? String) == "fullScreen" ? .FullScreen : .BottomSheet
    }

    private static func walletStatusName(_ status: WalletStatus) -> String {
        switch status {
        case .active: return "ACTIVE"
        case .updateApp: return "UPDATE_APP"
        case .deviceNotAccepted: return "DEVICE_NOT_ACCEPTED"
        case .revoked: return "REVOKED"
        case .unavailable: return "UNAVAILABLE"
        }
    }
}

/// Answers the Flutter Restore call once the SDK's restore flow closes.
final class FlutterRestoreCallback: RestoreCallback {
    private var result: FlutterResult?

    init(result: @escaping FlutterResult) {
        self.result = result
    }

    func onRestoreSuccess() {
        result?("restored")
        result = nil
    }

    func onRestoreFailed(error: String) {
        result?(FlutterError(code: "restored failed", message: error, details: nil))
        result = nil
    }
}

extension AppDelegate: UINavigationControllerDelegate {
    func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool) {
        if viewController == navigationController.viewControllers.first {
            navigationController.isNavigationBarHidden = true
        } else {
            navigationController.isNavigationBarHidden = false
        }
    }
}

extension AppDelegate: AriesMobileAgentDelegate{
    func notificationReceived(message: String) {
        debugPrint("Notification recieved --- \(message)")
        showSuccessSnackbar(message: message,navToNotifScreen: true)
    }

    func showSuccessSnackbar(withTitle: String? = "", message: String,navToNotifScreen: Bool = false) {
        DispatchQueue.main.async {
            let success = MessageView.viewFromNib(layout: .messageView)
            success.configureTheme(.success)
            success.backgroundColor = #colorLiteral(red: 0.2666666667, green: 0.5803921569, blue: 0.2666666667, alpha: 1)
            success.configureContent(title: withTitle!, body: message)
            success.configureDropShadow()
            success.button?.isHidden = true
            if navToNotifScreen {
                success.tapHandler = { _ in
                    if (!navToNotifScreen){
                        return
                    }
                    SwiftMessages.hide(animated: false)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: {
                        DataWallet.shared.showNotifications()
                    })
                }
            }
            SwiftMessages.show(view: success)
        }
    }
    func getFlutterRootView() -> UIView? {
        return UIApplication.shared.windows
            .first(where: { $0.rootViewController is FlutterViewController })?
            .rootViewController?.view
    }
}
