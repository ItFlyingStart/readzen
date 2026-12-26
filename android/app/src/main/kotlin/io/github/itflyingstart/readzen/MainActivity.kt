package io.github.itflyingstart.readzen

import android.content.ActivityNotFoundException
import android.content.Intent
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
                "freeSpace" -> result.success(filesDir.usableSpace)
                "pickFolder" -> folders.pick(result)
                "copyDocument" -> folders.copy(call, result)
                else -> result.notImplemented()
            }
        }
    }
}
