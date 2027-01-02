package com.miqass.media

/** مازج الصوت: منطق خالص بلا أندرويد. كل الأصوات ستيريو 16 بت بمعدل RATE */
object MixCore {
    const val RATE = 44100
    private const val HOP = 882          // 20 م.ث، وطول الحبيبة ضعفها
    private const val SEEK = 400         // مدى البحث عن أفضل تراكب (WSOLA)
    private const val FADE = 220         // 5 م.ث تمنع الطقطقة عند الأطراف

    /**
     * pcm يبدأ من الزمن pcmStart في المصدر. at و dur بزمن الخط الزمني.
     * map: زمن المصدر عند نقاط متساوية على مدة القطعة (يشمل السرعة والمنحنيات والعكس).
     * map فارغة: تشغيل عادي من البداية مع التكرار (للموسيقى).
     */
    class Piece(val pcm: ShortArray, val pcmStart: Double, val at: Double, val dur: Double,
                val volume: Float, val map: DoubleArray,
                val fadeIn: Double = 0.0, val fadeOut: Double = 0.0) {
        internal val frames = pcm.size / 2
        internal val start = Math.round(at * RATE)
        internal val length = Math.round(dur * RATE)
        private val fi = maxOf(FADE.toLong(), Math.round(fadeIn * RATE)).toFloat()
        private val fo = maxOf(FADE.toLong(), Math.round(fadeOut * RATE)).toFloat()
        internal val straight = map.size >= 2 && run {
            val step = dur / (map.size - 1)
            (1 until map.size - 1).all { kotlin.math.abs(map[it] - map[it - 1] - step) < 0.002 }
        }
        private val tail = FloatArray(HOP * 2)
        private val hopOut = FloatArray(HOP * 2)
        private var hopIndex = -1L
        private var lastPos = Double.NaN

        private fun at(frame: Long, ch: Int): Float =
            if (frame < 0 || frame >= frames) 0f else pcm[(frame * 2 + ch).toInt()].toFloat()

        /** زمن المصدر (بالعينات داخل pcm) عند العينة local من القطعة */
        internal fun source(local: Long): Double {
            val u = (local.toDouble() / maxOf(1L, length)) * (map.size - 1)
            val i = u.toInt().coerceIn(0, map.size - 2)
            val t = map[i] + (map[i + 1] - map[i]) * (u - i)
            return (t - pcmStart) * RATE
        }

        /** يولّد الحبيبة التالية: تغيير السرعة دون تغيير طبقة الصوت */
        private fun nextHop() {
            hopIndex++
            val local = hopIndex * HOP
            val dir = if (source(minOf(local + HOP, length)) >= source(local)) 1 else -1
            var pos = source(local)
            if (!lastPos.isNaN()) {
                // نختار الإزاحة التي تشبه استمرار الحبيبة السابقة
                val want = lastPos.toLong() + dir * HOP
                var best = -Float.MAX_VALUE
                var shift = 0
                var d = -SEEK
                while (d <= SEEK) {
                    var score = 0f
                    var energy = 1f
                    var k = 0
                    while (k < HOP) {
                        val a = at(want + dir * k, 0)
                        val b = at(pos.toLong() + d + dir * k, 0)
                        score += a * b
                        energy += b * b
                        k += 8
                    }
                    val s = score / kotlin.math.sqrt(energy)
                    if (s > best) { best = s; shift = d }
                    d += 8
                }
                pos += shift
            }
            val first = lastPos.isNaN()
            lastPos = pos
            val p = pos.toLong()
            for (n in 0 until HOP) {
                val up = (0.5 - 0.5 * kotlin.math.cos(Math.PI * n / HOP)).toFloat()
                for (ch in 0..1) {
                    val head = at(p + dir * n, ch)
                    hopOut[n * 2 + ch] = if (first) head else tail[n * 2 + ch] + head * up
                    tail[n * 2 + ch] = at(p + dir * (n + HOP), ch) * (1f - up)
                }
            }
        }

        /** يضيف إسهام القطعة إلى مخزن يبدأ عند العينة from. النداءات متتابعة */
        internal fun add(out: FloatArray, from: Long, count: Int) {
            var n = maxOf(0L, start - from).toInt()
            while (n < count) {
                val local = from + n - start
                if (local >= length) break
                val edge = minOf(1f, minOf(local / fi, (length - local) / fo))
                val gain = volume * edge
                if (map.isEmpty()) {
                    if (frames == 0) return
                    val f = local % frames
                    out[n * 2] += at(f, 0) * gain
                    out[n * 2 + 1] += at(f, 1) * gain
                } else if (straight) {
                    val f = Math.round(source(0)) + local
                    out[n * 2] += at(f, 0) * gain
                    out[n * 2 + 1] += at(f, 1) * gain
                } else {
                    while (hopIndex < local / HOP) nextHop()
                    val i = (local % HOP).toInt()
                    out[n * 2] += hopOut[i * 2] * gain
                    out[n * 2 + 1] += hopOut[i * 2 + 1] * gain
                }
                n++
            }
        }
    }

    /** يمزج كل القطع على مدة total ويسلّم النتيجة على دفعات */
    fun render(total: Double, pieces: List<Piece>, sink: (ShortArray, Int) -> Unit) {
        val frames = Math.round(total * RATE)
        val chunk = 8192
        val mix = FloatArray(chunk * 2)
        val out = ShortArray(chunk * 2)
        var from = 0L
        while (from < frames) {
            val count = minOf(chunk.toLong(), frames - from).toInt()
            mix.fill(0f)
            for (p in pieces) p.add(mix, from, count)
            for (i in 0 until count * 2) out[i] = limit(mix[i])
            sink(out, count)
            from += count
        }
    }

    /** يلين القمم بدل قصّها */
    private fun limit(v: Float): Short {
        val x = v / 32767f
        val a = kotlin.math.abs(x)
        val y = if (a <= 0.8f) a else 0.8f + 0.2f * kotlin.math.tanh((a - 0.8f) / 0.2f)
        return (Math.copySign(y, x) * 32767f).toInt().toShort()
    }

    /** تحويل أي معدل وعدد قنوات إلى ستيريو بمعدل RATE */
    fun toStereo(input: ShortArray, count: Int, rate: Int, channels: Int): ShortArray {
        val inFrames = count / channels
        val outFrames = (inFrames.toLong() * RATE / rate).toInt()
        val out = ShortArray(outFrames * 2)
        for (i in 0 until outFrames) {
            val x = i.toDouble() * rate / RATE
            val a = x.toInt().coerceAtMost(inFrames - 1)
            val b = minOf(a + 1, inFrames - 1)
            val f = (x - a).toFloat()
            for (ch in 0..1) {
                val c = if (channels == 1) 0 else ch
                val va = input[a * channels + c]
                out[i * 2 + ch] = (va + (input[b * channels + c] - va) * f).toInt().toShort()
            }
        }
        return out
    }
}
