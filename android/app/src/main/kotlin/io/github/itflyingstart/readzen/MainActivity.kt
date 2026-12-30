package io.github.itflyingstart.readzen

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val folders by lazy { FolderAccess(this) }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!folders.onResult(requestCode, resultCode, data)) super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        folders.dispose()
        super.onDestroy()
    }

    /** Hands text to another app, only when the reader asks for it. */
    private fun lookUp(text: String): Boolean {
        val intent = Intent(Intent.ACTION_PROCESS_TEXT)
            .setType("text/plain")
            .putExtra(Intent.EXTRA_PROCESS_TEXT, text)
            .putExtra(Intent.EXTRA_PROCESS_TEXT_READONLY, true)
        @Suppress("DEPRECATION")
        if (packageManager.queryIntentActivities(intent, 0).isEmpty()) return false
        return try {
            startActivity(Intent.createChooser(intent, null))
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "readzen/system").setMethodCallHandler { call, result ->
            when (call.method) {
                "openTtsSettings" -> try {
                    startActivity(Intent("com.android.settings.TTS_SETTINGS"))
                    result.success(true)
                } catch (e: ActivityNotFoundException) {
                    result.success(false)
                }
                "openLink" -> try {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.arguments as String)))
                    result.success(true)
                } catch (e: ActivityNotFoundException) {
                    result.success(false)
                }
                "freeSpace" -> result.success(filesDir.usableSpace)
                "lookUp" -> result.success(lookUp(call.arguments as String))
                "pickFolder" -> folders.pick(result)
                "pickDownload" -> folders.pickDownload(result)
                "copyDocument" -> folders.copy(call, result)
                else -> result.notImplemented()
            }
        }
    }
}
