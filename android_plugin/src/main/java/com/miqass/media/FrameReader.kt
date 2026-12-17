package com.miqass.media

import android.content.Context
import android.graphics.Bitmap
import android.graphics.ImageFormat
import android.media.*
import android.net.Uri
import kotlin.math.abs

/** قراءة متتابعة لإطارات الفيديو: المشفّر يبقى مفتوحاً ولا نبحث من جديد لكل إطار */
class FrameReader(ctx: Context, val path: String) {
    private val extractor = MediaExtractor()
    private val codec: MediaCodec
    private val info = MediaCodec.BufferInfo()
    private var rotation = 0
    private var inputDone = false
    private var ended = false
    private var position = -1L
    private var last: Bitmap? = null
    private var lastSide = 0
    private var asked = -1L

    init {
        if (path.startsWith("content://")) extractor.setDataSource(ctx, Uri.parse(path), null) else extractor.setDataSource(path)
        var format: MediaFormat? = null
        for (i in 0 until extractor.trackCount) {
            val f = extractor.getTrackFormat(i)
            if (f.getString(MediaFormat.KEY_MIME)!!.startsWith("video/")) { extractor.selectTrack(i); format = f; break }
        }
        val input = checkNotNull(format)
        if (input.containsKey(MediaFormat.KEY_ROTATION)) rotation = input.getInteger(MediaFormat.KEY_ROTATION)
        // ندوّر بأنفسنا لأن المخرجات في الذاكرة لا تُدوَّر تلقائياً
        input.setInteger(MediaFormat.KEY_ROTATION, 0)
        input.setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible)
        codec = MediaCodec.createDecoderByType(input.getString(MediaFormat.KEY_MIME)!!)
        codec.configure(input, null, null, 0)
        codec.start()
    }

    /** أول إطار وقته عند us أو بعده */
    fun frame(us: Long, maxSide: Int): Bitmap? {
        val cached = last
        val back = us < asked
        asked = us
        if (cached != null && !back && maxSide == lastSide && us <= position && position - us < 60_000) return cached
        // نقفز فقط عند الرجوع للخلف أو القفز البعيد
        if (us < position || us - position > 2_000_000) {
            extractor.seekTo(us, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            if (position >= 0 || us > 0) codec.flush()
            inputDone = false
            ended = false
        }
        var idle = 0
        while (!ended && idle < 200) {
            if (!inputDone) {
                val i = codec.dequeueInputBuffer(0)
                if (i >= 0) {
                    val n = extractor.readSampleData(codec.getInputBuffer(i)!!, 0)
                    if (n < 0) {
                        codec.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        inputDone = true
                    } else {
                        codec.queueInputBuffer(i, 0, n, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                }
            }
            val o = codec.dequeueOutputBuffer(info, 10_000)
            if (o < 0) { idle++; continue }
            idle = 0
            ended = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
            val wanted = info.size > 0 && info.presentationTimeUs >= us
            if (wanted) {
                val image = codec.getOutputImage(o)!!
                last = try { toBitmap(image, maxSide) } finally { image.close() }
                lastSide = maxSide
                position = info.presentationTimeUs
            }
            codec.releaseOutputBuffer(o, false)
            if (wanted) break
        }
        return last
    }

    private fun toBitmap(img: Image, maxSide: Int): Bitmap {
        check(img.format == ImageFormat.YUV_420_888)
        val crop = img.cropRect
        val scale = minOf(1f, maxSide.toFloat() / maxOf(crop.width(), crop.height()))
        val w = maxOf(2, (crop.width() * scale).toInt())
        val h = maxOf(2, (crop.height() * scale).toInt())
        val turned = rotation == 90 || rotation == 270
        val ow = if (turned) h else w
        val oh = if (turned) w else h
        val (yp, up, vp) = img.planes
        fun bytes(p: Image.Plane) = ByteArray(p.buffer.remaining()).also { p.buffer.get(it) }
        val ys = bytes(yp); val us = bytes(up); val vs = bytes(vp)
        val pixels = IntArray(ow * oh)
        for (y in 0 until h) {
            val sy = crop.top + y * crop.height() / h
            for (x in 0 until w) {
                val sx = crop.left + x * crop.width() / w
                val c = 298 * ((ys[sy * yp.rowStride + sx * yp.pixelStride].toInt() and 255) - 16)
                val uvi = (sy / 2) * up.rowStride + (sx / 2) * up.pixelStride
                val vvi = (sy / 2) * vp.rowStride + (sx / 2) * vp.pixelStride
                val d = (us[uvi].toInt() and 255) - 128
                val e = (vs[vvi].toInt() and 255) - 128
                val r = ((c + 409 * e + 128) shr 8).coerceIn(0, 255)
                val g = ((c - 100 * d - 208 * e + 128) shr 8).coerceIn(0, 255)
                val b = ((c + 516 * d + 128) shr 8).coerceIn(0, 255)
                val at = when (rotation) {
                    90 -> x * ow + (ow - 1 - y)
                    180 -> (oh - 1 - y) * ow + (ow - 1 - x)
                    270 -> (oh - 1 - x) * ow + y
                    else -> y * ow + x
                }
                pixels[at] = (255 shl 24) or (r shl 16) or (g shl 8) or b
            }
        }
        return Bitmap.createBitmap(pixels, ow, oh, Bitmap.Config.ARGB_8888)
    }

    fun close() {
        try { codec.release() } catch (_: Exception) {}
        extractor.release()
    }
}
