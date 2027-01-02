package com.miqass.media

import android.content.Context
import android.media.*
import android.net.Uri
import org.json.JSONArray
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** فك الصوت، وكتابة المزيج ملف WAV للمعاينة، وترميزه AAC للتصدير */
object AudioIO {
    private const val MAX_SECONDS = 600.0

    private fun open(ctx: Context, path: String): Pair<MediaExtractor, MediaFormat>? {
        val e = MediaExtractor()
        try {
            if (path.startsWith("content://")) e.setDataSource(ctx, Uri.parse(path), null) else e.setDataSource(path)
            for (i in 0 until e.trackCount) {
                val f = e.getTrackFormat(i)
                if (f.getString(MediaFormat.KEY_MIME)!!.startsWith("audio/")) {
                    e.selectTrack(i)
                    return e to f
                }
            }
        } catch (_: Exception) {}
        e.release()
        return null
    }

    /** صوت الملف بين from و to (ثوانٍ)، أو null إن كان بلا صوت */
    private fun decode(ctx: Context, path: String, from: Double, to: Double): ShortArray? {
        val (e, format) = open(ctx, path) ?: return null
        var codec: MediaCodec? = null
        try {
            val c = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            codec = c
            c.configure(format, null, null, 0)
            c.start()
            var rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            var float = false
            var data = ShortArray(1 shl 18)
            var size = 0
            var inputDone = false
            var idle = 0
            val info = MediaCodec.BufferInfo()
            val startUs = (from * 1e6).toLong()
            val endUs = (to * 1e6).toLong()
            e.seekTo(startUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            while (idle < 200) {
                if (!inputDone) {
                    val i = c.dequeueInputBuffer(0)
                    if (i >= 0) {
                        val n = e.readSampleData(c.getInputBuffer(i)!!, 0)
                        if (n < 0 || e.sampleTime > endUs) {
                            c.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            c.queueInputBuffer(i, 0, n, e.sampleTime, 0)
                            e.advance()
                        }
                    }
                }
                val o = c.dequeueOutputBuffer(info, 10_000)
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val f = c.outputFormat
                    rate = f.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    channels = f.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    float = f.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                        f.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_FLOAT
                    continue
                }
                if (o < 0) { idle++; continue }
                idle = 0
                val buffer = c.getOutputBuffer(o)!!.order(ByteOrder.nativeOrder())
                buffer.position(info.offset)
                buffer.limit(info.offset + info.size)
                val samples = info.size / (if (float) 4 else 2)
                val frames = samples / channels
                // نتجاهل ما قبل البداية المطلوبة
                val skip = (((startUs - info.presentationTimeUs) * rate) / 1_000_000L).coerceIn(0L, frames.toLong()).toInt()
                val keep = (frames - skip) * channels
                if (size + keep > data.size) data = data.copyOf(maxOf(data.size * 2, size + keep))
                if (float) {
                    val f = buffer.asFloatBuffer()
                    f.position(skip * channels)
                    for (k in 0 until keep) data[size + k] = (f.get() * 32767f).toInt().coerceIn(-32768, 32767).toShort()
                } else {
                    val s = buffer.asShortBuffer()
                    s.position(skip * channels)
                    s.get(data, size, keep)
                }
                size += keep
                c.releaseOutputBuffer(o, false)
                if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
            }
            return MixCore.toStereo(data, size, rate, channels)
        } catch (_: Exception) {
            return null
        } finally {
            try { codec?.release() } catch (_: Exception) {}
            e.release()
        }
    }

    /**
     * pieces: [{path, at, dur, vol, map?}] ثم يكتب المزيج في out.
     * يعيد false إذا لم يوجد أي صوت.
     */
    fun mix(ctx: Context, json: String, total: Double, out: String): Boolean {
        val list = JSONArray(json)
        val wanted = (0 until list.length()).map { list.getJSONObject(it) }
        val maps = wanted.map { s ->
            val m = s.optJSONArray("map")
            DoubleArray(m?.length() ?: 0) { m!!.getDouble(it) }
        }
        // نفك كل ملف مرة واحدة على المدى الذي تحتاجه قطعه
        val ranges = HashMap<String, Pair<Double, Double>>()
        wanted.forEachIndexed { i, s ->
            val path = s.getString("path")
            val lo = if (maps[i].isEmpty()) 0.0 else maxOf(0.0, maps[i].min() - 0.1)
            val hi = if (maps[i].isEmpty()) minOf(MAX_SECONDS, s.getDouble("dur")) else maps[i].max() + 0.2
            val old = ranges[path]
            ranges[path] = if (old == null) lo to hi else minOf(old.first, lo) to maxOf(old.second, hi)
        }
        val pcm = ranges.mapValues { (path, r) -> decode(ctx, path, r.first, r.second) }
        val pieces = wanted.mapIndexedNotNull { i, s ->
            val path = s.getString("path")
            val data = pcm[path] ?: return@mapIndexedNotNull null
            MixCore.Piece(data, ranges[path]!!.first, s.getDouble("at"), s.getDouble("dur"),
                s.optDouble("vol", 1.0).toFloat(), maps[i], s.optDouble("fi", 0.0), s.optDouble("fo", 0.0))
        }
        if (pieces.isEmpty()) return false
        RandomAccessFile(out, "rw").use { file ->
            file.setLength(0)
            file.write(ByteArray(44))
            var bytes = 0
            MixCore.render(total, pieces) { samples, frames ->
                val b = ByteBuffer.allocate(frames * 4).order(ByteOrder.LITTLE_ENDIAN)
                b.asShortBuffer().put(samples, 0, frames * 2)
                file.write(b.array())
                bytes += frames * 4
            }
            file.seek(0)
            file.write(header(bytes))
        }
        return true
    }

    private fun header(bytes: Int): ByteArray {
        val b = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
        b.put("RIFF".toByteArray()).putInt(36 + bytes).put("WAVEfmt ".toByteArray())
        b.putInt(16).putShort(1).putShort(2).putInt(MixCore.RATE).putInt(MixCore.RATE * 4)
        b.putShort(4).putShort(16).put("data".toByteArray()).putInt(bytes)
        return b.array()
    }

    /** يرمّز ملف WAV الذي كتبناه إلى AAC داخل m4a */
    fun encodeAac(wav: String, out: String) {
        val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, MixCore.RATE, 2)
        format.setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
        format.setInteger(MediaFormat.KEY_BIT_RATE, 192_000)
        format.setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 16384)
        val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        val muxer = MediaMuxer(out, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        try {
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()
            File(wav).inputStream().use { input ->
                check(input.skip(44) == 44L)
                val chunk = ByteArray(8192)
                val info = MediaCodec.BufferInfo()
                var fed = 0L
                var inputDone = false
                var track = -1
                var idle = 0
                while (true) {
                    if (!inputDone) {
                        val i = codec.dequeueInputBuffer(10_000)
                        if (i >= 0) {
                            val buffer = codec.getInputBuffer(i)!!
                            val n = input.read(chunk, 0, minOf(chunk.size, buffer.capacity() / 4 * 4))
                            val time = fed / 4 * 1_000_000L / MixCore.RATE
                            if (n <= 0) {
                                codec.queueInputBuffer(i, 0, 0, time, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                                inputDone = true
                            } else {
                                buffer.put(chunk, 0, n)
                                codec.queueInputBuffer(i, 0, n, time, 0)
                                fed += n
                            }
                        }
                    }
                    val o = codec.dequeueOutputBuffer(info, 10_000)
                    if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        track = muxer.addTrack(codec.outputFormat)
                        muxer.start()
                    } else if (o >= 0) {
                        idle = 0
                        if (info.size > 0 && info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0)
                            muxer.writeSampleData(track, codec.getOutputBuffer(o)!!, info)
                        codec.releaseOutputBuffer(o, false)
                        if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                    } else if (inputDone) {
                        check(++idle < 500)
                    }
                }
                muxer.stop()
            }
        } finally {
            codec.release()
            muxer.release()
        }
    }
}
