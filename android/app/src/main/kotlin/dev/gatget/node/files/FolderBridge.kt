package dev.gatget.node.files

import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.StatFs
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.FileNotFoundException
import java.util.concurrent.Executors

/**
 * Folders of the phone the user gave the app for good (docs/adr/0041), as a
 * file system. There is no storage permission: Android keeps the list of the
 * folders, and only what is on it right now is touched.
 *
 * Only folders of Android's own storage (internal, memory card, USB): there
 * the id of a document is its path, so a name leads to exactly one file.
 * Other apps that offer folders promise nothing of that kind.
 *
 * Works without an activity, for the synchronisation in the background.
 */
class FolderBridge(private val context: Context, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private class Problem(val code: String) : Exception()

    private class Handle(val file: ParcelFileDescriptor, var at: Long)

    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(messenger, "dev.gatget.node/folders")
    private val resolver = context.contentResolver

    /** Only touched on [io]. */
    private val open = mutableMapOf<Int, Handle>()
    private var nextId = 1

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        io.execute {
            open.values.forEach { runCatching { it.file.close() } }
            open.clear()
        }
        io.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        fun path(name: String = "path"): String = call.argument<String>(name)!!
        fun handle(): Handle = open[call.argument<Int>("id")!!] ?: throw Problem("closed")
        val tree = call.argument<String>("tree")
        when (call.method) {
            "folders" -> run(result) { held().map(Uri::toString) }
            "release" -> run(result) {
                val uri = Uri.parse(tree)
                if (resolver.persistedUriPermissions.any { it.uri == uri }) {
                    resolver.releasePersistableUriPermission(uri, FLAGS)
                }
            }
            "stat" -> run(result) { stat(tree!!, path()) }
            "list" -> run(result) { list(tree!!, path()) }
            "create" -> run(result) { create(tree!!, path(), call.argument<Boolean>("directory") == true) }
            "rename" -> run(result) { rename(tree!!, path("from"), path("to")) }
            "delete" -> run(result) { delete(tree!!, path(), call.argument<Boolean>("directory") == true) }
            "space" -> run(result) { space(tree!!) }
            "open" -> run(result) {
                val writes = call.argument<Boolean>("write") == true
                val file = resolver.openFileDescriptor(document(tree!!, path()), if (writes) "rw" else "r")
                    ?: throw Problem("notFound")
                val id = nextId++
                open[id] = Handle(file, call.argument<Number>("offset")?.toLong() ?: 0)
                id
            }
            "read" -> run(result) {
                val h = handle()
                val buffer = ByteArray(call.argument<Int>("max")!!.coerceIn(1, MAX_PIECE))
                // With a position of its own, writing goes on where it was.
                val at = call.argument<Number>("at")?.toLong()
                val n = Os.pread(h.file.fileDescriptor, buffer, 0, buffer.size, at ?: h.at)
                if (at == null) h.at += n.coerceAtLeast(0)
                if (n <= 0) ByteArray(0) else if (n == buffer.size) buffer else buffer.copyOf(n)
            }
            "write" -> run(result) {
                val h = handle()
                val bytes = call.argument<ByteArray>("bytes")!!
                var done = 0
                while (done < bytes.size) {
                    val n = Os.pwrite(h.file.fileDescriptor, bytes, done, bytes.size - done, h.at)
                    if (n <= 0) throw Problem("io")
                    done += n
                    h.at += n
                }
            }
            "seek" -> run(result) { handle().at = call.argument<Number>("offset")!!.toLong() }
            "setSize" -> run(result) { Os.ftruncate(handle().file.fileDescriptor, call.argument<Number>("size")!!.toLong()) }
            "sync" -> run(result) { Os.fsync(handle().file.fileDescriptor) }
            "fstat" -> run(result) {
                val s = Os.fstat(handle().file.fileDescriptor)
                mapOf("size" to s.st_size, "modified" to s.st_mtime * 1000, "directory" to false)
            }
            "close" -> run(result) { open.remove(call.argument<Int>("id")!!)?.file?.close() }
            else -> result.notImplemented()
        }
    }

    /** Folders the app may read and write, now. */
    private fun held(): List<Uri> = resolver.persistedUriPermissions
        .filter { it.isReadPermission && it.isWritePermission && it.uri.authority == STORAGE }
        .map { it.uri }

    private fun document(tree: String, path: String): Uri {
        val root = Uri.parse(tree)
        if (root !in held()) throw Problem("gone")
        val parts = path.split('/').filter(String::isNotEmpty)
        if (!path.startsWith('/') || parts.any { it == "." || it == ".." || '\u0000' in it }) throw Problem("name")
        val top = DocumentsContract.getTreeDocumentId(root)
        val below = parts.joinToString("/")
        val id = if (below.isEmpty()) top else if (top.endsWith(':')) top + below else "$top/$below"
        return DocumentsContract.buildDocumentUriUsingTree(root, id)
    }

    private fun describe(c: Cursor): Map<String, Any?> {
        fun column(name: String): Int? = c.getColumnIndex(name).takeIf { it >= 0 && !c.isNull(it) }
        return mapOf(
            "name" to column(Document.COLUMN_DISPLAY_NAME)?.let(c::getString).orEmpty(),
            "directory" to (column(Document.COLUMN_MIME_TYPE)?.let(c::getString) == Document.MIME_TYPE_DIR),
            "size" to (column(Document.COLUMN_SIZE)?.let(c::getLong) ?: 0L),
            "modified" to column(Document.COLUMN_LAST_MODIFIED)?.let(c::getLong),
        )
    }

    private fun find(uri: Uri): Map<String, Any?>? = try {
        resolver.query(uri, COLUMNS, null, null, null)?.use { if (it.moveToFirst()) describe(it) else null }
    } catch (e: Exception) {
        // The storage says that something is missing with one of these.
        if (e is FileNotFoundException || e is IllegalArgumentException) null else throw e
    }

    /** The folder itself is missing: the card is out, or it was deleted. */
    private fun top(tree: String): Map<String, Any?> = find(document(tree, "/")) ?: throw Problem("gone")

    private fun stat(tree: String, path: String): Map<String, Any?> = find(document(tree, path)) ?: run {
        top(tree)
        throw Problem("notFound")
    }

    private fun list(tree: String, path: String): List<Map<String, Any?>> {
        if (stat(tree, path)["directory"] != true) throw Problem("notFound")
        val at = document(tree, path)
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(at, DocumentsContract.getDocumentId(at))
        val found = mutableListOf<Map<String, Any?>>()
        // Nothing is not the same as empty: whoever takes a folder for empty
        // might delete the other side of it.
        val cursor = resolver.query(children, COLUMNS, null, null, null) ?: throw Problem("io")
        cursor.use {
            if (it.extras?.getString(DocumentsContract.EXTRA_ERROR) != null) throw Problem("io")
            while (it.moveToNext()) found.add(describe(it))
        }
        top(tree)
        return found
    }

    private fun parent(path: String) = path.trimEnd('/').substringBeforeLast('/').ifEmpty { "/" }

    private fun name(path: String) = path.trimEnd('/').substringAfterLast('/')

    /**
     * Android changes a name that is taken or that it does not like, instead
     * of saying no. What it made then goes away again.
     */
    private fun create(tree: String, path: String, directory: Boolean) {
        if (find(document(tree, path)) != null) throw Problem("exists")
        if (stat(tree, parent(path))["directory"] != true) throw Problem("notFound")
        val type = if (directory) Document.MIME_TYPE_DIR else BINARY
        val made = DocumentsContract.createDocument(resolver, document(tree, parent(path)), type, name(path))
            ?: throw Problem("io")
        if (nameOf(made) == name(path)) return
        val taken = find(document(tree, path)) != null
        // Empty, and made a moment ago by this very call.
        DocumentsContract.deleteDocument(resolver, made)
        throw Problem(if (taken) "exists" else "name")
    }

    private fun nameOf(uri: Uri): String = DocumentsContract.getDocumentId(uri).substringAfter(':').substringAfterLast('/')

    private fun rename(tree: String, from: String, to: String) {
        if (name(from).isEmpty() || name(to).isEmpty()) throw Problem("protected")
        val source = document(tree, from)
        stat(tree, from)
        val sameFolder = parent(from) == parent(to)
        val sameName = name(from) == name(to)
        if (sameFolder && sameName) return
        // Capitals do not make another file here, but they can be changed.
        val onlyCase = sameFolder && name(from).equals(name(to), ignoreCase = true)
        if (!onlyCase && find(document(tree, to)) != null) throw Problem("exists")
        if (stat(tree, parent(to))["directory"] != true) throw Problem("notFound")
        if (sameFolder) {
            val start = if (onlyCase) renamed(source, name(from) + ".gatget-" + System.nanoTime().toString(36)) else source
            try {
                renamed(start, name(to))
            } catch (e: Exception) {
                if (onlyCase) runCatching { renamed(start, name(from)) }
                throw e
            }
            return
        }
        // Under a name of its own on the way, so that it meets nothing.
        val way = if (sameName) source else renamed(source, name(from) + ".gatget-" + System.nanoTime().toString(36))
        val moved = try {
            DocumentsContract.moveDocument(resolver, way, document(tree, parent(from)), document(tree, parent(to)))
                ?: throw Problem("io")
        } catch (e: Exception) {
            if (!sameName) runCatching { renamed(way, name(from)) }
            throw if (e is IllegalStateException) Problem("exists") else e
        }
        if (sameName) return
        val there = document(tree, parent(to).trimEnd('/') + "/" + nameOf(moved))
        try {
            renamed(there, name(to))
        } catch (e: Exception) {
            runCatching {
                DocumentsContract.moveDocument(resolver, there, document(tree, parent(to)), document(tree, parent(from)))
                renamed(document(tree, parent(from).trimEnd('/') + "/" + nameOf(moved)), name(from))
            }
            throw e
        }
    }

    /** As with [create]: another name than asked for is taken back. */
    private fun renamed(uri: Uri, name: String): Uri {
        val before = nameOf(uri)
        // Without an answer the document kept its id: nothing happened.
        val after = DocumentsContract.renameDocument(resolver, uri, name) ?: throw Problem("io")
        if (nameOf(after) == name) return after
        runCatching { DocumentsContract.renameDocument(resolver, after, before) }
        throw Problem("exists")
    }

    /** Android would delete a directory with all that is in it: only an empty one. */
    private fun delete(tree: String, path: String, directory: Boolean) {
        if (name(path).isEmpty()) throw Problem("protected")
        val now = stat(tree, path)
        if (now["directory"] != directory) throw Problem("changed")
        // Android hides what other apps keep there, so it would look empty.
        val id = DocumentsContract.getDocumentId(document(tree, path)).substringAfter(':').lowercase()
        if (directory && (id == "android" || id.startsWith("android/"))) throw Problem("protected")
        if (directory && list(tree, path).isNotEmpty()) throw Problem("notEmpty")
        if (!DocumentsContract.deleteDocument(resolver, document(tree, path))) throw Problem("io")
    }

    /** Only the internal storage tells without a permission. */
    private fun space(tree: String): Map<String, Any?>? {
        // "home:" are the documents, up to Android 10.
        val volume = DocumentsContract.getTreeDocumentId(Uri.parse(tree)).substringBefore(':')
        if (volume != "primary" && volume != "home") return null
        @Suppress("DEPRECATION")
        val disk = StatFs(Environment.getExternalStorageDirectory().path)
        return mapOf("total" to disk.totalBytes, "free" to disk.availableBytes)
    }

    private fun run(result: MethodChannel.Result, action: () -> Any?) {
        io.execute {
            val answer = runCatching(action)
            main.post { answer.fold({ result.success(if (it is Unit) null else it) }, { result.error(code(it), null, null) }) }
        }
    }

    private fun code(e: Throwable?): String = when {
        e == null -> "io"
        e is Problem -> e.code
        e is ErrnoException && e.errno == OsConstants.ENOSPC -> "full"
        e is ErrnoException && e.errno == OsConstants.EROFS -> "readOnly"
        e is SecurityException -> "gone"
        e is FileNotFoundException -> if (e.cause == null) "notFound" else code(e.cause)
        else -> code(e.cause)
    }

    companion object {
        const val STORAGE = "com.android.externalstorage.documents"
        const val FLAGS = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        private const val BINARY = "application/octet-stream"
        private const val MAX_PIECE = 1024 * 1024
        private val COLUMNS = arrayOf(
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_MIME_TYPE,
            Document.COLUMN_SIZE,
            Document.COLUMN_LAST_MODIFIED,
        )
    }
}
