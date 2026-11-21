package com.kartopu.saldirisi

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import java.io.File
import java.io.FileOutputStream
import java.util.Random
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin

/**
 * Oyunun tüm sesleri kodla sentezlenir (harici ses dosyası yok).
 * Üretilen WAV'lar önbelleğe yazılıp SoundPool ile çalınır.
 */
class SoundFx(context: Context) {
    companion object {
        const val THROW = 0
        const val SPLAT = 1
        const val HIT = 2
        const val HURT = 3
        const val POWER = 4
        const val WAVE = 5
        const val OVER = 6
        const val BLOCK = 7
        const val POOF = 8
        const val CLICK = 9
        const val COMBO = 10
        private const val COUNT = 11
        private const val SR = 22050
    }

    private val pool: SoundPool = SoundPool.Builder()
        .setMaxStreams(10)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        )
        .build()
    private val ids = IntArray(COUNT)
    private val rnd = Random(7)

    @Volatile
    var enabled = true

    init {
        val dir = context.cacheDir
        for (i in 0 until COUNT) {
            try {
                val f = File(dir, "kartopu_fx_v1_$i.wav")
                if (!f.exists() || f.length() < 64) writeWav(f, synth(i))
                ids[i] = pool.load(f.path, 1)
            } catch (e: Exception) {
                ids[i] = 0
            }
        }
    }

    fun play(i: Int, vol: Float = 1f, rate: Float = 1f) {
        if (!enabled || ids[i] == 0) return
        val v = vol.coerceIn(0f, 1f)
        pool.play(ids[i], v, v, 1, 0, rate.coerceIn(0.5f, 2f))
    }

    fun release() = pool.release()

    // ---------------------------------------------------------------- sentez

    private fun buf(sec: Float) = FloatArray((sec * SR).toInt())

    private fun noise() = rnd.nextFloat() * 2f - 1f

    private fun synth(i: Int): FloatArray = when (i) {
        THROW -> whoosh()
        SPLAT -> splat(0.22f, 0.25f, 140f)
        HIT -> mix(splat(0.2f, 0.3f, 150f), tone(0.22f, 760f, 340f, 0.22f, 10f, square = true))
        HURT -> mix(tone(0.38f, 330f, 110f, 0.45f, 5f, square = false, saw = true), splat(0.2f, 0.2f, 100f))
        POWER -> notes(floatArrayOf(523f, 659f, 784f, 1047f), 0.075f, 0.4f)
        WAVE -> notes(floatArrayOf(659f, 988f), 0.15f, 0.45f)
        OVER -> notes(floatArrayOf(523f, 440f, 349f, 262f), 0.22f, 0.45f)
        BLOCK -> splat(0.14f, 0.12f, 90f)
        POOF -> mix(poof(), tone(0.16f, 420f, 980f, 0.16f, 6f, square = false))
        CLICK -> tone(0.05f, 900f, 900f, 0.3f, 40f, square = false)
        COMBO -> notes(floatArrayOf(784f, 1175f), 0.08f, 0.35f)
        else -> buf(0.05f)
    }.also { normalize(it) }

    private fun whoosh(): FloatArray {
        val d = 0.17f
        val out = buf(d)
        var lp = 0f
        for (n in out.indices) {
            val t = n.toFloat() / SR
            val a = 0.04f + 0.4f * (t / d)
            lp += a * (noise() - lp)
            val env = sin(PI.toFloat() * t / d)
            out[n] = lp * env * env * 0.9f
        }
        return out
    }

    private fun splat(d: Float, cutoff: Float, thump: Float): FloatArray {
        val out = buf(d)
        var lp = 0f
        var phase = 0f
        for (n in out.indices) {
            val t = n.toFloat() / SR
            lp += cutoff * (noise() - lp)
            val f = thump * exp(-t * 8f)
            phase += 2f * PI.toFloat() * f / SR
            out[n] = lp * exp(-t * 20f) * 0.9f + sin(phase) * 0.55f * exp(-t * 18f)
        }
        return out
    }

    private fun poof(): FloatArray {
        val d = 0.3f
        val out = buf(d)
        var lp = 0f
        for (n in out.indices) {
            val t = n.toFloat() / SR
            val x = noise()
            lp += 0.3f * (x - lp)
            out[n] = (x - lp) * exp(-t * 12f) * 0.7f
        }
        return out
    }

    private fun tone(
        d: Float, f0: Float, f1: Float, amp: Float, decay: Float,
        square: Boolean, saw: Boolean = false
    ): FloatArray {
        val out = buf(d)
        var phase = 0f
        for (n in out.indices) {
            val t = n.toFloat() / SR
            val f = f0 + (f1 - f0) * (t / d)
            phase += f / SR
            phase -= phase.toInt()
            val w = when {
                square -> if (phase < 0.5f) 0.6f else -0.6f
                saw -> phase * 2f - 1f
                else -> sin(2f * PI.toFloat() * phase)
            }
            val attack = (t / 0.005f).coerceAtMost(1f)
            out[n] = w * amp * attack * exp(-t * decay)
        }
        return out
    }

    private fun notes(freqs: FloatArray, each: Float, amp: Float): FloatArray {
        val last = each * 2.2f
        val total = each * (freqs.size - 1) + last
        val out = buf(total)
        for ((k, f) in freqs.withIndex()) {
            val start = (k * each * SR).toInt()
            val len = ((if (k == freqs.size - 1) last else each * 1.3f) * SR).toInt()
            var phase = 0f
            for (n in 0 until len) {
                val idx = start + n
                if (idx >= out.size) break
                val t = n.toFloat() / SR
                phase += f / SR
                phase -= phase.toInt()
                // üçgen dalga
                val tri = 4f * abs(phase - 0.5f) - 1f
                val env = (t / 0.006f).coerceAtMost(1f) * exp(-t * 6f)
                out[idx] += tri * amp * env
            }
        }
        return out
    }

    private fun mix(a: FloatArray, b: FloatArray): FloatArray {
        val out = FloatArray(maxOf(a.size, b.size))
        for (n in out.indices) {
            out[n] = (if (n < a.size) a[n] else 0f) + (if (n < b.size) b[n] else 0f)
        }
        return out
    }

    private fun normalize(a: FloatArray) {
        var peak = 0.0001f
        for (v in a) peak = maxOf(peak, abs(v))
        val g = 0.9f / peak
        for (n in a.indices) a[n] *= g
    }

    private fun writeWav(f: File, data: FloatArray) {
        val bytes = ByteArray(44 + data.size * 2)
        fun i32(o: Int, v: Int) {
            bytes[o] = v.toByte(); bytes[o + 1] = (v shr 8).toByte()
            bytes[o + 2] = (v shr 16).toByte(); bytes[o + 3] = (v shr 24).toByte()
        }
        fun i16(o: Int, v: Int) {
            bytes[o] = v.toByte(); bytes[o + 1] = (v shr 8).toByte()
        }
        fun str(o: Int, s: String) {
            for (k in s.indices) bytes[o + k] = s[k].code.toByte()
        }
        str(0, "RIFF"); i32(4, 36 + data.size * 2); str(8, "WAVE")
        str(12, "fmt "); i32(16, 16); i16(20, 1); i16(22, 1)
        i32(24, SR); i32(28, SR * 2); i16(32, 2); i16(34, 16)
        str(36, "data"); i32(40, data.size * 2)
        for (n in data.indices) {
            val v = (data[n].coerceIn(-1f, 1f) * 32767f).toInt()
            i16(44 + n * 2, v)
        }
        FileOutputStream(f).use { it.write(bytes) }
    }
}
