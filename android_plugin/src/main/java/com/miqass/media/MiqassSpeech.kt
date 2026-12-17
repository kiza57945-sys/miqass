package com.miqass.media

import android.content.Context
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.net.Uri
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.common.model.RemoteModelManager
import com.google.mlkit.nl.translate.TranslateLanguage
import com.google.mlkit.nl.translate.TranslateRemoteModel
import com.google.mlkit.nl.translate.Translation
import com.google.mlkit.nl.translate.TranslatorOptions
import org.json.JSONArray
import org.json.JSONObject
import org.vosk.Model
import org.vosk.Recognizer
import java.io.File
import java.nio.ByteOrder
import java.util.zip.ZipInputStream
import kotlin.concurrent.thread

/** تفريغ الكلام (Vosk) والترجمة (ML Kit)، كلاهما على الجهاز. Godot يسأل عن الحالة دورياً */
object MiqassSpeech {
    @Volatile private var state = "idle" // idle, run, done, error
    @Volatile private var progress = 0f
    @Volatile private var result = ""

    fun status(): String = JSONObject().put("state", state).put("progress", progress.toDouble()).put("result", result).toString()

    private fun job(work: () -> String): Boolean {
        if (state == "run") return false
        state = "run"; progress = 0f; result = ""
        thread {
            try {
                result = work()
                state = "done"
            } catch (e: Throwable) {
                result = e.message ?: e.javaClass.simpleName
                state = "error"
            }
        }
        return true
    }

    /** يفك ضغط النموذج إلى مجلد مؤقت ثم يعيد تسميته، حتى لا يبقى نموذج ناقص */
    fun unzip(zip: String, dir: String) = job {
        val tmp = File("$dir.tmp")
        tmp.deleteRecursively()
        val total = File(zip).length().coerceAtLeast(1)
        val input = File(zip).inputStream()
        ZipInputStream(input.buffered()).use { z ->
            while (true) {
                val entry = z.nextEntry ?: break
                // المجلد الأول داخل الملف هو اسم النموذج، نتجاوزه
                val name = entry.name.substringAfter('/')
                if (name.isEmpty() || entry.isDirectory) continue
                val out = File(tmp, name)
                require(out.canonicalPath.startsWith(tmp.canonicalPath)) { "bad zip" }
                out.parentFile!!.mkdirs()
                out.outputStream().use { z.copyTo(it) }
                progress = (input.channel.position().toFloat() / total).coerceAtMost(1f)
            }
        }
        File(dir).deleteRecursively()
        check(tmp.renameTo(File(dir))) { "rename failed" }
        File(zip).delete()
        "ok"
    }

    /** يحوّل أي ملف صوتي (MP3 وغيره) إلى AAC داخل M4A */
    fun toAac(input: String, out: String) = job {
        val e = MediaExtractor()
        e.setDataSource(input)
        var source: MediaFormat? = null
        for (i in 0 until e.trackCount) {
            val f = e.getTrackFormat(i)
            if (f.getString(MediaFormat.KEY_MIME)!!.startsWith("audio/")) { e.selectTrack(i); source = f; break }
        }
        val format = checkNotNull(source) { "no audio" }
        val duration = if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION).coerceAtLeast(1) else 1L
        val decoder = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        decoder.configure(format, null, null, 0)
        decoder.start()
        var encoder: MediaCodec? = null
        val muxer = MediaMuxer(out, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        var track = -1
        var rate = 0
        var channels = 0
        var written = 0L // عدد الإطارات المرسلة للمشفّر
        val info = MediaCodec.BufferInfo()

        fun drain(end: Boolean) {
            val c = encoder ?: return
            var idle = 0
            while (true) {
                val o = c.dequeueOutputBuffer(info, if (end) 10_000 else 0)
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) { track = muxer.addTrack(c.outputFormat); muxer.start() }
                else if (o >= 0) {
                    if (info.size > 0 && info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0)
                        muxer.writeSampleData(track, c.getOutputBuffer(o)!!, info)
                    c.releaseOutputBuffer(o, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
                } else if (!end || ++idle > 500) return
            }
        }

        fun send(data: java.nio.ByteBuffer?, flags: Int) {
            val c = encoder!!
            var tries = 0
            do {
                val i = c.dequeueInputBuffer(10_000)
                if (i < 0) { drain(false); check(++tries < 500) { "encoder stuck" }; continue }
                val buf = c.getInputBuffer(i)!!
                buf.clear()
                var n = 0
                if (data != null) {
                    n = minOf(buf.remaining(), data.remaining())
                    val limit = data.limit()
                    data.limit(data.position() + n)
                    buf.put(data)
                    data.limit(limit)
                }
                c.queueInputBuffer(i, 0, n, written * 1_000_000L / rate, flags)
                written += n / (2 * channels)
                drain(false)
                if (data == null || !data.hasRemaining()) return
            } while (true)
        }

        var inputDone = false
        var idle = 0
        try {
            while (true) {
                if (!inputDone) {
                    val i = decoder.dequeueInputBuffer(10_000)
                    if (i >= 0) {
                        val n = e.readSampleData(decoder.getInputBuffer(i)!!, 0)
                        if (n < 0) { decoder.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM); inputDone = true }
                        else { decoder.queueInputBuffer(i, 0, n, e.sampleTime, 0); e.advance() }
                    }
                }
                val o = decoder.dequeueOutputBuffer(info, 10_000)
                if (o >= 0) {
                    idle = 0
                    val end = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
                    if (info.size > 0) {
                        if (encoder == null) {
                            val pcm = decoder.outputFormat
                            rate = pcm.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                            channels = pcm.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                            val aac = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, rate, channels)
                            aac.setInteger(MediaFormat.KEY_AAC_PROFILE, 2)
                            aac.setInteger(MediaFormat.KEY_BIT_RATE, 128_000)
                            encoder = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC).apply {
                                configure(aac, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
                                start()
                            }
                        }
                        val data = decoder.getOutputBuffer(o)!!
                        data.position(info.offset); data.limit(info.offset + info.size)
                        progress = (info.presentationTimeUs.toFloat() / duration).coerceIn(0f, 1f)
                        send(data, 0)
                    }
                    decoder.releaseOutputBuffer(o, false)
                    if (end) break
                } else if (inputDone && ++idle > 300) break
            }
            checkNotNull(encoder) { "empty audio" }
            send(null, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
            drain(true)
            muxer.stop()
        } finally {
            decoder.release(); e.release()
            encoder?.release()
            muxer.release()
        }
        "ok"
    }

    fun transcribe(ctx: Context, modelDir: String, path: String) = job {
        val words = JSONArray()
        val e = MediaExtractor()
        if (path.startsWith("content://")) e.setDataSource(ctx, Uri.parse(path), null) else e.setDataSource(path)
        var format: MediaFormat? = null
        for (i in 0 until e.trackCount) {
            val f = e.getTrackFormat(i)
            if (f.getString(MediaFormat.KEY_MIME)!!.startsWith("audio/")) { e.selectTrack(i); format = f; break }
        }
        val input = checkNotNull(format) { "الفيديو بلا صوت" }
        val duration = input.getLong(MediaFormat.KEY_DURATION).coerceAtLeast(1)
        var rate = input.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var channels = input.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        val model = Model(modelDir)
        val rec = Recognizer(model, 16000f)
        rec.setWords(true)
        fun collect(json: String) {
            val list = JSONObject(json).optJSONArray("result") ?: return
            for (i in 0 until list.length()) words.put(list.getJSONObject(i))
        }
        val codec = MediaCodec.createDecoderByType(input.getString(MediaFormat.KEY_MIME)!!)
        codec.configure(input, null, null, 0)
        codec.start()
        val info = MediaCodec.BufferInfo()
        var inputDone = false
        var next = 0.0 // موضع العينة التالية عند التحويل إلى 16 كيلوهرتز
        var idle = 0
        try {
            while (true) {
                if (!inputDone) {
                    val i = codec.dequeueInputBuffer(10_000)
                    if (i >= 0) {
                        val n = e.readSampleData(codec.getInputBuffer(i)!!, 0)
                        if (n < 0) {
                            codec.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            codec.queueInputBuffer(i, 0, n, e.sampleTime, 0)
                            e.advance()
                        }
                    }
                }
                val o = codec.dequeueOutputBuffer(info, 10_000)
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    rate = codec.outputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    channels = codec.outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                } else if (o >= 0) {
                    idle = 0
                    val buf = codec.getOutputBuffer(o)!!
                    buf.position(info.offset); buf.limit(info.offset + info.size)
                    val pcm = buf.order(ByteOrder.nativeOrder()).asShortBuffer()
                    val frames = pcm.remaining() / channels
                    val out = ShortArray((frames * 16000L / rate).toInt() + 2)
                    var n = 0
                    val step = rate / 16000.0
                    while (next < frames && n < out.size) {
                        val first = next.toInt()
                        val last = (next + step).toInt().coerceIn(first + 1, frames)
                        var sum = 0
                        for (at in first * channels until last * channels) sum += pcm.get(at)
                        out[n++] = (sum / ((last - first) * channels)).toShort()
                        next += step
                    }
                    next -= frames
                    codec.releaseOutputBuffer(o, false)
                    if (n > 0 && rec.acceptWaveForm(out, n)) collect(rec.result)
                    progress = (info.presentationTimeUs.toFloat() / duration).coerceIn(0f, 1f)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                } else if (inputDone && ++idle > 300) break
            }
            collect(rec.finalResult)
        } finally {
            codec.release(); e.release(); rec.close(); model.close()
        }
        words.toString()
    }

    fun hasTranslation(lang: String): Boolean = try {
        val code = TranslateLanguage.fromLanguageTag(lang)!!
        Tasks.await(RemoteModelManager.getInstance().isModelDownloaded(TranslateRemoteModel.Builder(code).build()))
    } catch (e: Throwable) { false }

    private fun client(from: String, to: String) = Translation.getClient(
        TranslatorOptions.Builder()
            .setSourceLanguage(TranslateLanguage.fromLanguageTag(from)!!)
            .setTargetLanguage(TranslateLanguage.fromLanguageTag(to)!!)
            .build())

    /** linesJson: مصفوفة جمل. النتيجة مصفوفة بنفس الترتيب. قائمة فارغة = تحميل النموذج فقط */
    fun translate(from: String, to: String, linesJson: String) = job {
        val lines = JSONArray(linesJson)
        val out = JSONArray()
        client(from, to).use { t ->
            Tasks.await(t.downloadModelIfNeeded())
            for (i in 0 until lines.length()) {
                out.put(Tasks.await(t.translate(lines.getString(i))))
                progress = (i + 1f) / lines.length()
            }
        }
        out.toString()
    }
}

/** مازج صوت: يفك الأجزاء إلى PCM ستريو 44.1 ثم يجمعها بمستويات صوت ويضغطها AAC */
class MixTrack(val path: String, val from: Long, val to: Long, val at: Long, val gain: Float, val loop: Boolean)

object MiqassMixer {
    private const val R = 44100

    private fun decode(ctx: Context, path: String, fromUs: Long, toUs: Long): ShortArray {
        val e = MediaExtractor()
        if (path.startsWith("content://")) e.setDataSource(ctx, Uri.parse(path), null) else e.setDataSource(path)
        var format: MediaFormat? = null
        for (i in 0 until e.trackCount) {
            val f = e.getTrackFormat(i)
            if (f.getString(MediaFormat.KEY_MIME)!!.startsWith("audio/")) { e.selectTrack(i); format = f; break }
        }
        if (format == null) { e.release(); return ShortArray(0) }
        e.seekTo(fromUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
        val t0 = maxOf(e.sampleTime, 0L)
        val codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        codec.configure(format, null, null, 0)
        codec.start()
        var rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var ch = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        var raw = ShortArray(1 shl 16)
        var n = 0 // عدد العينات (كل القنوات)
        val info = MediaCodec.BufferInfo()
        var inputDone = false
        var idle = 0
        try {
            while (true) {
                if (!inputDone) {
                    val i = codec.dequeueInputBuffer(10_000)
                    if (i >= 0) {
                        val s = e.readSampleData(codec.getInputBuffer(i)!!, 0)
                        if (s < 0 || e.sampleTime > toUs + 500_000) {
                            codec.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM); inputDone = true
                        } else { codec.queueInputBuffer(i, 0, s, e.sampleTime, 0); e.advance() }
                    }
                }
                val o = codec.dequeueOutputBuffer(info, 10_000)
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    rate = codec.outputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    ch = codec.outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                } else if (o >= 0) {
                    idle = 0
                    val buf = codec.getOutputBuffer(o)!!
                    buf.position(info.offset); buf.limit(info.offset + info.size)
                    val pcm = buf.order(ByteOrder.nativeOrder()).asShortBuffer()
                    val c = pcm.remaining()
                    if (n + c > raw.size) raw = raw.copyOf(maxOf(raw.size * 2, n + c))
                    pcm.get(raw, n, c)
                    n += c
                    codec.releaseOutputBuffer(o, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                } else if (inputDone && ++idle > 300) break
            }
        } finally { codec.release(); e.release() }
        val skip = (maxOf(0L, fromUs - t0) * rate / 1_000_000L).toInt()
        val wanted = if (toUs >= Long.MAX_VALUE / 4) Int.MAX_VALUE else ((toUs - fromUs) * rate / 1_000_000L).toInt()
        val frames = minOf(maxOf(0, n / ch - skip), wanted)
        val outN = (frames.toLong() * R / rate).toInt()
        val out = ShortArray(outN * 2)
        for (k in 0 until outN) {
            val src = skip + (k.toLong() * rate / R).toInt()
            val base = src * ch
            if (base + ch > n) break
            out[k * 2] = raw[base]
            out[k * 2 + 1] = raw[base + if (ch > 1) 1 else 0]
        }
        return out
    }

    fun mix(ctx: Context, tracks: List<MixTrack>, totalUs: Long, out: String) {
        val total = (totalUs * R / 1_000_000L).toInt()
        val acc = FloatArray(total * 2)
        for (t in tracks) {
            val pcm = decode(ctx, t.path, t.from, t.to)
            if (pcm.isEmpty()) continue
            var at = (t.at * R / 1_000_000L).toInt()
            do {
                var k = 0
                while (k < pcm.size && (at * 2 + k) < acc.size) { acc[at * 2 + k] += pcm[k] * t.gain; k++ }
                at += pcm.size / 2
            } while (t.loop && at < total)
        }
        val pcm = ShortArray(acc.size) { acc[it].coerceIn(-32768f, 32767f).toInt().toShort() }
        encode(pcm, out)
    }

    private fun encode(pcm: ShortArray, out: String) {
        val fmt = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, R, 2)
        fmt.setInteger(MediaFormat.KEY_AAC_PROFILE, 2)
        fmt.setInteger(MediaFormat.KEY_BIT_RATE, 128_000)
        val c = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        c.configure(fmt, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        c.start()
        val m = MediaMuxer(out, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        var track = -1
        val info = MediaCodec.BufferInfo()
        fun drain(end: Boolean): Boolean {
            var idle = 0
            while (true) {
                val o = c.dequeueOutputBuffer(info, if (end) 10_000 else 0)
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) { track = m.addTrack(c.outputFormat); m.start() }
                else if (o >= 0) {
                    if (info.size > 0 && info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0)
                        m.writeSampleData(track, c.getOutputBuffer(o)!!, info)
                    c.releaseOutputBuffer(o, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return true
                } else if (!end || ++idle > 500) return false
            }
        }
        try {
            var pos = 0
            while (pos < pcm.size) {
                val i = c.dequeueInputBuffer(10_000)
                if (i < 0) { drain(false); continue }
                val buf = c.getInputBuffer(i)!!
                buf.clear()
                val take = minOf(buf.capacity() / 2, pcm.size - pos) and 1.inv()
                buf.order(ByteOrder.nativeOrder()).asShortBuffer().put(pcm, pos, take)
                c.queueInputBuffer(i, 0, take * 2, (pos / 2) * 1_000_000L / R, 0)
                pos += take
                drain(false)
            }
            var sent = false
            while (!sent) {
                val i = c.dequeueInputBuffer(10_000)
                if (i >= 0) { c.queueInputBuffer(i, 0, 0, (pos / 2) * 1_000_000L / R, MediaCodec.BUFFER_FLAG_END_OF_STREAM); sent = true }
                else drain(false)
            }
            drain(true)
            m.stop()
        } finally { c.release(); m.release() }
    }
}
