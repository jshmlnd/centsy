package com.expensetracker.expense_tracker

import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

/** Its own class so it can't clash with a plugin's FileProvider. */
class UpdateFileProvider : FileProvider()

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "centsy/update")
            .setMethodCallHandler { call, result ->
                if (call.method != "install") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val apk = File(call.arguments as String)
                // Reading the signature hashes the whole APK: not on the UI thread.
                thread {
                    val ours = runCatching { isOurUpdate(apk) }.getOrDefault(false)
                    runOnUiThread {
                        if (ours) {
                            install(apk, result)
                        } else {
                            result.error("untrusted_apk", "Not a Centsy update.", null)
                        }
                    }
                }
            }
    }

    /** Same package and signing key as the installed app. */
    // GET_SIGNING_CERTIFICATES can return nothing for an APK file on some
    // Android versions; GET_SIGNATURES works from minSdk up.
    @Suppress("DEPRECATION")
    private fun isOurUpdate(apk: File): Boolean {
        val flags = PackageManager.GET_SIGNATURES
        val update = packageManager.getPackageArchiveInfo(apk.path, flags) ?: return false
        if (update.packageName != packageName) return false
        val installed = packageManager.getPackageInfo(packageName, flags).signatures
        return !installed.isNullOrEmpty() && installed.contentEquals(update.signatures)
    }

    private fun install(apk: File, result: MethodChannel.Result) {
        try {
            val uri = FileProvider.getUriForFile(this, "$packageName.update", apk)
            // Android asks to allow installs from this app the first time.
            startActivity(
                Intent(Intent.ACTION_VIEW)
                    .setDataAndType(uri, "application/vnd.android.package-archive")
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
            )
            result.success(null)
        } catch (e: Exception) {
            result.error("install_failed", e.message, null)
        }
    }
}
