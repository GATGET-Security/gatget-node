package dev.gatget.node.files

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.system.ErrnoException
import android.system.OsConstants
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.Closeable
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.security.MessageDigest
import java.util.Collections
import java.util.concurrent.Executors

/**
 * Files of the phone for the file manager (docs/adr/0029): only what the user
 * picks in the system's own pickers, no storage permission. Content passes in
 * pieces. Errors carry a code only, no names or paths.
 */
class FilesBridge(private val activity: Activity, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    // One thread: pieces of a file stay in order.
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(messenger, "dev.gatget.node/files")
    private val waiting = mutableMapOf<Int, MethodChannel.Result>()

    /** What the user picked, or was made in a folder they picked. Nothing else is touched. */
    private val chosen: MutableSet<String> = Collections.synchronizedSet(mutableSetOf())

    /** Only touched on [io]. */
    private val open = mutableMapOf<Int, Closeable>()
    private var nextId = 1

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        io.execute {
            open.values.forEach { runCatching { it.close() } }
            open.clear()
        }
        io.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickFiles" -> start(
                PICK,
                Intent(Intent.ACTION_OPEN_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .setType("*/*")
                    .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION),
                result,
            )
            "pickFolder" -> start(
                FOLDER,
                Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                    .addFlags(FolderBridge.FLAGS or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION),
                result,
            )
            // For good: docs/adr/0041.
            "keepFolder" -> start(
                KEEP,
                Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                    // Otherwise it begins at the top, which nobody may hand out,
                    // or in "Downloads" with everything else hidden.
                    .putExtra(
                        DocumentsContract.EXTRA_INITIAL_URI,
                        DocumentsContract.buildDocumentUri(FolderBridge.STORAGE, "primary:Documents"),
                    )
                    .addFlags(FolderBridge.FLAGS or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION),
                result,
            )
            "pickDestination" -> start(
                DESTINATION,
                Intent(Intent.ACTION_CREATE_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    // A more precise type would make the system append endings.
                    .setType(BINARY)
                    .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name").orEmpty())
                    .addFlags(FolderBridge.FLAGS or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION),
                result,
            )
            "create" -> run(result) {
                val parent = chosen(call.argument<String>("parent")!!)
                val type = if (call.argument<Boolean>("directory") == true) DocumentsContract.Document.MIME_TYPE_DIR else BINARY
                DocumentsContract.createDocument(
                    activity.contentResolver,
                    document(parent),
                    type,
                    call.argument<String>("name")!!,
                )?.let(::choose)
            }
            "openRead" -> run(result) {
                val stream = activity.contentResolver.openInputStream(chosen(call.argument<String>("uri")!!))!!
                skip(stream, call.argument<Number>("offset")?.toLong() ?: 0)
                keep(stream)
            }
            "read" -> run(result) {
                val buffer = ByteArray(call.argument<Int>("max")!!.coerceIn(1, MAX_PIECE))
                val n = (open.getValue(call.argument<Int>("id")!!) as InputStream).read(buffer)
                if (n <= 0) ByteArray(0) else if (n == buffer.size) buffer else buffer.copyOf(n)
            }
            "openWrite" -> run(result) {
                val uri = chosen(call.argument<String>("uri")!!)
                val offset = call.argument<Number>("offset")?.toLong() ?: 0
                keep(if (offset == 0L) activity.contentResolver.openOutputStream(uri, "wt")!! else append(uri, offset))
            }
            "size" -> run(result) { describe(chosen(call.argument<String>("uri")!!))["size"] }
            "digest" -> run(result) { digest(chosen(call.argument<String>("uri")!!)) }
            "keep" -> run(result) {
                val uri = Uri.parse(call.argument<String>("uri")!!)
                require(uri.toString() in chosen)
                val flags = if (call.argument<Boolean>("write") == true) FolderBridge.FLAGS else Intent.FLAG_GRANT_READ_URI_PERMISSION
                val held = activity.contentResolver.persistedUriPermissions.any { it.uri == uri }
                activity.contentResolver.takePersistableUriPermission(uri, flags)
                if (held) "held" else "new"
            }
            "release" -> run(result) {
                val uri = Uri.parse(call.argument<String>("uri")!!)
                activity.contentResolver.persistedUriPermissions.find { it.uri == uri }?.let {
                    var flags = 0
                    if (it.isReadPermission) flags = flags or Intent.FLAG_GRANT_READ_URI_PERMISSION
                    if (it.isWritePermission) flags = flags or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    activity.contentResolver.releasePersistableUriPermission(uri, flags)
                }
            }
            "write" -> run(result) {
                (open.getValue(call.argument<Int>("id")!!) as OutputStream).write(call.argument<ByteArray>("bytes")!!)
            }
            "close" -> run(result) { open.remove(call.argument<Int>("id")!!)?.close() }
            "delete" -> run(result) {
                val uri = chosen(call.argument<String>("uri")!!)
                if (call.argument<Boolean>("onlyEmpty") != true || describe(uri)["size"] == 0L) {
                    DocumentsContract.deleteDocument(activity.contentResolver, uri)
                }
            }
            "modified" -> run(result) { describe(chosen(call.argument<String>("uri")!!))["modified"] }
            "keepAwake" -> {
                if (call.argument<Boolean>("enabled") == true) {
                    activity.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                } else {
                    activity.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** Chosen since the app started, or before that and remembered by Android for a transfer. */
    private fun chosen(uri: String): Uri {
        val parsed = Uri.parse(uri)
        require(uri in chosen || isRemembered(parsed))
        return parsed
    }

    private fun isRemembered(uri: Uri): Boolean = activity.contentResolver.persistedUriPermissions.any {
        it.uri == uri || uri.authority == it.uri.authority && DocumentsContract.isTreeUri(it.uri) &&
            DocumentsContract.isTreeUri(uri) &&
            DocumentsContract.getTreeDocumentId(uri) == DocumentsContract.getTreeDocumentId(it.uri)
    }

    /** Goes on behind the first [offset] bytes. What is behind them is dropped. */
    private fun append(uri: Uri, offset: Long): OutputStream {
        val file = activity.contentResolver.openFileDescriptor(uri, "rw")!!
        val stream = ParcelFileDescriptor.AutoCloseOutputStream(file)
        try {
            check(stream.channel.size() >= offset)
            stream.channel.truncate(offset).position(offset)
        } catch (e: IOException) {
            stream.close()
            throw e
        } catch (e: IllegalStateException) {
            stream.close()
            throw e
        }
        return stream
    }

    private fun digest(uri: Uri): String {
        val sum = MessageDigest.getInstance("SHA-256")
        activity.contentResolver.openInputStream(uri)!!.use {
            val buffer = ByteArray(MAX_PIECE)
            while (true) {
                val n = it.read(buffer)
                if (n < 0) break
                sum.update(buffer, 0, n)
            }
        }
        return sum.digest().joinToString("") { "%02x".format(it) }
    }

    private fun choose(uri: Uri): String? = uri.toString().takeIf { uri.scheme == "content" }?.also { chosen.add(it) }

    private fun keep(stream: Closeable): Int = nextId++.also { open[it] = stream }

    /** The folder itself, if [uri] is what the picker returned. */
    private fun document(uri: Uri): Uri = if (DocumentsContract.isDocumentUri(activity, uri)) {
        uri
    } else {
        DocumentsContract.buildDocumentUriUsingTree(uri, DocumentsContract.getTreeDocumentId(uri))
    }

    private fun skip(stream: InputStream, bytes: Long) {
        var left = bytes
        while (left > 0) {
            val n = stream.skip(left)
            if (n > 0) {
                left -= n
            } else {
                check(stream.read() >= 0)
                left--
            }
        }
    }

    private fun run(result: MethodChannel.Result, action: () -> Any?) {
        io.execute {
            val answer = runCatching(action)
            main.post {
                answer.fold(
                    { result.success(if (it is Unit || it is Boolean) null else it) },
                    { result.error(if (isFull(it)) "full" else "io", null, null) },
                )
            }
        }
    }

    private fun isFull(e: Throwable?): Boolean =
        e != null && ((e as? ErrnoException)?.errno == OsConstants.ENOSPC || isFull(e.cause))

    private fun start(code: Int, intent: Intent, result: MethodChannel.Result) {
        if (waiting.containsKey(code)) return result.error("busy", null, null)
        waiting[code] = result
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, code)
        } catch (_: ActivityNotFoundException) {
            waiting.remove(code)
            result.error("unsupported", null, null)
        }
    }

    /** Returns whether the result was for this class. */
    fun onActivityResult(code: Int, resultCode: Int, data: Intent?): Boolean {
        if (code !in listOf(PICK, FOLDER, DESTINATION, KEEP)) return false
        val result = waiting.remove(code) ?: return true
        if (resultCode != Activity.RESULT_OK || data == null) {
            result.success(null)
        } else if (code == PICK) {
            val clip = data.clipData
            val uris = if (clip != null) (0 until clip.itemCount).map { clip.getItemAt(it).uri } else listOfNotNull(data.data)
            run(result) { uris.filter { choose(it) != null }.map(::describe) }
        } else if (code == KEEP) {
            val uri = data.data
            if (uri?.authority != FolderBridge.STORAGE) return true.also { result.error("otherApp", null, null) }
            run(result) {
                activity.contentResolver.takePersistableUriPermission(uri, FolderBridge.FLAGS)
                uri.toString()
            }
        } else {
            result.success(data.data?.let(::choose))
        }
        return true
    }

    private fun describe(uri: Uri): Map<String, Any?> {
        // All columns: not every app that offers files knows the last one.
        return activity.contentResolver.query(uri, null, null, null, null)?.use {
            if (!it.moveToFirst()) return@use null
            fun column(name: String): Int? = it.getColumnIndex(name).takeIf { i -> i >= 0 && !it.isNull(i) }
            mapOf(
                "uri" to uri.toString(),
                "name" to column(OpenableColumns.DISPLAY_NAME)?.let(it::getString).orEmpty(),
                "size" to column(OpenableColumns.SIZE)?.let(it::getLong),
                "modified" to column(DocumentsContract.Document.COLUMN_LAST_MODIFIED)?.let(it::getLong),
            )
        } ?: mapOf("uri" to uri.toString(), "name" to "", "size" to null, "modified" to null)
    }

    private companion object {
        const val PICK = 0x6711
        const val FOLDER = 0x6712
        const val DESTINATION = 0x6713
        const val KEEP = 0x6714
        const val BINARY = "application/octet-stream"
        const val MAX_PIECE = 1024 * 1024
    }
}
