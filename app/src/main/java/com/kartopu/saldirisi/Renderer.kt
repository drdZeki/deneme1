package com.kartopu.saldirisi

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** Oyundaki her şeyi (karakterler, siperler, arayüz) Canvas üzerine prosedürel olarak çizer. */
class Renderer(private val g: Game) {

    private companion object {
        val WHITE = 0xFFFFFFFF.toInt()
        val BLACK = 0xFF000000.toInt()
        val SKIN = 0xFFFFD7B5.toInt()
        val FORT = 0xFFEAF4FD.toInt()
        val FORT_SHADE = 0xFFB9D3EA.toInt()
        val OUTLINE = 0xFF1F4E79.toInt()
        val BALL_SHADE = 0xFFC9DDF0.toInt()
        val BALL_LINE = 0xFF92B2D3.toInt()
        val ICE = 0xFF9FD8FF.toInt()
        val MITTEN = 0xFFECEFF1.toInt()
    }

    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val bold = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
    private val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = bold
        textAlign = Paint.Align.CENTER
    }
    private val textStroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = bold
        textAlign = Paint.Align.CENTER
        style = Paint.Style.STROKE
        strokeJoin = Paint.Join.ROUND
    }
    private val rect = RectF()
    private val path = Path()
    private val heart = Path().apply {
        moveTo(0f, 0.38f)
        cubicTo(-0.05f, 0.32f, -0.5f, 0.06f, -0.5f, -0.18f)
        cubicTo(-0.5f, -0.45f, -0.18f, -0.56f, 0f, -0.3f)
        cubicTo(0.18f, -0.56f, 0.5f, -0.45f, 0.5f, -0.18f)
        cubicTo(0.5f, 0.06f, 0.05f, 0.32f, 0f, 0.38f)
        close()
    }
    private var bg: Bitmap? = null

    private var flashAmt = 0f
    private var frozenTint = false

    // ================================================================ arka plan

    fun rebuild(w: Int, h: Int) {
        bg?.recycle()
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        c.scale(g.scale, g.scale)
        drawBackground(c)
        bg = bmp
    }

    private fun drawBackground(c: Canvas) {
        val W = g.W
        val H = g.H
        val hy = g.horizonY
        val r = java.util.Random(42)
        val bgp = Paint(Paint.ANTI_ALIAS_FLAG)

        // gökyüzü
        bgp.shader = LinearGradient(0f, 0f, 0f, hy + 60f, 0xFF4FA3DE.toInt(), 0xFFD3ECFC.toInt(), Shader.TileMode.CLAMP)
        c.drawRect(0f, 0f, W, hy + 60f, bgp)
        bgp.shader = null

        // güneş
        bgp.color = 0x44FFF6D5
        c.drawCircle(W * 0.8f, hy * 0.38f, 120f, bgp)
        bgp.color = 0xFFFFF4C9.toInt()
        c.drawCircle(W * 0.8f, hy * 0.38f, 72f, bgp)

        // bulutlar
        bgp.color = 0xDDFFFFFF.toInt()
        for (k in 0 until 4) {
            val cx = r.nextFloat() * W
            val cy = hy * (0.15f + r.nextFloat() * 0.45f)
            val s = 0.7f + r.nextFloat() * 0.6f
            c.drawOval(cx - 90f * s, cy - 30f * s, cx + 90f * s, cy + 30f * s, bgp)
            c.drawOval(cx - 50f * s, cy - 60f * s, cx + 40f * s, cy + 10f * s, bgp)
            c.drawOval(cx - 10f * s, cy - 45f * s, cx + 80f * s, cy + 15f * s, bgp)
        }

        // uzak dağlar
        val m = Path()
        m.moveTo(0f, hy + 20f)
        var x = 0f
        val peaks = ArrayList<FloatArray>()
        while (x < W + 200f) {
            val pw = 180f + r.nextFloat() * 160f
            val ph = 120f + r.nextFloat() * 150f
            m.lineTo(x + pw / 2f, hy - ph)
            peaks.add(floatArrayOf(x + pw / 2f, hy - ph, pw))
            m.lineTo(x + pw, hy + 20f)
            x += pw * 0.7f
        }
        m.lineTo(W, hy + 40f); m.lineTo(0f, hy + 40f); m.close()
        bgp.color = 0xFF9DB8D8.toInt()
        c.drawPath(m, bgp)
        bgp.color = 0xFFF2F8FF.toInt()
        for (pk in peaks) {
            val px = pk[0]; val py = pk[1]; val pw = pk[2]
            val cap = Path()
            cap.moveTo(px, py)
            cap.lineTo(px + pw * 0.16f, py + 45f)
            cap.lineTo(px + pw * 0.06f, py + 38f)
            cap.lineTo(px - pw * 0.02f, py + 50f)
            cap.lineTo(px - pw * 0.1f, py + 36f)
            cap.lineTo(px - pw * 0.16f, py + 45f)
            cap.close()
            c.drawPath(cap, bgp)
        }

        // yakın tepeler
        bgp.color = 0xFFDCEAF7.toInt()
        c.drawOval(-200f, hy - 50f, W * 0.6f, hy + 90f, bgp)
        c.drawOval(W * 0.4f, hy - 40f, W + 220f, hy + 90f, bgp)

        // çam ağaçları
        var tx = -20f
        while (tx < W + 40f) {
            val th = 70f + r.nextFloat() * 70f
            val base = hy + 30f + r.nextFloat() * 14f
            drawPine(c, bgp, tx, base, th)
            tx += 45f + r.nextFloat() * 70f
        }

        // zemin
        bgp.shader = LinearGradient(0f, hy + 30f, 0f, H, 0xFFE6F1FB.toInt(), 0xFFFFFFFF.toInt(), Shader.TileMode.CLAMP)
        c.drawRect(0f, hy + 36f, W, H, bgp)
        bgp.shader = null

        // kar tümsekleri
        for (k in 0 until 26) {
            val gy = hy + 60f + r.nextFloat() * (H - hy - 60f)
            val s = g.persp(gy)
            val gx = r.nextFloat() * W
            bgp.color = 0x22839FC4
            c.drawOval(gx - 110f * s, gy - 10f * s, gx + 110f * s, gy + 14f * s, bgp)
            bgp.color = 0x55FFFFFF
            c.drawOval(gx - 90f * s, gy - 16f * s, gx + 70f * s, gy + 4f * s, bgp)
        }

        // alt kontrol bölgesi: hafif mavi şerit
        bgp.color = 0x14336699
        c.drawRect(0f, g.controlTop + 140f, W, H, bgp)
    }

    private fun drawPine(c: Canvas, bp: Paint, x: Float, base: Float, h: Float) {
        bp.color = 0xFF6D4C41.toInt()
        c.drawRect(x - 5f, base - h * 0.18f, x + 5f, base, bp)
        val layers = 3
        for (i in 0 until layers) {
            val ly = base - h * 0.15f - i * h * 0.26f
            val lw = h * (0.42f - i * 0.09f)
            val t = Path()
            t.moveTo(x, ly - h * 0.38f)
            t.lineTo(x + lw, ly)
            t.lineTo(x - lw, ly)
            t.close()
            bp.color = 0xFF2F6B55.toInt()
            c.drawPath(t, bp)
            val sn = Path()
            sn.moveTo(x, ly - h * 0.38f)
            sn.lineTo(x + lw * 0.45f, ly - h * 0.2f)
            sn.lineTo(x + lw * 0.1f, ly - h * 0.24f)
            sn.lineTo(x - lw * 0.2f, ly - h * 0.18f)
            sn.lineTo(x - lw * 0.45f, ly - h * 0.2f)
            sn.close()
            bp.color = 0xFFF5FAFF.toInt()
            c.drawPath(sn, bp)
        }
    }

    // ================================================================ ana çizim

    fun draw(c: Canvas) {
        c.drawColor(0xFFE9F3FC.toInt())
        c.save()
        if (g.shake > 0f && g.mode == Game.Mode.PLAYING) {
            c.translate(g.rf(-1f, 1f) * g.shake * g.scale, g.rf(-1f, 1f) * g.shake * g.scale)
        }
        bg?.let { c.drawBitmap(it, 0f, 0f, null) }
        c.scale(g.scale, g.scale)
        drawScene(c)
        c.restore()

        c.save()
        c.scale(g.scale, g.scale)
        drawFlakes(c)
        when (g.mode) {
            Game.Mode.MENU -> drawMenu(c)
            Game.Mode.PLAYING -> drawHud(c)
            Game.Mode.PAUSED -> { drawHud(c); drawPause(c) }
            Game.Mode.GAME_OVER -> drawGameOver(c)
        }
        c.restore()
    }

    private fun drawScene(c: Canvas) {
        val menu = g.mode == Game.Mode.MENU
        val list = if (menu) g.menuKids else g.enemies

        for (e in list) if (e.fortIdx >= 0 && g.forts[e.fortIdx].back) drawKid(c, e)
        for (f in g.forts) if (f.back) drawFort(c, f)
        if (!menu) {
            for (e in list) if (e.fortIdx < 0) {
                if (e.type == EnemyType.BOSS) drawSnowman(c, e) else drawKid(c, e)
            }
        }
        for (e in list) if (e.fortIdx >= 0 && !g.forts[e.fortIdx].back) drawKid(c, e)
        for (f in g.forts) if (!f.back) drawFort(c, f)

        if (!menu) {
            g.bossRef?.let { drawBossBar(c, it) }
            for (pu in g.powerUps) drawPowerUp(c, pu)
        }

        drawPlayer(c)
        drawWall(c)

        if (!menu) {
            for (b in g.balls) if (!b.fromPlayer) drawIndicator(c, b)
            for (b in g.balls) drawBall(c, b)
        }
        for (pt in g.particles) {
            val a = (pt.life / pt.maxLife).coerceIn(0f, 1f)
            p.color = withAlpha(pt.color, a)
            c.drawCircle(pt.x, pt.y, pt.r * (0.5f + 0.5f * a), p)
        }
        for (t in g.texts) {
            val a = (t.life / (t.maxLife * 0.4f)).coerceIn(0f, 1f)
            outlined(c, t.text, t.x, t.y, t.size, withAlpha(t.color, a), withAlpha(OUTLINE, a), t.size * 0.16f)
        }
    }

    // ================================================================ öğeler

    private fun drawFort(c: Canvas, f: Fort) {
        c.save()
        c.translate(f.x, f.y)
        c.scale(f.s, f.s)
        p.color = 0x3384A6CC
        c.drawOval(-140f, -14f, 140f, 16f, p)
        p.color = FORT
        c.drawRoundRect(-125f, -115f, 125f, 0f, 30f, 30f, p)
        p.color = 0x66B9D3EA
        c.drawRoundRect(-125f, -34f, 125f, 0f, 20f, 20f, p)
        stroke.color = 0x99B9D3EA.toInt()
        stroke.strokeWidth = 4f
        c.drawLine(-118f, -40f, 118f, -40f, stroke)
        c.drawLine(-120f, -78f, 120f, -78f, stroke)
        for (bx in floatArrayOf(-70f, 5f, 80f)) c.drawLine(bx, -78f, bx, -40f, stroke)
        for (bx in floatArrayOf(-35f, 45f)) c.drawLine(bx, -115f, bx, -78f, stroke)
        for (bx in floatArrayOf(-40f, 40f)) c.drawLine(bx, -40f, bx, -4f, stroke)
        p.color = WHITE
        c.drawRoundRect(-132f, -126f, 132f, -100f, 18f, 18f, p)
        c.drawCircle(-90f, -120f, 18f, p)
        c.drawCircle(60f, -122f, 16f, p)
        if (f.flash > 0f) {
            p.color = withAlpha(WHITE, f.flash / 0.15f * 0.7f)
            c.drawRoundRect(-128f, -126f, 128f, 0f, 30f, 30f, p)
        }
        c.restore()
    }

    private fun drawArm(c: Canvas, sx: Float, sy: Float, deg: Float, len: Float, color: Int, ball: Boolean) {
        val rad = deg * PI.toFloat() / 180f
        val hx = sx + sin(rad) * len
        val hy = sy + cos(rad) * len
        stroke.color = tc(color)
        stroke.strokeWidth = 20f
        c.drawLine(sx, sy, hx, hy, stroke)
        p.color = tc(MITTEN)
        c.drawCircle(hx, hy, 12f, p)
        if (ball) drawSnowball(c, hx, hy - 8f, 16f)
    }

    private fun drawSnowball(c: Canvas, x: Float, y: Float, r: Float) {
        p.color = BALL_SHADE
        c.drawCircle(x, y, r, p)
        p.color = WHITE
        c.drawCircle(x - r * 0.15f, y - r * 0.15f, r * 0.8f, p)
        stroke.color = BALL_LINE
        stroke.strokeWidth = max(2f, r * 0.12f)
        c.drawCircle(x, y, r, stroke)
    }

    private fun drawKid(c: Canvas, e: Enemy) {
        val s = e.total
        val dying = e.state == EState.DYING
        val dt = if (dying) 1f - (e.timer / e.deathTime).coerceIn(0f, 1f) else 0f
        c.save()
        if (e.fortIdx >= 0) {
            val f = g.forts[e.fortIdx]
            c.clipRect(0f, 0f, g.W, f.y + 2f * f.s)
        }
        c.translate(e.x, e.y + e.offsetY())
        c.scale(s, s)
        if (dying) c.rotate(e.spinDir * dt * 75f, 0f, -40f)
        flashAmt = if (e.hitFlash > 0f) (e.hitFlash / 0.22f).coerceIn(0f, 1f) * 0.85f else 0f
        frozenTint = g.freezeTimer > 0f && !dying && g.mode == Game.Mode.PLAYING
        val walk = if (e.type == EnemyType.RUNNER && e.state == EState.RUNNING) sin(g.time * 16f) * 9f else 0f
        val dark = mix(e.coat, BLACK, 0.22f)

        if (e.fortIdx < 0) {
            p.color = 0x3384A6CC
            c.drawOval(-55f, -10f, 55f, 12f, p)
        }
        // bacaklar ve botlar
        p.color = tc(0xFF34446B.toInt())
        c.drawRoundRect(-30f + walk, -64f, -6f + walk, -4f, 8f, 8f, p)
        c.drawRoundRect(6f - walk, -64f, 30f - walk, -4f, 8f, 8f, p)
        p.color = tc(0xFF4E342E.toInt())
        c.drawRoundRect(-34f + walk, -16f, -4f + walk, 2f, 8f, 8f, p)
        c.drawRoundRect(4f - walk, -16f, 34f - walk, 2f, 8f, 8f, p)

        drawArm(c, -40f, -138f, -25f + walk, 60f, dark, false)

        // mont
        p.color = tc(e.coat)
        c.drawRoundRect(-46f, -152f, 46f, -52f, 24f, 24f, p)
        p.color = tc(mix(e.coat, WHITE, 0.22f))
        c.drawRoundRect(-38f, -142f, -24f, -70f, 7f, 7f, p)
        p.color = tc(dark)
        c.drawRect(-3f, -140f, 3f, -56f, p)
        p.color = tc(0xFFFFFFFF.toInt())
        c.drawRoundRect(-48f, -66f, 48f, -52f, 7f, 7f, p)

        val armDeg = when (e.state) {
            EState.AIMING -> 25f + 140f * easeOut(e.throwProgress())
            EState.RECOVER -> 75f
            EState.DYING -> 130f
            else -> 25f - walk
        }
        drawArm(c, 40f, -138f, armDeg, 60f, dark, e.state == EState.AIMING)

        // kafa
        p.color = tc(SKIN)
        c.drawCircle(0f, -186f, 40f, p)
        p.color = tc(0x55FF6E6E)
        c.drawCircle(-23f, -173f, 8f, p)
        c.drawCircle(23f, -173f, 8f, p)

        // gözler
        stroke.color = tc(0xFF2B2B3A.toInt())
        if (dying) {
            stroke.strokeWidth = 5f
            for (ex in floatArrayOf(-14f, 14f)) {
                c.drawLine(ex - 6f, -194f, ex + 6f, -182f, stroke)
                c.drawLine(ex + 6f, -194f, ex - 6f, -182f, stroke)
            }
        } else {
            p.color = tc(0xFF2B2B3A.toInt())
            c.drawCircle(-14f, -188f, 6f, p)
            c.drawCircle(14f, -188f, 6f, p)
            p.color = WHITE
            c.drawCircle(-12f, -190f, 2.2f, p)
            c.drawCircle(16f, -190f, 2.2f, p)
        }
        // kaşlar (iri yarı kızgın bakar)
        if (e.type == EnemyType.TOUGH || e.type == EnemyType.RUNNER) {
            stroke.strokeWidth = 5f
            c.drawLine(-25f, -205f, -7f, -198f, stroke)
            c.drawLine(25f, -205f, 7f, -198f, stroke)
        }
        // ağız
        stroke.strokeWidth = 4f
        if (dying || e.hitFlash > 0f) {
            p.color = tc(0xFF5D2A2A.toInt())
            c.drawCircle(0f, -166f, 7f, p)
        } else {
            rect.set(-11f, -180f, 11f, -163f)
            c.drawArc(rect, 20f, 140f, false, stroke)
        }
        // keskin nişancı gözlüğü
        if (e.type == EnemyType.SNIPER) {
            p.color = tc(0xFF263238.toInt())
            c.drawRect(-41f, -194f, 41f, -184f, p)
            p.color = tc(0xFF263238.toInt())
            c.drawCircle(-15f, -189f, 13f, p)
            c.drawCircle(15f, -189f, 13f, p)
            p.color = tc(0xFF80DEEA.toInt())
            c.drawCircle(-15f, -189f, 9f, p)
            c.drawCircle(15f, -189f, 9f, p)
            p.color = 0xAAFFFFFF.toInt()
            c.drawCircle(-18f, -192f, 3f, p)
            c.drawCircle(12f, -192f, 3f, p)
        }

        // atkı
        val scarf = mix(e.hat, WHITE, 0.15f)
        p.color = tc(scarf)
        c.drawRoundRect(-40f, -158f, 40f, -138f, 10f, 10f, p)
        c.drawRoundRect(14f, -148f, 32f, -106f, 6f, 6f, p)

        // bere
        p.color = tc(e.hat)
        rect.set(-43f, -248f, 43f, -162f)
        c.drawArc(rect, 180f, 180f, true, p)
        p.color = tc(mix(e.hat, BLACK, 0.2f))
        c.drawRoundRect(-45f, -214f, 45f, -198f, 8f, 8f, p)
        p.color = tc(WHITE)
        c.drawCircle(0f, -250f, 13f, p)

        if (dying) {
            p.color = 0xFFFFD54F.toInt()
            for (k in 0 until 3) {
                val a = g.time * 7f + k * 2.094f
                c.drawCircle(cos(a) * 46f, -262f + sin(a) * 10f, 7f, p)
            }
        }
        c.restore()
        flashAmt = 0f
        frozenTint = false
    }

    private fun drawSnowman(c: Canvas, e: Enemy) {
        val dying = e.state == EState.DYING
        val dt = if (dying) 1f - (e.timer / e.deathTime).coerceIn(0f, 1f) else 0f
        c.save()
        c.translate(e.x, e.y)
        c.scale(e.s, e.s)
        if (dying) c.scale(1f + dt * 0.4f, 1f - dt * 0.75f)
        flashAmt = if (e.hitFlash > 0f) (e.hitFlash / 0.22f).coerceIn(0f, 1f) * 0.6f else 0f
        frozenTint = g.freezeTimer > 0f && !dying

        p.color = 0x4484A6CC
        c.drawOval(-115f, -20f, 115f, 20f, p)

        // sopa kollar
        stroke.color = tc(0xFF5D4037.toInt())
        stroke.strokeWidth = 10f
        c.drawLine(-55f, -245f, -150f, -305f, stroke)
        c.drawLine(-118f, -285f, -125f, -325f, stroke)
        val aiming = e.state == EState.AIMING
        val k = if (aiming) easeOut(e.throwProgress()) else 0f
        val hx = 150f - 40f * k
        val hy = -300f - 90f * k
        c.drawLine(55f, -245f, hx, hy, stroke)
        c.drawLine(hx - 30f, hy + 18f, hx - 25f, hy - 22f, stroke)

        // gövde
        snowCircle(c, 0f, -95f, 95f)
        snowCircle(c, 0f, -235f, 68f)
        p.color = tc(0xFF263238.toInt())
        for (by in floatArrayOf(-262f, -235f, -208f)) c.drawCircle(0f, by, 8f, p)

        // atkı
        p.color = tc(0xFFD32F2F.toInt())
        c.drawRoundRect(-58f, -305f, 58f, -282f, 10f, 10f, p)
        c.drawRoundRect(20f, -292f, 44f, -230f, 8f, 8f, p)

        // kafa
        snowCircle(c, 0f, -345f, 52f)
        p.color = tc(0xFF263238.toInt())
        if (dying) {
            stroke.color = tc(0xFF263238.toInt()); stroke.strokeWidth = 6f
            for (ex in floatArrayOf(-18f, 18f)) {
                c.drawLine(ex - 7f, -363f, ex + 7f, -349f, stroke)
                c.drawLine(ex + 7f, -363f, ex - 7f, -349f, stroke)
            }
        } else {
            c.drawCircle(-18f, -356f, 8f, p)
            c.drawCircle(18f, -356f, 8f, p)
            stroke.color = tc(0xFF263238.toInt()); stroke.strokeWidth = 6f
            c.drawLine(-32f, -378f, -9f, -368f, stroke)
            c.drawLine(32f, -378f, 9f, -368f, stroke)
        }
        for (i in 0 until 5) {
            val a = PI.toFloat() * (0.2f + 0.15f * i)
            c.drawCircle(cos(a) * 26f, -330f + sin(a) * 6f - 4f, 4.5f, p)
        }
        path.reset()
        path.moveTo(-4f, -350f)
        path.lineTo(58f, -340f)
        path.lineTo(-4f, -334f)
        path.close()
        p.color = tc(0xFFFF8F00.toInt())
        c.drawPath(path, p)

        // silindir şapka
        p.color = tc(0xFF212121.toInt())
        c.drawRect(-40f, -462f, 40f, -390f, p)
        c.drawRoundRect(-64f, -398f, 64f, -384f, 6f, 6f, p)
        p.color = tc(0xFFC62828.toInt())
        c.drawRect(-40f, -412f, 40f, -398f, p)

        if (aiming) drawSnowball(c, hx, hy - 20f, 34f)
        c.restore()
        flashAmt = 0f
        frozenTint = false
    }

    private fun snowCircle(c: Canvas, x: Float, y: Float, r: Float) {
        p.color = tc(BALL_SHADE)
        c.drawCircle(x, y, r, p)
        p.color = tc(WHITE)
        c.drawCircle(x - r * 0.1f, y - r * 0.1f, r * 0.88f, p)
        stroke.color = tc(BALL_LINE)
        stroke.strokeWidth = 4f
        c.drawCircle(x, y, r, stroke)
    }

    private fun drawBossBar(c: Canvas, e: Enemy) {
        if (!e.alive) return
        val w = 240f * e.s
        val y = e.y - 500f * e.s
        val frac = (e.hp.toFloat() / e.maxHp).coerceIn(0f, 1f)
        p.color = 0xAA1F2A44.toInt()
        c.drawRoundRect(e.x - w / 2f - 6f, y - 16f, e.x + w / 2f + 6f, y + 16f, 14f, 14f, p)
        p.color = 0xFFE53935.toInt()
        c.drawRoundRect(e.x - w / 2f, y - 10f, e.x - w / 2f + w * frac, y + 10f, 10f, 10f, p)
    }

    private fun drawPlayer(c: Canvas) {
        val playing = g.mode == Game.Mode.PLAYING || g.mode == Game.Mode.PAUSED
        if (playing && g.invuln > 0f && ((g.invuln * 12f).toInt() % 2 == 0)) return
        val duck = if (g.mode == Game.Mode.MENU) 0f else g.duckAnim
        val px = if (g.mode == Game.Mode.MENU) g.W / 2f + sin(g.time * 0.8f) * 120f else g.px
        c.save()
        c.clipRect(0f, 0f, g.W, g.feetY + 40f)
        c.translate(px, g.feetY + duck * 200f)
        c.scale(1.1f, 1.1f)
        val coat = 0xFF2E9E5B.toInt()
        val dark = mix(coat, BLACK, 0.25f)

        p.color = 0xFF34446B.toInt()
        c.drawRoundRect(-32f, -66f, -6f, -4f, 8f, 8f, p)
        c.drawRoundRect(6f, -66f, 32f, -4f, 8f, 8f, p)
        p.color = 0xFF4E342E.toInt()
        c.drawRoundRect(-36f, -16f, -4f, 2f, 8f, 8f, p)
        c.drawRoundRect(4f, -16f, 36f, 2f, 8f, 8f, p)

        p.color = coat
        c.drawRoundRect(-50f, -162f, 50f, -54f, 26f, 26f, p)
        p.color = 0xFFFF8A65.toInt()
        c.drawRoundRect(-32f, -150f, 32f, -82f, 14f, 14f, p)
        p.color = 0xFFE64A19.toInt()
        c.drawRoundRect(-26f, -110f, 26f, -88f, 8f, 8f, p)
        stroke.color = dark
        stroke.strokeWidth = 8f
        c.drawLine(-22f, -158f, -24f, -140f, stroke)
        c.drawLine(22f, -158f, 24f, -140f, stroke)

        val throwT = (g.throwAnim / 0.25f).coerceIn(0f, 1f)
        drawArm(c, -44f, -146f, -22f, 62f, dark, false)
        val deg = if (throwT > 0f) 30f + 145f * throwT else 28f
        drawArm(c, 44f, -146f, deg, 62f, dark, playing && g.ammo > 0 && throwT <= 0f && duck < 0.5f)

        // atkı
        p.color = 0xFFFFCA28.toInt()
        c.drawRoundRect(-44f, -178f, 44f, -154f, 10f, 10f, p)
        c.drawRoundRect(-30f, -166f, -12f, -116f, 6f, 6f, p)

        // kafa (arkadan): kulaklar + saç
        p.color = SKIN
        c.drawCircle(-43f, -200f, 10f, p)
        c.drawCircle(43f, -200f, 10f, p)
        p.color = 0xFF6D4C41.toInt()
        c.drawCircle(0f, -202f, 43f, p)

        // bere
        p.color = 0xFFFF7043.toInt()
        rect.set(-46f, -262f, 46f, -170f)
        c.drawArc(rect, 180f, 180f, true, p)
        p.color = WHITE
        c.drawRoundRect(-48f, -226f, 48f, -208f, 8f, 8f, p)
        c.drawCircle(0f, -264f, 15f, p)
        c.restore()
    }

    private fun drawWall(c: Canvas) {
        val segW = g.W / Game.WALL_SEGS
        val base = g.feetY + 40f
        for (i in 0 until Game.WALL_SEGS) {
            val frac = g.wall[i].toFloat() / Game.WALL_MAX
            val top = base - (25f + 95f * frac)
            val l = i * segW + 3f
            val r = (i + 1) * segW - 3f
            p.color = 0x3384A6CC
            c.drawOval(l - 6f, base - 10f, r + 6f, base + 18f, p)
            p.color = FORT
            c.drawRoundRect(l, top, r, base + 4f, 22f, 22f, p)
            p.color = 0x66B9D3EA
            c.drawRoundRect(l, base - 26f, r, base + 4f, 16f, 16f, p)
            stroke.color = 0x99B9D3EA.toInt()
            stroke.strokeWidth = 4f
            if (base - top > 60f) {
                val my = (top + base) / 2f
                c.drawLine(l + 8f, my, r - 8f, my, stroke)
                c.drawLine(l + segW * 0.45f, my, l + segW * 0.45f, base - 6f, stroke)
                c.drawLine(l + segW * 0.25f, top + 12f, l + segW * 0.25f, my, stroke)
                c.drawLine(l + segW * 0.7f, top + 12f, l + segW * 0.7f, my, stroke)
            }
            if (g.wall[i] in 1 until Game.WALL_MAX) {
                stroke.color = 0xFF9FBEDC.toInt()
                stroke.strokeWidth = 3f
                val cx = (l + r) / 2f
                path.reset()
                path.moveTo(cx - 20f, top + 10f)
                path.lineTo(cx - 5f, top + 28f)
                path.lineTo(cx - 16f, top + 42f)
                path.lineTo(cx + 4f, top + 60f)
                c.drawPath(path, stroke)
            }
            p.color = WHITE
            c.drawRoundRect(l - 4f, top - 8f, r + 4f, top + 14f, 12f, 12f, p)
            if (g.wallFlash[i] > 0f) {
                p.color = withAlpha(0xFFFFFFFF.toInt(), g.wallFlash[i] / 0.2f * 0.8f)
                c.drawRoundRect(l, top - 8f, r, base + 4f, 22f, 22f, p)
            }
        }
    }

    private fun drawIndicator(c: Canvas, b: Ball) {
        val t = b.t
        val x = b.tx
        val y = g.feetY + 82f
        val rx = 34f + 36f * t
        val ry = 12f + 10f * t
        p.color = withAlpha(0xFFE53935.toInt(), 0.18f + 0.4f * t)
        c.drawOval(x - rx, y - ry, x + rx, y + ry, p)
        stroke.color = withAlpha(0xFFC62828.toInt(), 0.4f + 0.5f * t)
        stroke.strokeWidth = 4f
        c.drawOval(x - rx, y - ry, x + rx, y + ry, stroke)
    }

    private fun drawBall(c: Canvas, b: Ball) {
        val s = g.persp(b.gy())
        val r = b.r * s
        val x = b.gx()
        val y = b.cy()
        if (b.big && b.fromPlayer) {
            p.color = 0x33E53935
            c.drawCircle(x, y, r * 1.35f, p)
        }
        drawSnowball(c, x, y, r)
    }

    private fun drawPowerUp(c: Canvas, pu: PowerUp) {
        if (pu.life < 1.6f && ((pu.life * 8f).toInt() % 2 == 0)) return
        val bob = sin(pu.phase * 3f) * 8f
        c.save()
        c.translate(pu.x, pu.y + bob)
        c.scale(pu.s * 1.15f, pu.s * 1.15f)
        val pulse = 1f + 0.08f * sin(pu.phase * 6f)
        p.color = withAlpha(pu.type.color, 0.35f)
        c.drawCircle(0f, 0f, 64f * pulse, p)
        p.color = WHITE
        c.drawCircle(0f, 0f, 48f, p)
        stroke.color = pu.type.color
        stroke.strokeWidth = 8f
        c.drawCircle(0f, 0f, 48f, stroke)
        when (pu.type) {
            PowerType.COCOA -> {
                p.color = 0xFF8D5524.toInt()
                c.drawRoundRect(-22f, -14f, 16f, 26f, 8f, 8f, p)
                stroke.color = 0xFF8D5524.toInt(); stroke.strokeWidth = 7f
                rect.set(8f, -6f, 30f, 16f)
                c.drawArc(rect, -90f, 180f, false, stroke)
                p.color = 0xFF5D3A1A.toInt()
                c.drawOval(-20f, -18f, 14f, -8f, p)
                stroke.color = 0xFFB0BEC5.toInt(); stroke.strokeWidth = 4f
                c.drawLine(-10f, -24f, -6f, -36f, stroke)
                c.drawLine(4f, -24f, 8f, -36f, stroke)
            }
            PowerType.TRIPLE -> {
                drawSnowball(c, -18f, 10f, 14f)
                drawSnowball(c, 18f, 10f, 14f)
                drawSnowball(c, 0f, -16f, 14f)
            }
            PowerType.BIG -> {
                drawSnowball(c, 0f, 0f, 28f)
                outlined(c, "!", 0f, 14f, 40f, 0xFFE53935.toInt(), WHITE, 5f)
            }
            PowerType.FREEZE -> {
                stroke.color = 0xFF00ACC1.toInt(); stroke.strokeWidth = 6f
                for (k in 0 until 3) {
                    val a = k * PI.toFloat() / 3f
                    val dx = cos(a) * 30f; val dy = sin(a) * 30f
                    c.drawLine(-dx, -dy, dx, dy, stroke)
                    for (sg in floatArrayOf(-1f, 1f)) {
                        val ex = dx * sg * 0.6f; val ey = dy * sg * 0.6f
                        val pa = a + PI.toFloat() / 2f
                        c.drawLine(ex, ey, ex + cos(pa) * 8f + dx * sg * 0.25f, ey + sin(pa) * 8f + dy * sg * 0.25f, stroke)
                        c.drawLine(ex, ey, ex - cos(pa) * 8f + dx * sg * 0.25f, ey - sin(pa) * 8f + dy * sg * 0.25f, stroke)
                    }
                }
            }
            PowerType.REPAIR -> {
                p.color = 0xFFB3D4F0.toInt()
                c.drawRoundRect(-30f, -2f, -2f, 18f, 4f, 4f, p)
                c.drawRoundRect(2f, -2f, 30f, 18f, 4f, 4f, p)
                c.drawRoundRect(-16f, -24f, 16f, -6f, 4f, 4f, p)
                outlined(c, "+", 22f, -10f, 34f, 0xFF7CB342.toInt(), WHITE, 5f)
            }
        }
        outlined(c, pu.type.label, 0f, 92f, 30f, WHITE, pu.type.color, 6f)
        c.restore()
    }

    private fun drawFlakes(c: Canvas) {
        for (f in g.flakes) {
            p.color = 0xCCFFFFFF.toInt()
            c.drawCircle(f.x, f.y, f.r, p)
        }
    }

    // ================================================================ arayüz

    private fun drawHud(c: Canvas) {
        val W = g.W
        val top = g.safeTop

        if (g.freezeTimer > 0f) {
            p.color = withAlpha(0xFF7FD3FF.toInt(), 0.18f * min(1f, g.freezeTimer))
            c.drawRect(0f, 0f, W, g.H, p)
        }
        if (g.redFlash > 0f) {
            p.color = withAlpha(0xFFFF2A2A.toInt(), g.redFlash / 0.45f * 0.4f)
            c.drawRect(0f, 0f, W, g.H, p)
        }

        // skor
        outlined(c, "SKOR", 40f, 62f + top, 34f, 0xFFDDEEFF.toInt(), OUTLINE, 7f, Paint.Align.LEFT)
        outlined(c, g.score.toString(), 40f, 130f + top, 68f, WHITE, OUTLINE, 11f, Paint.Align.LEFT)
        // canlar
        for (i in 0 until Game.MAX_HP) {
            val hx = 66f + i * 68f
            val hy = 196f + top
            c.save()
            c.translate(hx, hy)
            c.scale(58f, 58f)
            p.color = if (i < g.hp) 0xFFE53935.toInt() else 0x55FFFFFF
            c.drawPath(heart, p)
            stroke.color = OUTLINE
            stroke.strokeWidth = 0.08f
            c.drawPath(heart, stroke)
            c.restore()
        }
        // dalga & kombo
        outlined(c, "DALGA ${g.wave}", W / 2f, 82f + top, 52f, WHITE, OUTLINE, 10f)
        val m = g.comboMult()
        if (m > 1) {
            outlined(c, "KOMBO x$m", W / 2f, 142f + top, 44f, 0xFFFFD54F.toInt(), 0xFF6D4C00.toInt(), 8f)
        }
        // duraklat
        p.color = 0x881F4E79.toInt()
        c.drawCircle(g.pauseCx, g.pauseCy, g.pauseR, p)
        p.color = WHITE
        c.drawRoundRect(g.pauseCx - 18f, g.pauseCy - 20f, g.pauseCx - 6f, g.pauseCy + 20f, 4f, 4f, p)
        c.drawRoundRect(g.pauseCx + 6f, g.pauseCy - 20f, g.pauseCx + 18f, g.pauseCy + 20f, 4f, 4f, p)

        // aktif güçler
        var chipY = 280f + top
        fun chip(label: String, secs: Float, color: Int) {
            p.color = withAlpha(color, 0.85f)
            c.drawRoundRect(30f, chipY - 34f, 300f, chipY + 14f, 24f, 24f, p)
            outlined(c, "$label ${secs.toInt() + 1}s", 165f, chipY + 2f, 32f, WHITE, mix(color, BLACK, 0.4f), 5f)
            chipY += 60f
        }
        if (g.tripleTimer > 0f) chip(PowerType.TRIPLE.label, g.tripleTimer, PowerType.TRIPLE.color)
        if (g.bigTimer > 0f) chip(PowerType.BIG.label, g.bigTimer, PowerType.BIG.color)
        if (g.freezeTimer > 0f) chip(PowerType.FREEZE.label, g.freezeTimer, PowerType.FREEZE.color)

        // kartopu stoğu
        val ay = g.duckCy + 20f
        outlined(c, "KARTOPU", 40f, ay - 44f, 30f, WHITE, OUTLINE, 6f, Paint.Align.LEFT)
        for (i in 0 until Game.MAX_AMMO) {
            val ax = 64f + i * 60f
            if (i < g.ammo) {
                drawSnowball(c, ax, ay, 24f)
            } else {
                p.color = 0x441F4E79
                c.drawCircle(ax, ay, 24f, p)
                if (i == g.ammo) {
                    p.color = 0xCCFFFFFF.toInt()
                    rect.set(ax - 22f, ay - 22f, ax + 22f, ay + 22f)
                    c.drawArc(rect, -90f, 360f * (g.reload / 0.42f).coerceIn(0f, 1f), true, p)
                }
            }
        }
        outlined(c, "◀ SÜRÜKLE ▶", 64f + 5 * 30f, ay + 74f, 28f, 0xCCFFFFFF.toInt(), 0x991F4E79.toInt(), 5f)

        // eğil tuşu
        val down = g.isDucking()
        p.color = if (down) 0xEE1565C0.toInt() else 0xBB2C7BD6.toInt()
        c.drawCircle(g.duckCx, g.duckCy, g.duckR * (if (down) 0.94f else 1f), p)
        stroke.color = 0xCCFFFFFF.toInt()
        stroke.strokeWidth = 7f
        c.drawCircle(g.duckCx, g.duckCy, g.duckR * (if (down) 0.94f else 1f), stroke)
        outlined(c, "EĞİL", g.duckCx, g.duckCy + 6f, 52f, WHITE, OUTLINE, 8f)
        outlined(c, "kar yap", g.duckCx, g.duckCy + 50f, 30f, 0xFFDDEEFF.toInt(), OUTLINE, 5f)

        // ilk dalga ipuçları
        if (g.wave == 1 && g.playTime < 11f && g.bannerTimer <= 0f) {
            val a = min(1f, (11f - g.playTime) / 1.5f)
            val y0 = g.H * 0.58f
            outlined(c, "Düşmana DOKUN → kartopu at", W / 2f, y0, 44f, withAlpha(WHITE, a), withAlpha(OUTLINE, a), 8f)
            outlined(c, "Altta SÜRÜKLE → hareket et", W / 2f, y0 + 62f, 44f, withAlpha(WHITE, a), withAlpha(OUTLINE, a), 8f)
            outlined(c, "EĞİL → saklan ve kar yap", W / 2f, y0 + 124f, 44f, withAlpha(WHITE, a), withAlpha(OUTLINE, a), 8f)
        }

        // dalga başlığı
        if (g.bannerTimer > 0f) {
            val t = 2.2f - g.bannerTimer
            val k = easeOut(min(1f, t * 3.5f))
            val a = min(1f, g.bannerTimer / 0.4f)
            val y = g.H * 0.36f
            c.save()
            c.scale(k, k, W / 2f, y)
            outlined(c, g.bannerText, W / 2f, y, 120f, withAlpha(WHITE, a), withAlpha(OUTLINE, a), 18f)
            outlined(c, g.bannerSub, W / 2f, y + 84f, 50f, withAlpha(0xFFFFE082.toInt(), a), withAlpha(OUTLINE, a), 9f)
            c.restore()
        }
    }

    private fun dim(c: Canvas, a: Int = 0x88) {
        p.color = (a shl 24) or 0x0A1A30
        c.drawRect(0f, 0f, g.W, g.H, p)
    }

    private fun panel(c: Canvas, t: Float, b: Float) {
        p.color = 0x33000000
        c.drawRoundRect(84f, t + 14f, g.W - 84f, b + 14f, 50f, 50f, p)
        p.color = 0xF2FFFFFF.toInt()
        c.drawRoundRect(80f, t, g.W - 80f, b, 50f, 50f, p)
        stroke.color = 0xFF2C7BD6.toInt()
        stroke.strokeWidth = 10f
        c.drawRoundRect(80f, t, g.W - 80f, b, 50f, 50f, stroke)
    }

    private fun drawMenu(c: Canvas) {
        val W = g.W
        val H = g.H
        val ty = H * 0.13f + g.safeTop
        c.save()
        c.rotate(sin(g.time * 1.4f) * 2f, W / 2f, ty)
        outlined(c, "KARTOPU", W / 2f, ty, 160f, WHITE, 0xFF1F5FA8.toInt(), 26f)
        outlined(c, "SALDIRISI", W / 2f, ty + 150f, 132f, 0xFFFFE082.toInt(), 0xFF1F5FA8.toInt(), 24f)
        c.restore()
        // dekoratif uçan kartopu
        val bx = W * 0.15f + ((g.time * 0.35f) % 1f) * W * 0.7f
        val by = ty + 230f - sin(((g.time * 0.35f) % 1f) * PI.toFloat()) * 60f
        drawSnowball(c, bx, by, 22f)

        if (g.showHelp) {
            drawHelp(c)
            return
        }
        val pt = H * 0.48f
        panel(c, pt, g.btnSound.cy + 110f)
        outlined(c, "EN YÜKSEK SKOR", W / 2f, pt + 62f, 40f, 0xFF2C7BD6.toInt(), WHITE, 4f)
        outlined(c, g.best.toString(), W / 2f, pt + 130f, 66f, 0xFFFFB300.toInt(), OUTLINE, 10f)
        drawButton(c, g.btnPlay)
        drawButton(c, g.btnHelp)
        drawButton(c, g.btnSound)
    }

    private fun drawHelp(c: Canvas) {
        val H = g.H
        dim(c, 0x66)
        val top = H * 0.08f + g.safeTop
        panel(c, top, g.btnHelpOk.cy + 110f)
        outlined(c, "NASIL OYNANIR?", g.W / 2f, top + 100f, 72f, 0xFF2C7BD6.toInt(), WHITE, 6f)
        val lines = arrayOf(
            "• Düşmana DOKUN: kartopu fırlat.",
            "• Alt bölgede SÜRÜKLE: hareket et.",
            "• EĞİL tuşunu basılı tut: duvarın",
            "   arkasına saklan, kartopu yap.",
            "• Kırmızı halkalar: düşman topunun",
            "   düşeceği yer. Kaç ya da eğil!",
            "• Duvarın her darbede biraz erir.",
            "• Güç toplarını vurarak al:",
            "   KAKAO +1 can, ÜÇLÜ 3'lü atış,",
            "   DEV TOP alan hasarı, BUZ dondurur,",
            "   TAMİR duvarı onarır.",
            "• Üst üste isabet = KOMBO puanı!",
            "• Her 5. dalgada DEV KARDAN ADAM!"
        )
        val startY = top + 190f
        val step = min(64f, (g.btnHelpOk.cy - 110f - startY) / lines.size)
        for ((i, l) in lines.withIndex()) {
            text.textSize = min(40f, step * 0.68f)
            text.textAlign = Paint.Align.LEFT
            text.color = 0xFF1F3A5A.toInt()
            c.drawText(l, 120f, startY + i * step, text)
        }
        text.textAlign = Paint.Align.CENTER
        drawButton(c, g.btnHelpOk)
    }

    private fun drawPause(c: Canvas) {
        dim(c)
        outlined(c, "DURAKLATILDI", g.W / 2f, g.H * 0.36f, 96f, WHITE, OUTLINE, 14f)
        drawButton(c, g.btnResume)
        drawButton(c, g.btnRestart)
        drawButton(c, g.btnMenu)
    }

    private fun drawGameOver(c: Canvas) {
        dim(c)
        val W = g.W
        val top = g.H * 0.18f + g.safeTop
        panel(c, top, g.btnOverMenu.cy + 110f)
        outlined(c, "OYUN BİTTİ", W / 2f, top + 125f, 104f, 0xFFE53935.toInt(), WHITE, 8f)
        outlined(c, "SKOR", W / 2f, top + 215f, 42f, 0xFF2C7BD6.toInt(), WHITE, 4f)
        outlined(c, g.score.toString(), W / 2f, top + 325f, 120f, 0xFFFFB300.toInt(), OUTLINE, 14f)
        outlined(c, "Dalga: ${g.wave}    Devrilen: ${g.kills}", W / 2f, top + 405f, 42f, 0xFF1F3A5A.toInt(), WHITE, 4f)
        outlined(c, "En Yüksek: ${g.best}", W / 2f, top + 470f, 42f, 0xFF1F3A5A.toInt(), WHITE, 4f)
        if (g.newRecord) {
            val k = 1f + 0.08f * sin(g.time * 8f)
            c.save()
            c.scale(k, k, W / 2f, top + 550f)
            outlined(c, "YENİ REKOR!", W / 2f, top + 555f, 64f, 0xFFFFD54F.toInt(), 0xFFE65100.toInt(), 10f)
            c.restore()
        }
        if (g.gameOverAge() > 0.6f) {
            drawButton(c, g.btnAgain)
            drawButton(c, g.btnOverMenu)
        }
    }

    private fun drawButton(c: Canvas, b: UiButton) {
        val l = b.cx - b.w / 2f
        val t = b.cy - b.h / 2f
        val r = b.cx + b.w / 2f
        val bt = b.cy + b.h / 2f
        val off = if (b.pressed) 8f else 0f
        val rad = b.h * 0.32f
        p.color = mix(b.color, BLACK, 0.35f)
        c.drawRoundRect(l, t + 10f, r, bt + 10f, rad, rad, p)
        p.color = if (b.pressed) mix(b.color, BLACK, 0.1f) else b.color
        c.drawRoundRect(l, t + off, r, bt + off, rad, rad, p)
        p.color = 0x33FFFFFF
        c.drawRoundRect(l + 10f, t + 8f + off, r - 10f, t + b.h * 0.46f + off, rad * 0.8f, rad * 0.8f, p)
        outlined(c, b.label, b.cx, b.cy + 19f + off, 54f, WHITE, mix(b.color, BLACK, 0.5f), 8f)
    }

    // ================================================================ yardımcılar

    private fun outlined(
        c: Canvas, s: String, x: Float, y: Float, size: Float,
        fill: Int, outline: Int, sw: Float, align: Paint.Align = Paint.Align.CENTER
    ) {
        textStroke.textSize = size
        textStroke.textAlign = align
        textStroke.strokeWidth = sw
        textStroke.color = outline
        c.drawText(s, x, y, textStroke)
        text.textSize = size
        text.textAlign = align
        text.color = fill
        c.drawText(s, x, y, text)
    }

    /** Vurulma parlaması ve buz etkisi için renk tonlaması. */
    private fun tc(color: Int): Int {
        var col = color
        if (frozenTint) col = mix(col, ICE, 0.45f)
        if (flashAmt > 0f) col = mix(col, WHITE, flashAmt)
        return col
    }

    private fun mix(a: Int, b: Int, t: Float): Int {
        val aa = (a ushr 24) and 0xFF; val ar = (a shr 16) and 0xFF; val ag = (a shr 8) and 0xFF; val ab = a and 0xFF
        val ba = (b ushr 24) and 0xFF; val br = (b shr 16) and 0xFF; val bg = (b shr 8) and 0xFF; val bb = b and 0xFF
        val oa = aa + ((ba - aa) * t).toInt()
        val or = ar + ((br - ar) * t).toInt()
        val og = ag + ((bg - ag) * t).toInt()
        val ob = ab + ((bb - ab) * t).toInt()
        return (oa shl 24) or (or shl 16) or (og shl 8) or ob
    }

    private fun withAlpha(color: Int, a: Float): Int {
        val base = (color ushr 24) and 0xFF
        val na = (base * a.coerceIn(0f, 1f)).toInt()
        return (na shl 24) or (color and 0x00FFFFFF)
    }

    private fun easeOut(t: Float): Float = 1f - (1f - t) * (1f - t)
}
