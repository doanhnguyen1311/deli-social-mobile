package com.example.deli_social_mobile

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.content.pm.PackageInfoCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val apk by lazy { File(cacheDir, "updates/deli-social.apk") }
    private var permissionResult: MethodChannel.Result? = null
    private val installRequest = 5102

    private fun canInstall() = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
        packageManager.canRequestPackageInstalls()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "deli_social/update")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "version" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
                        "prepare" -> {
                            if (canInstall()) {
                                result.success(apk.path)
                            } else if (permissionResult != null) {
                                result.error("BUSY", "Đang chờ cấp quyền.", null)
                            } else {
                                val intent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName"))
                                startActivityForResult(intent, installRequest)
                                permissionResult = result
                            }
                        }
                        "installApk" -> install(call.argument<String>("version"), result)
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) {
                    result.error("UPDATE_ERROR", "Không mở được cài đặt Android.", null)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == installRequest) {
            permissionResult?.success(if (canInstall()) apk.path else null)
            permissionResult = null
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    @Suppress("DEPRECATION")
    private fun install(version: String?, result: MethodChannel.Result) {
        Thread {
            val valid = runCatching {
                val current = packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES)
                val next = packageManager.getPackageArchiveInfo(apk.path, PackageManager.GET_SIGNATURES)
                next != null && next.packageName == packageName && next.versionName == version &&
                    PackageInfoCompat.getLongVersionCode(next) > PackageInfoCompat.getLongVersionCode(current) &&
                    !current.signatures.isNullOrEmpty() && current.signatures.contentEquals(next.signatures)
            }.getOrDefault(false)
            runOnUiThread {
                if (!valid) {
                    result.error("INVALID_APK", "APK không đúng ứng dụng, phiên bản hoặc chữ ký.", null)
                    return@runOnUiThread
                }
                try {
                    val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", apk)
                    startActivity(Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(uri, "application/vnd.android.package-archive")
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    })
                    result.success(null)
                } catch (_: Exception) {
                    result.error("INSTALL_FAILED", "Không mở được trình cài đặt Android.", null)
                }
            }
        }.start()
    }
}
