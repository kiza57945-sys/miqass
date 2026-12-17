package com.miqass.media

import android.content.Context
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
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
