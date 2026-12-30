package io.github.itflyingstart.readzen

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Lists and copies books from a folder the user picks in Android's own picker.
 * This needs no storage permission, and access ends when the app closes.
 */
class FolderAccess(private val activity: Activity) {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null

    fun pick(result: MethodChannel.Result) = open(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), REQUEST, result)

    /** Lets the user choose one file, starting in Download instead of the folder used last. */
    fun pickDownload(result: MethodChannel.Result) {
        val downloads = DocumentsContract.buildDocumentUri("com.android.externalstorage.documents", "primary:Download")
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
            .putExtra(INITIAL_URI, downloads) // Android 7 ignores this
        open(intent, FILE_REQUEST, result)
    }

    private fun open(intent: Intent, request: Int, result: MethodChannel.Result) {
        if (pending != null) return result.error("busy", null, null)
        pending = result
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, request)
        } catch (e: ActivityNotFoundException) {
            pending = null
            result.error("unavailable", null, null)
        }
    }

    fun onResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST && requestCode != FILE_REQUEST) return false
        val result = pending ?: return true
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) result.success(null)
        else inBackground(result) { if (requestCode == REQUEST) list(uri) else describe(uri) }
        return true
    }

    fun copy(call: MethodCall, result: MethodChannel.Result) = inBackground(result) {
        val source = Uri.parse(call.argument<String>("uri")!!)
        val target = File(call.argument<String>("path")!!)
        activity.contentResolver.openInputStream(source)!!.use { input ->
            target.outputStream().use { input.copyTo(it) }
        }
        null
    }

    fun dispose() {
        worker.shutdownNow()
    }

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) = worker.execute {
        try {
            val value = work()
            main.post { result.success(value) }
        } catch (e: Exception) {
            // No message, because it can contain the name of a file.
            main.post { result.error("failed", null, null) }
        }
    }

    private fun describe(file: Uri): Map<String, Any?> =
        activity.contentResolver.query(file, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)!!.use { c ->
            c.moveToFirst()
            mapOf("uri" to file.toString(), "name" to (c.getString(0) ?: ""), "size" to if (c.isNull(1)) null else c.getLong(1))
        }

    private fun list(tree: Uri): Map<String, Any?> {
        val files = ArrayList<Map<String, Any?>>()
        val root = DocumentsContract.getTreeDocumentId(tree)
        val waiting = ArrayDeque(listOf(root to emptyList<String>()))
        val seen = hashSetOf(root)
        while (waiting.isNotEmpty() && files.size < MAX_FILES) {
            val (id, folders) = waiting.removeFirst()
            val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, id)
            activity.contentResolver.query(children, COLUMNS, null, null, null)?.use { c ->
                while (c.moveToNext() && files.size < MAX_FILES) {
                    val child = c.getString(0)
                    val name = c.getString(1) ?: continue
                    if (c.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR) {
                        if (folders.size < MAX_DEPTH && !name.startsWith(".") && seen.add(child)) waiting.add(child to folders + name)
                    } else if (BOOKS.any { name.endsWith(it, true) }) {
                        files.add(
                            mapOf(
                                "uri" to DocumentsContract.buildDocumentUriUsingTree(tree, child).toString(),
                                "name" to name,
                                "size" to if (c.isNull(3)) null else c.getLong(3),
                                "folders" to folders,
                            ),
                        )
                    }
                }
            }
        }
        val self = DocumentsContract.buildDocumentUriUsingTree(tree, root)
        val name = activity.contentResolver.query(self, COLUMNS, null, null, null)?.use { if (it.moveToFirst()) it.getString(1) else null }
        return mapOf("name" to (name ?: ""), "files" to files)
    }

    private companion object {
        const val REQUEST = 0x525A
        const val FILE_REQUEST = 0x525B

        /** DocumentsContract.EXTRA_INITIAL_URI, which Android 7 does not have. */
        const val INITIAL_URI = "android.provider.extra.INITIAL_URI"

        /** The same list is in book_repository.dart. */
        val BOOKS = listOf(".epub", ".mobi", ".azw", ".azw3", ".prc", ".fb2", ".fb2.zip", ".fbz", ".html", ".htm", ".xhtml", ".txt")
        const val MAX_FILES = 2000
        const val MAX_DEPTH = 8
        val COLUMNS = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
        )
    }
}
