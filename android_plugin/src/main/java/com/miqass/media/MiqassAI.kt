package com.miqass.media

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer

/** استدلال محلي بالكامل عبر ONNX Runtime: حذف خلفية (U2Netp) وإزالة عناصر (LaMa) */
object MiqassAI {
    private val env: OrtEnvironment by lazy { OrtEnvironment.getEnvironment() }
    private val sessions = HashMap<String, OrtSession>()

    private fun session(path: String): OrtSession = synchronized(sessions) {
        sessions.getOrPut(path) {
            // نبقي جلسة واحدة فقط لتوفير الذاكرة (LaMa ثقيل)
            sessions.values.forEach { try { it.close() } catch (_: Exception) {} }
            sessions.clear()
            val o = OrtSession.SessionOptions()
            o.setIntraOpNumThreads(4)
            env.createSession(path, o)
        }
    }

    private fun floatBuf(n: Int): FloatBuffer =
        ByteBuffer.allocateDirect(n * 4).order(ByteOrder.nativeOrder()).asFloatBuffer()

    /** يكتب قناع الأمام (أبيض = أمام) بحجم 320x320 كصورة رمادية PNG */
    fun removeBg(model: String, imgPath: String, outMask: String): Boolean {
        val src = BitmapFactory.decodeFile(imgPath) ?: return false
        val n = 320
        val s = Bitmap.createScaledBitmap(src, n, n, true)
        val px = IntArray(n * n)
        s.getPixels(px, 0, n, 0, 0, n, n)
        var mx = 1
        for (p in px) {
            mx = maxOf(mx, (p shr 16) and 255, (p shr 8) and 255, p and 255)
        }
        val mean = floatArrayOf(0.485f, 0.456f, 0.406f)
        val std = floatArrayOf(0.229f, 0.224f, 0.225f)
        val buf = floatBuf(3 * n * n)
        for (c in 0..2) {
            val shift = 16 - 8 * c
            for (p in px) {
                val v = ((p shr shift) and 255) / mx.toFloat()
                buf.put((v - mean[c]) / std[c])
            }
        }
        buf.rewind()
        val sess = session(model)
        OnnxTensor.createTensor(env, buf, longArrayOf(1, 3, n.toLong(), n.toLong())).use { t ->
            sess.run(mapOf(sess.inputNames.first() to t)).use { r ->
                @Suppress("UNCHECKED_CAST")
                val out = (r[0].value as Array<Array<Array<FloatArray>>>)[0][0]
                var lo = Float.MAX_VALUE
                var hi = -Float.MAX_VALUE
                for (row in out) for (v in row) { if (v < lo) lo = v; if (v > hi) hi = v }
                val span = maxOf(hi - lo, 1e-6f)
                val m = IntArray(n * n)
                for (y in 0 until n) for (x in 0 until n) {
                    val g = (((out[y][x] - lo) / span) * 255f).toInt().coerceIn(0, 255)
                    m[y * n + x] = (0xFF shl 24) or (g shl 16) or (g shl 8) or g
                }
                val bm = Bitmap.createBitmap(m, n, n, Bitmap.Config.ARGB_8888)
                File(outMask).outputStream().use { bm.compress(Bitmap.CompressFormat.PNG, 100, it) }
            }
        }
        return true
    }

    /** يملأ المناطق البيضاء في القناع (نفس حجم الصورة) ويكتب النتيجة PNG */
    fun inpaint(model: String, imgPath: String, maskPath: String, outPath: String): Boolean {
        val src = BitmapFactory.decodeFile(imgPath) ?: return false
        val msk = BitmapFactory.decodeFile(maskPath) ?: return false
        val w = src.width
        val h = src.height
        if (msk.width != w || msk.height != h) return false
        val sp = IntArray(w * h)
        val mp = IntArray(w * h)
        src.getPixels(sp, 0, w, 0, 0, w, h)
        msk.getPixels(mp, 0, w, 0, 0, w, h)
        var x0 = w; var y0 = h; var x1 = -1; var y1 = -1
        for (y in 0 until h) for (x in 0 until w) {
            if ((mp[y * w + x] shr 16) and 255 > 127) {
                if (x < x0) x0 = x; if (x > x1) x1 = x
                if (y < y0) y0 = y; if (y > y1) y1 = y
            }
        }
        if (x1 < 0) return false
        // مربع حول المنطقة مع سياق كافٍ
        val minSide = minOf(w, h)
        var side = (maxOf(x1 - x0, y1 - y0) * 2).coerceAtLeast(320)
        side = minOf(side, minSide)
        val cx = (x0 + x1) / 2
        val cy = (y0 + y1) / 2
        val rx = (cx - side / 2).coerceIn(0, w - side)
        val ry = (cy - side / 2).coerceIn(0, h - side)
        val crop = Bitmap.createBitmap(src, rx, ry, side, side)
        val cm = Bitmap.createBitmap(msk, rx, ry, side, side)
        val k = 512
        val ci = Bitmap.createScaledBitmap(crop, k, k, true)
        val cmk = Bitmap.createScaledBitmap(cm, k, k, true)
        val ip = IntArray(k * k)
        val mk = IntArray(k * k)
        ci.getPixels(ip, 0, k, 0, 0, k, k)
        cmk.getPixels(mk, 0, k, 0, 0, k, k)
        val img = floatBuf(3 * k * k)
        for (c in 0..2) {
            val shift = 16 - 8 * c
            for (p in ip) img.put(((p shr shift) and 255) / 255f)
        }
        img.rewind()
        val mask = floatBuf(k * k)
        for (p in mk) mask.put(if (((p shr 16) and 255) > 127) 1f else 0f)
        mask.rewind()
        val sess = session(model)
        val res = IntArray(k * k)
        OnnxTensor.createTensor(env, img, longArrayOf(1, 3, k.toLong(), k.toLong())).use { ti ->
            OnnxTensor.createTensor(env, mask, longArrayOf(1, 1, k.toLong(), k.toLong())).use { tm ->
                val inputs = HashMap<String, OnnxTensor>()
                val names = sess.inputNames.toList()
                inputs[names.firstOrNull { it.contains("image") } ?: names[0]] = ti
                inputs[names.firstOrNull { it.contains("mask") } ?: names[1]] = tm
                sess.run(inputs).use { r ->
                    @Suppress("UNCHECKED_CAST")
                    val o = (r[0].value as Array<Array<Array<FloatArray>>>)[0]
                    for (y in 0 until k) for (x in 0 until k) {
                        val rr = o[0][y][x].toInt().coerceIn(0, 255)
                        val gg = o[1][y][x].toInt().coerceIn(0, 255)
                        val bb = o[2][y][x].toInt().coerceIn(0, 255)
                        res[y * k + x] = (0xFF shl 24) or (rr shl 16) or (gg shl 8) or bb
                    }
                }
            }
        }
        val full = Bitmap.createScaledBitmap(Bitmap.createBitmap(res, k, k, Bitmap.Config.ARGB_8888), side, side, true)
        val fp = IntArray(side * side)
        full.getPixels(fp, 0, side, 0, 0, side, side)
        // لصق النتيجة داخل المنطقة المحددة فقط، والباقي يبقى كما هو بدقته الأصلية
        for (y in 0 until side) for (x in 0 until side) {
            val i = (ry + y) * w + (rx + x)
            if (((mp[i] shr 16) and 255) > 127) sp[i] = fp[y * side + x]
        }
        val out = Bitmap.createBitmap(sp, w, h, Bitmap.Config.ARGB_8888)
        File(outPath).outputStream().use { out.compress(Bitmap.CompressFormat.PNG, 100, it) }
        return true
    }

    @Volatile var progress = 0f

    /** تكبير ×4 بنموذج Real-ESRGAN على مربعات صغيرة حتى لا تمتلئ الذاكرة. المدخل RGB بين 0 و1 */
    fun upscale(model: String, imgPath: String, outPath: String): Boolean {
        progress = 0f
        val src = BitmapFactory.decodeFile(imgPath) ?: return false
        val w = src.width
        val h = src.height
        val sp = IntArray(w * h)
        src.getPixels(sp, 0, w, 0, 0, w, h)
        val scale = 4
        val out = IntArray(w * scale * h * scale)
        val ow = w * scale
        val tile = 160
        val pad = 14
        val sess = session(model)
        val cols = (w + tile - 1) / tile
        val rows = (h + tile - 1) / tile
        var done = 0
        for (ty in 0 until rows) for (tx in 0 until cols) {
            val x0 = tx * tile
            val y0 = ty * tile
            val x1 = minOf(w, x0 + tile)
            val y1 = minOf(h, y0 + tile)
            val cx0 = maxOf(0, x0 - pad)
            val cy0 = maxOf(0, y0 - pad)
            val cx1 = minOf(w, x1 + pad)
            val cy1 = minOf(h, y1 + pad)
            val cw = cx1 - cx0
            val ch = cy1 - cy0
            val buf = floatBuf(3 * cw * ch)
            for (c in 0..2) {
                val shift = 16 - 8 * c
                for (y in cy0 until cy1) for (x in cx0 until cx1)
                    buf.put(((sp[y * w + x] shr shift) and 255) / 255f)
            }
            buf.rewind()
            OnnxTensor.createTensor(env, buf, longArrayOf(1, 3, ch.toLong(), cw.toLong())).use { t ->
                sess.run(mapOf(sess.inputNames.first() to t)).use { r ->
                    @Suppress("UNCHECKED_CAST")
                    val o = (r[0].value as Array<Array<Array<FloatArray>>>)[0]
                    for (y in y0 until y1) for (x in x0 until x1) {
                        for (dy in 0 until scale) for (dx in 0 until scale) {
                            val py = (y - cy0) * scale + dy
                            val px = (x - cx0) * scale + dx
                            val rr = (o[0][py][px] * 255f + 0.5f).toInt().coerceIn(0, 255)
                            val gg = (o[1][py][px] * 255f + 0.5f).toInt().coerceIn(0, 255)
                            val bb = (o[2][py][px] * 255f + 0.5f).toInt().coerceIn(0, 255)
                            out[(y * scale + dy) * ow + x * scale + dx] = (0xFF shl 24) or (rr shl 16) or (gg shl 8) or bb
                        }
                    }
                }
            }
            done++
            progress = done.toFloat() / (cols * rows)
        }
        val bm = Bitmap.createBitmap(out, ow, h * scale, Bitmap.Config.ARGB_8888)
        File(outPath).outputStream().use { bm.compress(Bitmap.CompressFormat.PNG, 100, it) }
        progress = 1f
        return true
    }
}
