package com.miqass.media

import android.content.Context
import android.graphics.Bitmap
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

/** إطارات حية: خيط خلفي للمعاينة، وقراءة متزامنة للتمرير والتصدير. النتيجة: العرض، الارتفاع، RGBA */
class Preview(private val ctx: () -> Context) {
    private class Request(val path: String, val ms: Int, val side: Int)
    private class Result(val path: String, val data: ByteArray)

    private val worker = Executors.newSingleThreadExecutor()
    private val background = HashMap<String, FrameReader>()   // يخص خيط worker
    private val direct = HashMap<String, FrameReader>()       // يخص خيط Godot
    private val wanted = ConcurrentHashMap<String, Request>()
    private val ready = ConcurrentHashMap<String, Result>()
    private val last = HashMap<String, Request>()

    private fun decode(readers: HashMap<String, FrameReader>, key: String, path: String, ms: Int, side: Int): ByteArray {
        var reader = readers[key]
        if (reader?.path != path) {
            reader?.close()
            readers.remove(key)
            reader = FrameReader(ctx(), path)
            readers[key] = reader
        }
        val bmp = reader!!.frame(ms * 1000L, side) ?: return ByteArray(0)
        return pack(bmp)
    }

    private fun pack(bmp: Bitmap): ByteArray {
        val data = ByteArray(8 + bmp.width * bmp.height * 4)
        val b = ByteBuffer.wrap(data).order(ByteOrder.LITTLE_ENDIAN)
        b.putInt(bmp.width).putInt(bmp.height)
        bmp.copyPixelsToBuffer(b)
        return data
    }

    /** يطلب إطاراً دون انتظار، ويعيد آخر إطار جاهز (أو فارغاً) */
    fun poll(key: String, path: String, ms: Int, side: Int): ByteArray {
        val before = last[key]
        val same = before != null && before.path == path && before.ms == ms && before.side == side
        if (!same) enqueue(key, Request(path, ms, side))
        val got = ready.remove(key) ?: return ByteArray(0)
        return if (got.path == path) got.data else ByteArray(0)
    }

    private fun enqueue(key: String, request: Request) {
        last[key] = request
        val queued = wanted.put(key, request) != null
        if (!queued) worker.execute {
            val r = wanted.remove(key) ?: return@execute
            try {
                val data = decode(background, key, r.path, r.ms, r.side)
                if (data.isNotEmpty()) ready[key] = Result(r.path, data)
            } catch (_: Exception) {
                background.remove(key)?.close()
            }
        }
    }

    fun now(key: String, path: String, ms: Int, side: Int): ByteArray = try {
        decode(direct, key, path, ms, side)
    } catch (_: Exception) {
        direct.remove(key)?.close()
        ByteArray(0)
    }

    fun close() {
        wanted.clear()
        last.clear()
        worker.execute {
            background.values.forEach { it.close() }
            background.clear()
            ready.clear()
        }
        direct.values.forEach { it.close() }
        direct.clear()
    }
}
