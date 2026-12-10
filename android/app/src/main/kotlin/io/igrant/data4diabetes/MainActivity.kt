package io.igrant.data4diabetes

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.github.privacydashboard.PrivacyDashboard
import com.github.privacydashboard.utils.ViewMode
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.igrant.data_wallet.trust.TrustCheckMode
import io.igrant.data_wallet.utils.DataWallet
import io.igrant.data_wallet.utils.DeleteWalletResult
import io.igrant.data_wallet.utils.InitializeWalletCallback
import io.igrant.data_wallet.utils.InitializeWalletState
import io.igrant.data_wallet.utils.MessageTypes
import io.igrant.data_wallet.utils.SelfAttestedOpenIDCredential
import io.igrant.data_wallet.utils.SignedMetadataMode
import io.igrant.data_wallet.utils.WalletStatus
import io.igrant.data_wallet.utils.WalletStatusException
import io.igrant.data_wallet.utils.dataAgreement.DataAgreementUtils
import io.igrant.data_wallet.utils.pushnotification.NotificationListener
import io.igrant.data_wallet.utils.restoreCallback.RestoreCallback
import kotlinx.coroutines.GlobalScope
import kotlinx.coroutines.launch

private const val WALLET_SDK_VERSION = "2026.12.3"

// Sign-in redirect for authorization code offers, registered for the SDK's
// InitializeActivity in AndroidManifest.xml. Same value as on iOS.
private const val SIGN_IN_REDIRECT_URI = "data4diabetes-wallet://callback"

class MainActivity : FlutterFragmentActivity() {

    private val CHANNEL = "io.igrant.data4diabetes.channel"
    var methodChannel: MethodChannel? = null

    // Wallet unit attestation settings from Developer Options, used when the wallet opens.
    private var wuaEnabled = false
    private var wuaBaseUrl: String? = null
    private var wuaCloudProjectNumber: Long? = null
    private var walletViewMode = io.igrant.data_wallet.utils.ViewMode.BottomSheet

//    private val pushNotificationPermissionLauncher =
//        registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
//        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        //   pushNotificationPermissionLauncher.launch(android.Manifest.permission.POST_NOTIFICATIONS)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel!!.setMethodCallHandler { call, result ->
            when (call.method) {
                "ConfigureWallet" -> {
                    configureWallet(call)
                    result.success(null)
                }
                "Wallet" -> {
                    try {
                        DataWallet.showWallet(
                            this,
                            enableWUA = wuaEnabled,
                            baseUrl = wuaBaseUrl,
                            cloudProjectNumber = wuaCloudProjectNumber
                        )
                        result.success(null)
                    } catch (e: IllegalArgumentException) {
                        result.error("WALLET_NOT_CONFIGURED", e.message, null)
                    }
                }
                "ArchivedDocuments" -> {
                    DataWallet.showArchivedDocuments(this)
                    result.success(null)
                }
                "CheckWalletStatus" -> {
                    DataWallet.checkWalletStatus(this, null,
                        onResult = { status -> result.success(walletStatusName(status)) },
                        onError = { e: WalletStatusException -> result.success(e.reason.name) })
                }
                "SetLanguage" -> {
                    val code: String? = call.argument("code")
                    if (code != null) DataWallet.changeLanguage(this, androidLanguage(code))
                    result.success(null)
                }
                "GetSdkInfo" -> {
                    result.success(mapOf("walletSdk" to WALLET_SDK_VERSION))
                }
                "Connections" -> {
                    DataWallet.showConnections(this)
                }
                "Notifications" -> {
                    DataWallet.showNotifications(this)
                }
                "MySharedData" -> {
                    DataWallet.showMySharedData(this)
                }
                "SharedData" -> {
                    DataWallet.openShareData(this)
                }
                "Preferences" -> {
                    val apiKey: String? = call.argument("ApiKey")
                    val baseUrl: String? = call.argument("baseUrl")
                    val userId: String? = call.argument("userId")
                    val languageCode: String? = call.argument("languageCode")
                    val organisationId: String? = call.argument("organisationId")
                    PrivacyDashboard.showPrivacyDashboard()
                        .withApiKey(apiKey ?: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJTY29wZXMiOlsic2VydmljZSJdLCJPcmdhbmlzYXRpb25JZCI6IjY4ZGNmYmE1N2RjMDExYmQ0N2I5NTdjNSIsIk9yZ2FuaXNhdGlvbkFkbWluSWQiOiI2OGRjZmIyMzI1MjJhMDM5NDc0MTU5YTQiLCJEYXRhVmVyaWZpZXJVc2VySWQiOiIiLCJFbnYiOiIiLCJleHAiOjE3NjIwNTgxOTd9.OxBuLi6-gy-ANW28bIHg7CIc5YqTZcPd6HhOR47d3EQ")
                        .withUserId(userId ?: "68df5f887dc011bd47b95a07")
                        .withBaseUrl(baseUrl ?: "https://staging-api.igrant.io/v2")
                        .withOrganisationId(organisationId ?: "68f02498a925e3c4c2a92b15")
                        .withLocale(androidLanguage(languageCode ?: "sv"))
                        .withViewMode(ViewMode.BottomSheet)
                        .start(this)
                }
                "DataAgreementPolicy" -> {
                    val apiKey: String? = call.argument("ApiKey")
                    val orgId: String? = call.argument("orgId")
                    val dataAgreementId: String? = call.argument("dataAgreementId")

                    DataAgreementUtils.fetchDataAgreement(
                        "ApiKey $apiKey",
                        orgId ?: "",
                        dataAgreementId ?: "",
                        this
                    )

                }
                "DataSharing" -> {
                    val apiKey: String? = call.argument("apiKey")
                    val userId: String? = call.argument("userId")
                    val dataAgreementID: String? = call.argument("dataAgreementID")
                    val baseUrl: String? = call.argument("baseUrl")
                    var data: String? = null
                    GlobalScope.launch {
                        data = PrivacyDashboard.optInToDataAgreement(
                            dataAgreementId = dataAgreementID ?: "",
                            baseUrl = baseUrl ?: "",
                            apiKey = apiKey ?: "",
                            userId = userId
                        )
                        if (data != null) {
                            result.success(data)
                        } else {
                            result.error("DataSharing error", "Error occurred. Data: $data", null)
                        }

                    }
                }
                "GetDataAgreement" -> {
                    val apiKey: String? = call.argument("apiKey")
                    val userId: String? = call.argument("userId")
                    val dataAgreementID: String? = call.argument("dataAgreementID")
                    val baseUrl: String? = call.argument("baseUrl")
                    var data: String? = null
                    GlobalScope.launch {
                        data = PrivacyDashboard.getDataAgreement(
                            dataAgreementId = dataAgreementID ?: "",
                            baseUrl = baseUrl ?: "",
                            apiKey = apiKey ?: "",
                            userId = userId ?: ""
                        )
                        if (data != null) {
                            result.success(data)
                        } else {
                            result.error(
                                "GetDataAgreement error",
                                "Error occurred. Data: $data",
                                null
                            )
                        }

                    }
                }
                "GetDataAgreementWithApiKey" -> {
                    val apiKey: String? = call.argument("apiKey")
                    val userId: String? = call.argument("userId")
                    val dataAgreementID: String? = call.argument("dataAgreementID")
                    val baseUrl: String? = call.argument("baseUrl")
                    var data: String? = null
                    GlobalScope.launch {
                        data = PrivacyDashboard.getDataAgreement(
                            dataAgreementId = dataAgreementID ?: "",
                            baseUrl = baseUrl ?: "",
                            apiKey = apiKey ?: "",
                            userId = userId ?: ""
                        )
                        if (data != null) {
                            result.success(data)
                        } else {
                            result.error(
                                "GetDataAgreement error",
                                "Error occurred. Data: $data",
                                null
                            )
                        }

                    }
                }
                "ShowDataAgreementPolicy" -> {
                    val dataAgreementResponse: String? = call.argument("dataAgreementResponse")
                    val languageCode: String? = call.argument("languageCode")
                    PrivacyDashboard.showDataAgreementPolicy()
                        .withDataAgreement(dataAgreementResponse ?: "")
                        .withLocale(androidLanguage(languageCode ?: "sv"))
                        .withViewMode(ViewMode.BottomSheet)
                        .start(this)
                }
                "CreateIndividual" -> {
                    val apiKey: String? = call.argument("apiKey")
                    val baseUrl: String? = call.argument("baseUrl")
                    val name: String? = call.argument("name")
                    val phone: String? = call.argument("phone")
                    val fcmToken: String? = call.argument("fcmToken")
                    DataWallet.updatePushToken(fcmToken)
                    val deviceType: String? = call.argument("deviceType")
                    var data: String? = null
                    GlobalScope.launch {
                        data = PrivacyDashboard.createAnIndividual(
                            baseUrl = baseUrl ?: "",
                            apiKey = apiKey ?: "",
                            name = name ?: "",
                            phone = phone ?: "",
                            pushNotificationToken = fcmToken,
                            deviceType = deviceType
                        )
                        if (data != null) {
                            result.success(data)
                        } else {
                            result.error(
                                "GetDataAgreement error",
                                "Error occurred. Data: $data",
                                null
                            )
                        }

                    }
                }
                "GetIndividual" -> {
                    val apiKey: String? = call.argument("apiKey")
                    val baseUrl: String? = call.argument("baseUrl")
                    val individualId: String? = call.argument("individualId")
                    var data: String? = null
                    GlobalScope.launch {
                        data = PrivacyDashboard.fetchTheIndividual(
                            baseUrl = baseUrl ?: "",
                            apiKey = apiKey ?: "",
                            individualId = individualId ?: ""
                        )
                        if (data != null) {
                            result.success(data)
                        } else {
                            result.error(
                                "GetDataAgreement error",
                                "Error occurred. Data: $data",
                                null
                            )
                        }

                    }
                }
                "UpdateIndividual" -> {
                    val apiKey: String? = call.argument("apiKey")
                    val baseUrl: String? = call.argument("baseUrl")
                    val individualId: String? = call.argument("individualId")
                    val name: String? = call.argument("name")
                    val phone: String? = call.argument("phone")
                    val fcmToken: String? = call.argument("fcmToken")
                    DataWallet.updatePushToken(fcmToken)
                    val deviceType: String? = call.argument("deviceType")
                    var data: String? = null
                    GlobalScope.launch {
                        data = PrivacyDashboard.updateTheIndividual(
                            baseUrl = baseUrl ?: "",
                            apiKey = apiKey ?: "",
                            name = name ?: "",
                            phone = phone ?: "",
                            pushNotificationToken = fcmToken,
                            deviceType = deviceType,
                            individualId = individualId ?:"",
                            email = ""
                        )
                        if (data != null) {
                            result.success(data)
                        } else {
                            result.error(
                                "GetDataAgreement error",
                                "Error occurred. Data: $data",
                                null
                            )
                        }

                    }
                }
                "InitWallet"->{
                    configureWallet(call)
                    initializeWallet(result)
                }
                "DeleteWallet"->{
                    DataWallet.deleteWallet(this) { deleteResult  ->
                        runOnUiThread {
                            when (deleteResult) {
                                is DeleteWalletResult.Success -> result.success("WalletDeleted")
                                is DeleteWalletResult.Error ->
                                    result.error("DeleteWallet failed", deleteResult.errorMessage, null)
                            }
                        }
                    }
                }
                "Backup"->{
                    DataWallet.initiateBackUp(this@MainActivity)
                    result.success(null)
                }
                "Restore"->{
                    DataWallet.deleteWallet(this) { deleteResult  ->
                        when (deleteResult ) {
                            is DeleteWalletResult.Success -> {
                                DataWallet.initiateRestore(this@MainActivity, object : RestoreCallback {
                                    override fun onRestoreSuccess() {
                                        runOnUiThread {
                                            result.success("restored")
                                        }
                                    }

                                    override fun onRestoreFailed(error: String) {
                                        runOnUiThread {
                                            result.error("restored failed", error, null)
                                        }
                                    }
                                })
                            }
                            is DeleteWalletResult.Error -> {
                                runOnUiThread {
                                    result.error("restored failed", deleteResult.errorMessage, null)
                                }
                            }
                        }
                    }
                }
                "handleNotification" -> {
                    val data = call.arguments as? Map<String, String>
                    if (data != null) {
                        // Call DataWallet directly
                        DataWallet.handlePushNotification(data.mapValues { it.value as Any })
                        Log.d("Push", "Notification handled: $data")
                    }
                    result.success(null)
                }
                "addSelfAttestedCredential" -> {
                    val arguments = call.arguments as? Map<String, Any>
                    if (arguments != null) {
                        val title = arguments["title"] as? String ?: "Self Attested"
                        val description = arguments["description"] as? String ?: "Self Attested"
                        val attributesMap = arguments["attributesMap"] as? Map<String, String> ?: mapOf()
                        val connectionName = arguments["connectionName"] as? String ?: "Test Connection"
                        val location = arguments["location"] as? String ?: "Sweden"
                        val vct = arguments["vct"] as? String ?: "open_id_for_self_attested_credentials"
                        val issuedDate = arguments["issuedDate"] as? Long ?: System.currentTimeMillis()
                        val response = SelfAttestedOpenIDCredential().add(
                            title = title,
                            description = description,
                            attributes = attributesMap,
                            connectionName = connectionName,
                            location = location,
                            issuedDate = issuedDate,
                            vct = vct,
                            logo = "https://storage.googleapis.com/igrant-api-images/data4diabetes_final.jpeg"
                        )
                        Log.d("SelfAttested", "Credential added: $response")
                        result.success(response)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Arguments were null or invalid", null)
                    }
                }
                else -> result.notImplemented()
            }
        }


    }

    /**
     * FlutterFragmentActivity.onRequestPermissionsResult dereferences its private flutterFragment
     * without a null check. While the activity is relaunched (process death or a configuration
     * change), Android can deliver a pending permission result before the fragment exists, which
     * crashes with a NullPointerException. In that case there is no Flutter fragment to receive
     * the result yet, so dropping it is safe.
     */
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        try {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        } catch (e: NullPointerException) {
            Log.w("MainActivity", "Permission result arrived before FlutterFragment was ready", e)
        }
    }

    /** Applies the wallet settings Dart sends with InitWallet and ConfigureWallet. */
    private fun configureWallet(call: MethodCall) {
        DataWallet.configureSignInRedirect(SIGN_IN_REDIRECT_URI)
        if (call.arguments == null) return
        DataWallet.configureTrust(
            when (call.argument<String>("trustMode")) {
                "disabled" -> TrustCheckMode.DISABLED
                "display" -> TrustCheckMode.DISPLAY
                else -> TrustCheckMode.ENFORCE
            }
        )
        DataWallet.configureSignedMetadata(
            when (call.argument<String>("signedMetadata")) {
                "ignore" -> SignedMetadataMode.IGNORE
                "require" -> SignedMetadataMode.REQUIRE
                else -> SignedMetadataMode.PREFER
            }
        )
        DataWallet.configureBatchIssuance(
            enabled = call.argument<Boolean>("batchEnabled") ?: true,
            keyAttestation = call.argument<Boolean>("batchKeyAttestation") ?: true,
            showCopiesLeft = call.argument<Boolean>("batchShowCopiesLeft") ?: false
        )
        wuaEnabled = call.argument<Boolean>("wuaEnabled") ?: false
        wuaBaseUrl = call.argument<String>("wuaBaseUrl")?.trim()?.ifEmpty { null }
        // Developer Options can override the number from android/wallet.properties.
        wuaCloudProjectNumber = call.argument<String>("wuaCloudProjectNumber")?.trim()?.toLongOrNull()
            ?: BuildConfig.WUA_CLOUD_PROJECT_NUMBER.toLongOrNull()
        walletViewMode = if (call.argument<String>("viewMode") == "fullScreen")
            io.igrant.data_wallet.utils.ViewMode.FullScreen
        else
            io.igrant.data_wallet.utils.ViewMode.BottomSheet
    }

    private fun walletStatusName(status: WalletStatus): String = when (status) {
        WalletStatus.Active -> "ACTIVE"
        is WalletStatus.UpdateApp -> "UPDATE_APP"
        is WalletStatus.DeviceNotAccepted -> "DEVICE_NOT_ACCEPTED"
        is WalletStatus.Revoked -> "REVOKED"
        WalletStatus.Unavailable -> "UNAVAILABLE"
    }

    private fun initializeWallet(result: MethodChannel.Result) {
        DataWallet.setNotificationListener(object : NotificationListener {
            override fun receivedNotification(notificationType: String, intent: Intent) {
                if (notificationType == MessageTypes.REQUEST_WITH_PIN_ENTRY) {
                    showLocalNotification(this@MainActivity, intent, "Please enter PIN to proceed")
                } else if (notificationType == MessageTypes.VERIFY_REQUEST) {
                    showLocalNotification(this@MainActivity, intent, "Verification request received")
                }
            }

            override fun walletReadyToUse() {}

            override fun pushNotificationResponse(status: Boolean) {}
        })
        var replied = false
        DataWallet.initializeSdk(
            this,
            object : InitializeWalletCallback {
                override fun progressUpdate(progress: Int) {
                    if (progress == InitializeWalletState.WALLET_OPENED && !replied) {
                        replied = true
                        runOnUiThread { result.success("walletReadyToUse") }
                    }
                }
            },
            viewMode = walletViewMode
        )
    }

    fun showLocalNotification(context: Context, intent: Intent, message: String) {
        val channelId = "wallet_channel_id"
        val notificationId = 101

        val pendingIntent = PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Create the Notification Channel (for Android 8.0+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val name = message
            val descriptionText = "Click to open"
            val importance = NotificationManager.IMPORTANCE_DEFAULT
            val channel = NotificationChannel(channelId, name, importance).apply {
                description = descriptionText
            }
            val notificationManager: NotificationManager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }

        // Build the notification
        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.mipmap.ic_launcher) // Replace with your app icon
            .setContentTitle(message)
            .setContentText("Click to open")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)

        // Show the notification
        val hasPermission = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                ContextCompat.checkSelfPermission(
                    context,
                    Manifest.permission.POST_NOTIFICATIONS
                ) == PackageManager.PERMISSION_GRANTED

        if (hasPermission) {
            try {
                NotificationManagerCompat.from(context).notify(notificationId, builder.build())
            } catch (e: SecurityException) {
                Log.e("Notification", "Notification permission denied", e)
            }
        } else {
            Log.w("Notification", "POST_NOTIFICATIONS permission not granted")
        }
    }

    /** Flutter and iOS name Norwegian "nb", the Android SDKs name it "no". */
    private fun androidLanguage(code: String): String = if (code == "nb") "no" else code
}