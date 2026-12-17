package com.miqass.media

import android.content.ContentValues
import android.graphics.Bitmap
import android.media.*
import android.net.Uri
import android.provider.MediaStore
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.UsedByGodot
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.nio.ByteBuffer

class MiqassMedia(godot: Godot) : GodotPlugin(godot) {
    override fun getPluginName() = "MiqassMedia"

    private val ctx get() = activity!!.applicationContext
    private var retriever: MediaMetadataRetriever? = null
    private var retrieverPath = ""

    private var codec: MediaCodec? = null
    private var videoFile = ""
    private var outFile = ""
    private var muxer: MediaMuxer? = null
    private var track = -1
    private var width = 0
    private var height = 0
    private var fps = 30
    private var frameIndex = 0
    private val threads = Runtime.getRuntime().availableProcessors().coerceIn(1, 6)
    private val pool = java.util.concurrent.Executors.newFixedThreadPool(threads)
    private var written = 0

    private fun open(path: String): MediaMetadataRetriever {
        if (path != retrieverPath) {
            retriever?.release()
            retrieverPath = ""
            val r = MediaMetadataRetriever()
            if (path.startsWith("content://")) r.setDataSource(ctx, Uri.parse(path)) else r.setDataSource(path)
            retriever = r
            retrieverPath = path
        }
        return retriever!!
    }

    @UsedByGodot
    fun probe(path: String): String = try {
        val d = open(path).extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
        JSONObject().put("duration", d?.toLong() ?: 0L).toString()
    } catch (e: Exception) { "{}" }

    private var reader: FrameReader? = null
    private var readerBroken = ""

    private fun read(path: String, ms: Int, maxSide: Int): Pair<Bitmap, Boolean>? {
        if (path != readerBroken) try {
            if (reader?.path != path) {
                reader?.close(); reader = null
                reader = FrameReader(ctx, path)
            }
            reader!!.frame(ms * 1000L, maxSide)?.let { return it to false }
        } catch (e: Exception) {
            reader?.close(); reader = null
            readerBroken = path
        }
        // بديل أبطأ للصيغ التي لا تُقرأ بالتتابع
        val bmp = open(path).getScaledFrameAtTime(ms * 1000L, MediaMetadataRetriever.OPTION_CLOSEST, maxSide, maxSide)
        return if (bmp == null) null else bmp to true
    }

    @UsedByGodot
    fun frame(path: String, ms: Int, maxSide: Int, out: String): Boolean = try {
        val result = read(path, ms, maxSide)
        if (result == null) false else {
            File(out).outputStream().use { result.first.compress(Bitmap.CompressFormat.JPEG, 90, it) }
            if (result.second) result.first.recycle()
            true
        }
    } catch (e: Exception) { false }

    @UsedByGodot
    fun encodeBegin(out: String, w: Int, h: Int, rate: Int): Boolean = try {
        width = w; height = h; fps = rate; frameIndex = 0; written = 0; track = -1
        outFile = out
        videoFile = "$out.video.mp4"
        val f = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, w, h)
        f.setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible)
        f.setInteger(MediaFormat.KEY_BIT_RATE, 8_000_000)
        f.setInteger(MediaFormat.KEY_FRAME_RATE, rate)
        f.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        val c = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        c.configure(f, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        c.start()
        codec = c
        muxer = MediaMuxer(videoFile, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        true
    } catch (e: Exception) { release(); false }

    @UsedByGodot
    fun encodeFrame(rgba: ByteArray): Boolean = try {
        val c = codec!!
        var index = -1
        var tries = 0
        while (index < 0) {
            index = c.dequeueInputBuffer(10_000)
            if (index < 0) { drain(false); check(++tries < 500) }
        }
        val capacity = c.getInputBuffer(index)!!.capacity()
        fill(c.getInputImage(index)!!, rgba)
        c.queueInputBuffer(index, 0, minOf(capacity, width * height * 3 / 2), frameIndex * 1_000_000L / fps, 0)
        frameIndex++
        drain(false)
        true
    } catch (e: Exception) { false }

    /** RGBA -> YUV420 (BT.601) موزعاً على أنوية المعالج */
    private fun fill(img: Image, rgba: ByteArray) {
        val (yp, up, vp) = img.planes
        val jobs = (0 until threads).map { part ->
            pool.submit {
                val yb = yp.buffer.duplicate()
                val ub = up.buffer.duplicate()
                val vb = vp.buffer.duplicate()
                val row = ByteArray(width)
                // نقسم على أزواج صفوف حتى لا يتشارك خيطان صف اللون
                val from = height / 2 * part / threads * 2
                val to = if (part == threads - 1) height else height / 2 * (part + 1) / threads * 2
                for (y in from until to) {
                    var i = y * width * 4
                    for (x in 0 until width) {
                        val r = rgba[i].toInt() and 255
                        val g = rgba[i + 1].toInt() and 255
                        val b = rgba[i + 2].toInt() and 255
                        row[x] = (((66 * r + 129 * g + 25 * b + 128) shr 8) + 16).toByte()
                        if (x % 2 == 0 && y % 2 == 0) {
                            ub.put(y / 2 * up.rowStride + x / 2 * up.pixelStride, (((-38 * r - 74 * g + 112 * b + 128) shr 8) + 128).toByte())
                            vb.put(y / 2 * vp.rowStride + x / 2 * vp.pixelStride, (((112 * r - 94 * g - 18 * b + 128) shr 8) + 128).toByte())
                        }
                        i += 4
                    }
                    if (yp.pixelStride == 1) { yb.position(y * yp.rowStride); yb.put(row) }
                    else for (x in 0 until width) yb.put(y * yp.rowStride + x * yp.pixelStride, row[x])
                }
            }
        }
        jobs.forEach { it.get() }
    }

    private fun drain(end: Boolean) {
        val c = codec!!
        val m = muxer!!
        val info = MediaCodec.BufferInfo()
        var idle = 0
        while (true) {
            val i = c.dequeueOutputBuffer(info, if (end) 10_000 else 0)
            if (i == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                track = m.addTrack(c.outputFormat)
                m.start()
            } else if (i >= 0) {
                if (info.size > 0 && info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0) {
                    m.writeSampleData(track, c.getOutputBuffer(i)!!, info)
                    written++
                }
                c.releaseOutputBuffer(i, false)
                if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
            } else if (!end || ++idle > 500) return
        }
    }

    private fun release() {
        try { codec?.release() } catch (_: Exception) {}
        try { muxer?.release() } catch (_: Exception) {}
        codec = null; muxer = null
    }

    @UsedByGodot
    fun encodeEnd(segmentsJson: String, music: String, musicVol: Double, origVol: Double): Boolean {
        try {
            val c = codec ?: return false
            val i = c.dequeueInputBuffer(1_000_000)
            if (i >= 0) c.queueInputBuffer(i, 0, 0, frameIndex * 1_000_000L / fps, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
            drain(true)
            if (written == 0) return false
            muxer!!.stop()
            release()
            try {
                mux(JSONArray(segmentsJson), music, musicVol.toFloat(), origVol.toFloat())
            } catch (e: Exception) {
                // صوت غير متوافق: نحتفظ بالفيديو صامتاً
                File(videoFile).copyTo(File(outFile), overwrite = true)
            }
            return true
        } catch (e: Exception) {
            return false
        } finally {
            release()
            File(videoFile).delete()
        }
    }

    private class Part(val path: String, val from: Long, val to: Long, val at: Long)

    private fun extractor(path: String, prefix: String): Pair<MediaExtractor, MediaFormat>? {
        val e = MediaExtractor()
        if (path.startsWith("content://")) e.setDataSource(ctx, Uri.parse(path), null) else e.setDataSource(path)
        for (i in 0 until e.trackCount) {
            val f = e.getTrackFormat(i)
            if (f.getString(MediaFormat.KEY_MIME)!!.startsWith(prefix)) {
                e.selectTrack(i)
                return e to f
            }
        }
        e.release()
        return null
    }

    /** يدمج الفيديو مع صوت AAC (الموسيقى إن وجدت، وإلا صوت المقاطع) دون إعادة ترميز */
    private fun mux(segments: JSONArray, music: String, musicVol: Float, origVol: Float) {
        val total = frameIndex * 1_000_000L / fps
        val mixFile = "$outFile.mix.m4a"
        var custom = false
        for (i in 0 until segments.length()) if (segments.getJSONObject(i).optDouble("vol", 1.0) != 1.0) custom = true
        val needMix = (music.isNotEmpty() && (origVol > 0.01f || musicVol != 1f)) || (music.isEmpty() && (origVol != 1f || custom))
        var music = music
        var mixed = false
        if (needMix) try {
            val tracks = mutableListOf<MixTrack>()
            if (music.isNotEmpty()) tracks.add(MixTrack(music, 0, Long.MAX_VALUE, 0, musicVol, true))
            if (origVol > 0.01f || music.isEmpty()) {
                var at = 0L
                for (i in 0 until segments.length()) {
                    val s = segments.getJSONObject(i)
                    val from = (s.getDouble("in") * 1e6).toLong()
                    val to = (s.getDouble("out") * 1e6).toLong()
                    if (s.getDouble("speed") == 1.0 && !s.optBoolean("mute")) tracks.add(MixTrack(s.getString("path"), from, to, at, origVol * s.optDouble("vol", 1.0).toFloat(), false))
                    at += ((to - from) / s.getDouble("speed")).toLong()
                }
            }
            MiqassMixer.mix(ctx, tracks, total, mixFile)
            music = mixFile
            mixed = true
        } catch (e: Throwable) { File(mixFile).delete() }
        val parts = mutableListOf<Part>()
        if (music.isNotEmpty()) {
            // نكرر الموسيقى القصيرة حتى نهاية الفيديو
            val found = extractor(music, "audio/")
            val length = found?.second?.let { if (it.containsKey(MediaFormat.KEY_DURATION)) it.getLong(MediaFormat.KEY_DURATION) else 0L } ?: 0L
            found?.first?.release()
            if (length < 1_000_000L) parts.add(Part(music, 0, total, 0))
            else for (at in 0 until total step length) parts.add(Part(music, 0, minOf(length, total - at), at))
        }
        else {
            var at = 0L
            for (i in 0 until segments.length()) {
                val s = segments.getJSONObject(i)
                val from = (s.getDouble("in") * 1e6).toLong()
                val to = (s.getDouble("out") * 1e6).toLong()
                if (s.getDouble("speed") == 1.0 && !s.optBoolean("mute")) parts.add(Part(s.getString("path"), from, to, at))
                at += ((to - from) / s.getDouble("speed")).toLong()
            }
        }
        if (mixed) { parts.clear(); parts.add(Part(mixFile, 0, total, 0)) }
        var audio: MediaFormat? = null
        for (p in parts) {
            val found = extractor(p.path, "audio/mp4a") ?: continue
            audio = found.second
            found.first.release()
            break
        }
        val video = extractor(videoFile, "video/")!!
        val m = MediaMuxer(outFile, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        try {
            val vt = m.addTrack(video.second)
            val at = audio?.let { m.addTrack(it) } ?: -1
            m.start()
            val buf = ByteBuffer.allocate(4 * 1024 * 1024)
            copy(video.first, m, vt, buf, 0, Long.MAX_VALUE, 0)
            if (at >= 0) {
                var last = -1L
                for (p in parts) {
                    val (e, f) = extractor(p.path, "audio/mp4a") ?: continue
                    val same = listOf(MediaFormat.KEY_SAMPLE_RATE, MediaFormat.KEY_CHANNEL_COUNT)
                        .all { f.getInteger(it) == audio!!.getInteger(it) }
                    if (same) last = copy(e, m, at, buf, p.from, p.to, p.at, last)
                    e.release()
                }
            }
            m.stop()
        } finally {
            video.first.release()
            m.release()
            File(mixFile).delete()
        }
    }

    private fun copy(e: MediaExtractor, m: MediaMuxer, track: Int, buf: ByteBuffer,
                     from: Long, to: Long, offset: Long, previous: Long = -1): Long {
        var last = previous
        val info = MediaCodec.BufferInfo()
        e.seekTo(from, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
        while (true) {
            val n = e.readSampleData(buf, 0)
            val time = e.sampleTime
            if (n < 0 || time >= to) break
            val pts = time - from + offset
            if (time >= from && pts > last) {
                val key = e.sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC != 0
                info.set(0, n, pts, if (key) MediaCodec.BUFFER_FLAG_KEY_FRAME else 0)
                m.writeSampleData(track, buf, info)
                last = pts
            }
            e.advance()
        }
        return last
    }

    @UsedByGodot
    fun saveToGallery(path: String, video: Boolean): Boolean = try {
        val file = File(path)
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, file.name)
            put(MediaStore.MediaColumns.MIME_TYPE, if (video) "video/mp4" else "image/png")
            put(MediaStore.MediaColumns.RELATIVE_PATH, if (video) "Movies/Miqass" else "Pictures/Miqass")
        }
        val base = if (video) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val uri = ctx.contentResolver.insert(base, values)!!
        ctx.contentResolver.openOutputStream(uri)!!.use { out -> file.inputStream().use { it.copyTo(out) } }
        true
    } catch (e: Exception) { false }

    private var player: MediaPlayer? = null
    private var playerPath = ""

    /** صوت المعاينة: يبدأ الملف من الموضع المطلوب */
    @UsedByGodot
    @Synchronized
    fun audioPlay(path: String, ms: Int): Boolean = try {
        if (path != playerPath || player == null) {
            player?.release()
            player = null
            playerPath = ""
            val p = MediaPlayer()
            if (path.startsWith("content://")) p.setDataSource(ctx, Uri.parse(path)) else p.setDataSource(path)
            p.prepare()
            player = p
            playerPath = path
        }
        player!!.seekTo(ms.toLong(), MediaPlayer.SEEK_CLOSEST)
        player!!.start()
        true
    } catch (e: Exception) { false }

    @UsedByGodot
    @Synchronized
    fun audioStop() {
        try { if (player?.isPlaying == true) player?.pause() } catch (_: Exception) {}
    }

    override fun onMainPause() = audioStop()

    @UsedByGodot
    fun audioToAac(input: String, out: String): Boolean = MiqassSpeech.toAac(input, out)

    @UsedByGodot
    fun speechStatus(): String = MiqassSpeech.status()

    @UsedByGodot
    fun speechUnzip(zip: String, dir: String): Boolean = MiqassSpeech.unzip(zip, dir)

    @UsedByGodot
    fun speechTranscribe(model: String, path: String): Boolean = MiqassSpeech.transcribe(ctx, model, path)

    @UsedByGodot
    fun speechTranslate(from: String, to: String, lines: String): Boolean = MiqassSpeech.translate(from, to, lines)

    @UsedByGodot
    fun speechHasTranslation(lang: String): Boolean = MiqassSpeech.hasTranslation(lang)

    /** ينسخ الملف المختار إلى مجلد التطبيق حتى يبقى المشروع المحفوظ صالحاً بعد الإغلاق */
    @UsedByGodot
    fun importCopy(path: String, out: String): Boolean = try {
        val input = if (path.startsWith("content://")) ctx.contentResolver.openInputStream(Uri.parse(path))!! else File(path).inputStream()
        input.use { from -> File(out).outputStream().use { from.copyTo(it) } }
        true
    } catch (e: Exception) { File(out).delete(); false }

    @UsedByGodot
    fun aiRemoveBg(model: String, img: String, outMask: String): Boolean = try {
        MiqassAI.removeBg(model, img, outMask)
    } catch (e: Throwable) { false }

    @UsedByGodot
    fun aiInpaint(model: String, img: String, mask: String, out: String): Boolean = try {
        MiqassAI.inpaint(model, img, mask, out)
    } catch (e: Throwable) { false }
}
