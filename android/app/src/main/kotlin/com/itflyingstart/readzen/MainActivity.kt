package com.itflyingstart.readzen

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val folders by lazy { FolderAccess(this) }
    private val translators = setOf(
        "com.google.android.apps.translate",
        "com.deepl.mobiletranslator",
        "com.microsoft.translator",
    )

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!folders.onResult(requestCode, resultCode, data)) super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        folders.dispose()
        super.onDestroy()
    }

    /** Hands text to another app, only when the reader asks for it. */
    private fun lookUp(text: String, translate: Boolean = false): Boolean {
        val intent = processText(text)
        val apps = appsFor(intent)
        if (apps.isEmpty()) return false
        // With one known translation app there is nothing to choose.
        val translator = if (translate) apps.filter { it.packageName in translators }.singleOrNull() else null
        if (translator != null) {
            intent.setClassName(translator.packageName, translator.name)
            if (start(intent)) return true
            intent.component = null
        }
        return start(Intent.createChooser(intent, null))
    }

    /** Offers text to every app that accepts it, such as an AI app. */
    private fun send(text: String): Boolean {
        // Some assistants only accept selected text, not shared text. Android shows the first two on top.
        val selected = processText(text)
        val assistants = appsFor(selected)
            .filter { it.packageName !in translators }
            .sortedByDescending { it.packageName == "com.google.android.googlequicksearchbox" }
            .map { Intent(selected).setClassName(it.packageName, it.name) }
        val shared = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        return start(Intent.createChooser(shared, null).putExtra(Intent.EXTRA_INITIAL_INTENTS, assistants.toTypedArray()))
    }

    private fun processText(text: String) = Intent(Intent.ACTION_PROCESS_TEXT)
        .setType("text/plain")
        .putExtra(Intent.EXTRA_PROCESS_TEXT, text)
        .putExtra(Intent.EXTRA_PROCESS_TEXT_READONLY, true)

    @Suppress("DEPRECATION")
    private fun appsFor(intent: Intent) = packageManager.queryIntentActivities(intent, 0).map { it.activityInfo }

    private fun start(intent: Intent): Boolean = try {
        startActivity(intent)
        true
    } catch (e: ActivityNotFoundException) {
        false
    } catch (e: SecurityException) {
        false // an app that lists itself but does not let others open it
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
                "translate" -> result.success(lookUp(call.arguments as String, translate = true))
                "send" -> result.success(send(call.arguments as String))
                "pickFolder" -> folders.pick(result)
                "pickDownload" -> folders.pickDownload(result)
                "copyDocument" -> folders.copy(call, result)
                else -> result.notImplemented()
            }
        }
    }
}
