package com.kartopu.saldirisi

import kotlin.math.PI
import kotlin.math.sin

enum class EnemyType(val baseHp: Int, val score: Int, val size: Float) {
    KID(1, 100, 1f),
    TOUGH(2, 200, 1.15f),
    SNIPER(1, 250, 0.95f),
    RUNNER(1, 150, 0.95f),
    BOSS(14, 1500, 1f)
}

enum class EState { HIDDEN, RISING, AIMING, RECOVER, DUCKING, RUNNING, DYING }

/** Düşmanların arkasına saklandığı kar siperi. */
class Fort(val x: Float, val y: Float, val s: Float, val back: Boolean) {
    val w = 250f * s
    val h = 115f * s
    val slots = arrayOfNulls<Enemy>(2)
    var flash = 0f

    fun slotX(i: Int) = x + (if (i == 0) -0.23f else 0.23f) * w
    fun contains(px: Float, py: Float) =
        px >= x - w / 2f && px <= x + w / 2f && py >= y - h - 8f * s && py <= y + 10f * s
}

class Enemy(val type: EnemyType) {
    var x = 0f
    var y = 0f
    var s = 1f
    var hp = type.baseHp
    var maxHp = type.baseHp
    var state = EState.HIDDEN
    var timer = 0f
    var windup = 0.7f
    var exposure = 0f
    var hitFlash = 0f
    var fortIdx = -1
    var slot = -1
    var homeX = 0f
    var vx = 0f
    var throwX = 0f
    var hasThrown = false
    var attackTimer = 0f
    var spinDir = 1f
    var deathTime = 0.7f
    var coat = 0xFFE53935.toInt()
    var hat = 0xFF1E88E5.toInt()
    var remove = false

    val alive get() = state != EState.DYING
    val total get() = s * type.size

    fun hideDepth() = 175f * total
    fun offsetY() = (1f - exposure) * hideDepth()
    fun hitX() = x
    fun hitY(): Float =
        if (type == EnemyType.BOSS) y - 230f * s else y - offsetY() - 150f * total

    fun hitR(): Float = if (type == EnemyType.BOSS) 150f * s else 72f * total

    fun hittable() = state != EState.DYING &&
        (type == EnemyType.BOSS || type == EnemyType.RUNNER || exposure > 0.45f)

    fun throwProgress(): Float =
        if (state == EState.AIMING) (1f - timer / windup).coerceIn(0f, 1f) else 0f
}

/** Birlikte atılan toplar (üçlü atış) için ortak kayıt: hiçbiri isabet etmezse kombo sıfırlanır. */
class Volley(var remaining: Int) {
    var hits = 0
}

class Ball(
    val fromPlayer: Boolean,
    val sx: Float, val sy: Float,
    val tx: Float, val ty: Float,
    val dur: Float, val arc: Float, val r: Float,
    val big: Boolean = false,
    val volley: Volley? = null
) {
    var t = 0f
    fun gx() = sx + (tx - sx) * t
    fun gy() = sy + (ty - sy) * t
    fun cy() = gy() - arc * sin(PI.toFloat() * t)
}

class Particle(
    var x: Float, var y: Float,
    var vx: Float, var vy: Float,
    var r: Float, var life: Float,
    val color: Int, val gravity: Float = 1300f
) {
    val maxLife = life
}

class FloatText(
    val text: String, var x: Float, var y: Float,
    val color: Int, val size: Float, var life: Float = 1.2f
) {
    val maxLife = life
}

enum class PowerType(val label: String, val color: Int) {
    COCOA("KAKAO", 0xFF8D5524.toInt()),
    TRIPLE("ÜÇLÜ", 0xFF1E88E5.toInt()),
    BIG("DEV TOP", 0xFFE53935.toInt()),
    FREEZE("BUZ", 0xFF00ACC1.toInt()),
    REPAIR("TAMİR", 0xFF7CB342.toInt())
}

class PowerUp(val type: PowerType, val x: Float, var y: Float, val s: Float) {
    var life = 6.5f
    var phase = 0f
}

class Flake(var x: Float, var y: Float, val r: Float, val speed: Float, val phase: Float)

class UiButton(
    var label: String,
    val cx: Float, val cy: Float,
    val w: Float, val h: Float,
    val color: Int
) {
    var pressed = false
    fun contains(px: Float, py: Float) =
        px >= cx - w / 2f && px <= cx + w / 2f && py >= cy - h / 2f && py <= cy + h / 2f
}
