package com.kartopu.saldirisi

import android.content.Context
import android.graphics.Canvas
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import java.util.concurrent.ConcurrentLinkedQueue
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min

class InputEvent(val kind: Int, val id: Int, val x: Float, val y: Float)

/**
 * Oyun durumu ve tüm mantık. Yalnızca oyun iş parçacığından (update/draw) değiştirilir;
 * arayüz iş parçacığı olayları [post] ile kuyruğa ekler.
 */
class Game(private val context: Context) {
    companion object {
        const val EV_DOWN = 0
        const val EV_MOVE = 1
        const val EV_UP = 2
        const val EV_CANCEL = 3
        const val EV_BACK = 4
        const val EV_RESIZE = 5
        const val EV_APP_PAUSE = 6
        const val EV_INSETS = 7
        const val WALL_SEGS = 6
        const val WALL_MAX = 3
        const val MAX_HP = 5
        const val MAX_AMMO = 6
    }

    enum class Mode { MENU, PLAYING, PAUSED, GAME_OVER }

    // --------------------------------------------------------- ekran / yerleşim
    val W = 1080f
    var H = 1920f
    var scale = 1f
    var viewW = 0
    var viewH = 0
    var safeTop = 0f
    var safeBottom = 0f
    private var insetTopPx = 0f
    private var insetBottomPx = 0f
    var horizonY = 0f
    var feetY = 0f
    var controlTop = 0f
    val forts = ArrayList<Fort>()
    var duckCx = 0f
    var duckCy = 0f
    val duckR = 125f
    var pauseCx = 0f
    var pauseCy = 0f
    val pauseR = 50f

    var mode = Mode.MENU
    var showHelp = false
    val rnd = java.util.Random()
    fun rf(a: Float, b: Float) = a + rnd.nextFloat() * (b - a)

    // ------------------------------------------------------------------ oyuncu
    var px = W / 2f
    var targetX = W / 2f
    private var lastPx = px
    var pvx = 0f
    var hp = MAX_HP
    var ammo = MAX_AMMO
    var reload = 0f
    var duckHeld = false
    var duckAnim = 0f
    var popTimer = 0f
    var throwCooldown = 0f
    var throwAnim = 0f
    var invuln = 0f
    var tripleTimer = 0f
    var bigTimer = 0f
    var freezeTimer = 0f
    val wall = IntArray(WALL_SEGS) { WALL_MAX }
    val wallFlash = FloatArray(WALL_SEGS)
    private var noAmmoMsg = 0f

    // -------------------------------------------------------------------- akış
    var score = 0
    var best = 0
    var wave = 0
    var hitsInRow = 0
    var kills = 0
    var waveActive = false
    var nextWaveTimer = 0f
    var bannerTimer = 0f
    var bannerText = ""
    var bannerSub = ""
    private val queue = ArrayList<EnemyType>()
    private var spawnTimer = 0f
    var gameOverTimer = -1f
    var newRecord = false
    var shake = 0f
    var redFlash = 0f
    var time = 0f
    var playTime = 0f
    var bossRef: Enemy? = null

    val enemies = ArrayList<Enemy>()
    val balls = ArrayList<Ball>()
    val particles = ArrayList<Particle>()
    val texts = ArrayList<FloatText>()
    val powerUps = ArrayList<PowerUp>()
    val flakes = ArrayList<Flake>()
    val menuKids = ArrayList<Enemy>()

    // ---------------------------------------------------------------- butonlar
    var btnPlay = UiButton("OYNA", 0f, 0f, 1f, 1f, 0)
    var btnHelp = btnPlay
    var btnSound = btnPlay
    var btnHelpOk = btnPlay
    var btnResume = btnPlay
    var btnRestart = btnPlay
    var btnMenu = btnPlay
    var btnAgain = btnPlay
    var btnOverMenu = btnPlay

    private val prefs = context.getSharedPreferences("kartopu", Context.MODE_PRIVATE)
    val sound = SoundFx(context)
    var soundOn = true
    private val vibrator: Vibrator? = try {
        if (Build.VERSION.SDK_INT >= 31) {
            (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
    } catch (e: Exception) {
        null
    }

    private val renderer = Renderer(this)
    private val events = ConcurrentLinkedQueue<InputEvent>()
    private var movePointer = -1
    private var moveLastX = 0f
    private var duckPointer = -1

    /** Ana menüde geri tuşuna basılınca çağrılır (oyun iş parçacığından). */
    var onExit: (() -> Unit)? = null

    init {
        best = prefs.getInt("best", 0)
        soundOn = prefs.getBoolean("sound", true)
        sound.enabled = soundOn
        layout()
    }

    fun post(kind: Int, id: Int, x: Float, y: Float) {
        events.add(InputEvent(kind, id, x, y))
    }

    fun release() = sound.release()

    // ================================================================ yerleşim

    private fun layout() {
        safeTop = insetTopPx / scale
        safeBottom = insetBottomPx / scale
        horizonY = H * 0.25f
        feetY = H - 400f - safeBottom
        controlTop = feetY - 270f
        val span = feetY - horizonY
        val backY = horizonY + span * 0.22f
        val frontY = horizonY + span * 0.45f
        forts.clear()
        forts.add(Fort(W * 0.30f, backY, persp(backY), true))
        forts.add(Fort(W * 0.70f, backY, persp(backY), true))
        forts.add(Fort(W * 0.17f, frontY, persp(frontY), false))
        forts.add(Fort(W * 0.50f, frontY, persp(frontY), false))
        forts.add(Fort(W * 0.83f, frontY, persp(frontY), false))

        // mevcut düşmanları yeni siperlere bağla
        for (e in enemies) {
            if (e.fortIdx >= 0) {
                val f = forts[e.fortIdx]
                f.slots[e.slot] = e
                e.s = f.s
                e.y = f.y - 6f * f.s
                e.homeX = f.slotX(e.slot)
                e.x = e.homeX
            } else {
                e.y = midY()
                e.s = persp(e.y)
            }
        }

        duckCx = W - 170f
        duckCy = H - 180f - safeBottom
        pauseCx = W - 80f
        pauseCy = 85f + safeTop

        val bw = 620f
        val bh = 140f
        btnPlay = UiButton("OYNA", W / 2f, H * 0.60f, bw, bh + 20f, 0xFF2E9E5B.toInt())
        btnHelp = UiButton("NASIL OYNANIR?", W / 2f, H * 0.60f + 190f, bw, bh, 0xFF2C7BD6.toInt())
        btnSound = UiButton(soundLabel(), W / 2f, H * 0.60f + 360f, bw, bh, 0xFF8E5CC2.toInt())
        btnHelpOk = UiButton("TAMAM", W / 2f, H * 0.86f, 460f, bh, 0xFF2E9E5B.toInt())
        btnResume = UiButton("DEVAM ET", W / 2f, H * 0.50f, bw, bh, 0xFF2E9E5B.toInt())
        btnRestart = UiButton("YENİDEN BAŞLA", W / 2f, H * 0.50f + 180f, bw, bh, 0xFF2C7BD6.toInt())
        btnMenu = UiButton("ANA MENÜ", W / 2f, H * 0.50f + 360f, bw, bh, 0xFFD84343.toInt())
        btnAgain = UiButton("TEKRAR OYNA", W / 2f, H * 0.66f, bw, bh, 0xFF2E9E5B.toInt())
        btnOverMenu = UiButton("ANA MENÜ", W / 2f, H * 0.66f + 180f, bw, bh, 0xFF2C7BD6.toInt())

        if (flakes.isEmpty()) {
            repeat(90) {
                flakes.add(Flake(rf(0f, W), rf(0f, H), rf(2f, 6.5f), rf(40f, 130f), rf(0f, 6.28f)))
            }
        }
        buildMenuKids()
    }

    private fun buildMenuKids() {
        menuKids.clear()
        val coats = intArrayOf(0xFFE53935.toInt(), 0xFF1E88E5.toInt(), 0xFFFB8C00.toInt(), 0xFF8E24AA.toInt())
        for ((i, f) in forts.withIndex()) {
            if (i == 3) continue
            val e = Enemy(EnemyType.KID)
            e.fortIdx = i; e.slot = i % 2
            e.s = f.s; e.y = f.y - 6f * f.s; e.x = f.slotX(e.slot)
            e.coat = coats[i % coats.size]
            e.hat = coats[(i + 2) % coats.size]
            menuKids.add(e)
        }
    }

    fun midY() = horizonY + (feetY - horizonY) * 0.335f

    fun persp(y: Float): Float {
        val t = ((y - horizonY) / (feetY - horizonY)).coerceIn(0f, 1.2f)
        return 0.42f + 0.68f * t
    }

    private fun soundLabel() = if (soundOn) "SES: AÇIK" else "SES: KAPALI"

    // ================================================================ oyun akışı

    private fun startGame() {
        enemies.clear(); balls.clear(); particles.clear(); texts.clear(); powerUps.clear()
        for (f in forts) { f.slots[0] = null; f.slots[1] = null }
        queue.clear()
        px = W / 2f; targetX = px; lastPx = px
        hp = MAX_HP; ammo = MAX_AMMO; reload = 0f
        duckHeld = false; duckPointer = -1; movePointer = -1
        duckAnim = 0f; popTimer = 0f; throwCooldown = 0f; throwAnim = 0f; invuln = 0f
        tripleTimer = 0f; bigTimer = 0f; freezeTimer = 0f
        for (i in 0 until WALL_SEGS) { wall[i] = WALL_MAX; wallFlash[i] = 0f }
        score = 0; wave = 0; hitsInRow = 0; kills = 0
        gameOverTimer = -1f; newRecord = false; shake = 0f; redFlash = 0f; playTime = 0f
        bossRef = null
        mode = Mode.PLAYING
        startWave(1)
    }

    private fun startWave(n: Int) {
        wave = n
        queue.clear()
        queue.addAll(buildWave(n))
        waveActive = true
        spawnTimer = 1.4f
        bannerTimer = 2.2f
        if (n % 5 == 0) {
            bannerText = "DALGA $n"
            bannerSub = "DEV KARDAN ADAM GELİYOR!"
        } else {
            bannerText = "DALGA $n"
            bannerSub = when (n) {
                1 -> "Isınma turu!"
                2 -> "Koşucular geliyor!"
                3 -> "İri yarılar sahada!"
                4 -> "Keskin nişancılara dikkat!"
                else -> "Kar fırtınası sertleşiyor!"
            }
        }
        sound.play(SoundFx.WAVE, 0.8f)
    }

    private fun buildWave(n: Int): List<EnemyType> {
        val list = ArrayList<EnemyType>()
        if (n % 5 == 0) {
            list.add(EnemyType.BOSS)
            val extra = 3 + n / 5
            repeat(extra) { list.add(if (rnd.nextFloat() < 0.3f) EnemyType.TOUGH else EnemyType.KID) }
            return list
        }
        val count = min(18, 4 + (n * 1.6f).toInt())
        repeat(count) {
            val r = rnd.nextFloat()
            val t = when {
                n >= 3 && r < 0.18f -> EnemyType.TOUGH
                n >= 4 && r < 0.33f -> EnemyType.SNIPER
                n >= 2 && r < 0.50f -> EnemyType.RUNNER
                else -> EnemyType.KID
            }
            list.add(t)
        }
        return list
    }

    private fun maxActive() = min(7, 3 + wave / 2)

    private fun difficulty() = max(0.45f, 1f - 0.055f * (wave - 1))

    private fun hideTime() = rf(0.8f, 2.6f) * difficulty()

    private fun enemyFlight() = max(0.7f, 1.3f - 0.04f * (wave - 1))

    private fun trySpawn() {
        val type = queue.firstOrNull() ?: return
        val e = Enemy(type)
        when (type) {
            EnemyType.RUNNER -> {
                val fromLeft = rnd.nextBoolean()
                e.y = midY() + rf(-20f, 20f)
                e.s = persp(e.y)
                e.x = if (fromLeft) -120f else W + 120f
                e.vx = (if (fromLeft) 1f else -1f) * rf(300f, 380f) * (1.4f - difficulty() * 0.4f)
                e.throwX = rf(W * 0.25f, W * 0.75f)
                e.state = EState.RUNNING
                e.exposure = 1f
                e.coat = 0xFFFDD835.toInt()
                e.hat = 0xFF43A047.toInt()
                e.windup = 0.45f
            }
            EnemyType.BOSS -> {
                if (bossRef != null) return
                e.y = midY() + 10f
                e.s = persp(e.y)
                e.x = -200f
                e.vx = 170f
                e.hp = 14 + 6 * (wave / 5 - 1)
                e.maxHp = e.hp
                e.state = EState.RUNNING
                e.exposure = 1f
                e.attackTimer = 2.5f
                e.windup = 0.8f
                e.deathTime = 1.6f
                bossRef = e
                shake = max(shake, 10f)
            }
            else -> {
                var count = 0
                for (f in forts) for (si in 0..1) if (f.slots[si] == null) count++
                if (count == 0) { spawnTimer = 0.4f; return }
                var pick = rnd.nextInt(count)
                loop@ for ((fi, f) in forts.withIndex()) for (si in 0..1) {
                    if (f.slots[si] == null) {
                        if (pick == 0) {
                            e.fortIdx = fi; e.slot = si; f.slots[si] = e
                            break@loop
                        }
                        pick--
                    }
                }
                val f = forts[e.fortIdx]
                e.s = f.s
                e.y = f.y - 6f * f.s
                e.homeX = f.slotX(e.slot)
                e.x = e.homeX
                e.state = EState.HIDDEN
                e.timer = rf(0.3f, 1.1f)
                e.windup = when (type) {
                    EnemyType.SNIPER -> 0.5f
                    EnemyType.TOUGH -> 0.8f
                    else -> 0.7f
                } * (0.75f + 0.25f * difficulty())
                val coats = intArrayOf(
                    0xFFE53935.toInt(), 0xFF1E88E5.toInt(), 0xFFFB8C00.toInt(),
                    0xFF43A047.toInt(), 0xFFD81B60.toInt(), 0xFF00897B.toInt()
                )
                e.coat = when (type) {
                    EnemyType.TOUGH -> 0xFF8E1B1B.toInt()
                    EnemyType.SNIPER -> 0xFF4527A0.toInt()
                    else -> coats[rnd.nextInt(coats.size)]
                }
                e.hat = when (type) {
                    EnemyType.TOUGH -> 0xFF263238.toInt()
                    EnemyType.SNIPER -> 0xFF212121.toInt()
                    else -> coats[rnd.nextInt(coats.size)]
                }
            }
        }
        queue.removeAt(0)
        enemies.add(e)
        spawnTimer = rf(0.5f, 1.3f) * max(0.5f, difficulty())
    }

    // ================================================================== update

    fun update(dt: Float) {
        processInput()
        time += dt
        updateFlakes(dt)
        when (mode) {
            Mode.MENU -> {
                for ((i, k) in menuKids.withIndex()) {
                    val v = kotlin.math.sin(time * 1.3f + i * 1.7f)
                    k.exposure = (0.35f + 0.65f * v).coerceIn(0f, 1f)
                }
                updateParticles(dt)
            }
            Mode.PLAYING -> updatePlaying(dt)
            Mode.PAUSED -> {}
            Mode.GAME_OVER -> {
                updateParticles(dt)
                updateTexts(dt)
            }
        }
    }

    private fun updateFlakes(dt: Float) {
        for (f in flakes) {
            f.y += f.speed * dt
            f.x += kotlin.math.sin(time * 1.2f + f.phase) * 25f * dt
            if (f.y > H + 10f) { f.y = -10f; f.x = rf(0f, W) }
            if (f.x < -10f) f.x = W + 10f
            if (f.x > W + 10f) f.x = -10f
        }
    }

    private fun updatePlaying(dt: Float) {
        playTime += dt
        val dying = gameOverTimer >= 0f

        // ---- oyuncu
        if (!dying) {
            val speed = if (isDucking()) 900f else 1600f
            val d = (targetX - px).coerceIn(-speed * dt, speed * dt)
            px = (px + d).coerceIn(70f, W - 70f)
        }
        pvx = pvx * 0.8f + ((px - lastPx) / max(dt, 0.001f)) * 0.2f
        lastPx = px
        if (popTimer > 0f) popTimer -= dt
        val dGoal = if (isDucking()) 1f else 0f
        duckAnim += ((dGoal - duckAnim) * min(1f, dt * 14f))
        if (throwCooldown > 0f) throwCooldown -= dt
        if (throwAnim > 0f) throwAnim -= dt
        if (invuln > 0f) invuln -= dt
        if (noAmmoMsg > 0f) noAmmoMsg -= dt
        if (tripleTimer > 0f) tripleTimer -= dt
        if (bigTimer > 0f) bigTimer -= dt
        if (freezeTimer > 0f) freezeTimer -= dt
        for (i in 0 until WALL_SEGS) if (wallFlash[i] > 0f) wallFlash[i] -= dt

        // ---- kartopu yapma: eğilince hızlı, ayaktayken yavaş
        if (ammo < MAX_AMMO) {
            reload += dt * (if (isDucking()) 1f else 0.28f)
            if (reload >= 0.42f) {
                reload = 0f
                ammo++
                if (isDucking()) sound.play(SoundFx.CLICK, 0.25f, 1.4f)
            }
        } else reload = 0f

        // ---- dalga ve doğma
        if (waveActive && !dying) {
            spawnTimer -= dt
            if (queue.isNotEmpty() && spawnTimer <= 0f && enemies.count { it.alive } < maxActive()) {
                trySpawn()
            }
            if (queue.isEmpty() && enemies.isEmpty()) waveCleared()
        } else if (!waveActive && !dying) {
            nextWaveTimer -= dt
            if (nextWaveTimer <= 0f) startWave(wave + 1)
        }
        if (bannerTimer > 0f) bannerTimer -= dt

        // ---- düşmanlar
        for (e in enemies) updateEnemy(e, dt)
        val it = enemies.iterator()
        while (it.hasNext()) {
            val e = it.next()
            if (e.remove) {
                if (e.fortIdx >= 0) {
                    val f = forts[e.fortIdx]
                    if (f.slots[e.slot] === e) f.slots[e.slot] = null
                }
                if (bossRef === e) bossRef = null
                it.remove()
            }
        }
        for (f in forts) if (f.flash > 0f) f.flash -= dt

        // ---- toplar
        var i = balls.size - 1
        while (i >= 0) {
            val b = balls[i]
            b.t += dt / b.dur
            if (b.t >= 1f) {
                b.t = 1f
                balls.removeAt(i)
                if (b.fromPlayer) landPlayerBall(b) else landEnemyBall(b)
            }
            i--
        }

        // ---- güç-üniteleri
        val pit = powerUps.iterator()
        while (pit.hasNext()) {
            val p = pit.next()
            p.life -= dt
            p.phase += dt
            if (p.life <= 0f) pit.remove()
        }

        updateParticles(dt)
        updateTexts(dt)
        if (shake > 0f) shake = max(0f, shake - dt * 40f)
        if (redFlash > 0f) redFlash -= dt

        if (dying) {
            gameOverTimer -= dt
            if (gameOverTimer < 0f) endGame()
        }
    }

    private fun waveCleared() {
        waveActive = false
        nextWaveTimer = 2.8f
        val bonus = 250 * wave
        score += bonus
        addText("DALGA TEMİZLENDİ!", W / 2f, H * 0.40f, 0xFFFFE082.toInt(), 70f, 2.2f)
        addText("+$bonus BONUS", W / 2f, H * 0.40f + 85f, 0xFFFFFFFF.toInt(), 56f, 2.2f)
        for (k in 0 until WALL_SEGS) wall[k] = min(WALL_MAX, wall[k] + 1)
        ammo = MAX_AMMO
        sound.play(SoundFx.POWER, 0.6f)
    }

    private fun endGame() {
        mode = Mode.GAME_OVER
        overStart = time
        gameOverTimer = -1f
        if (score > best) {
            best = score
            newRecord = true
            prefs.edit().putInt("best", best).apply()
        }
        duckHeld = false; duckPointer = -1; movePointer = -1
        sound.play(SoundFx.OVER, 0.8f)
    }

    fun isDucking() = duckHeld && popTimer <= 0f && hp > 0

    // ------------------------------------------------------------- düşman YZ

    private fun updateEnemy(e: Enemy, dt: Float) {
        if (e.hitFlash > 0f) e.hitFlash -= dt
        if (e.state == EState.DYING) {
            e.timer -= dt
            if (e.fortIdx >= 0) e.exposure = max(0f, e.exposure - dt * 1.6f)
            if (e.timer <= 0f) e.remove = true
            return
        }
        if (freezeTimer > 0f || gameOverTimer >= 0f) return
        e.timer -= dt
        when (e.type) {
            EnemyType.RUNNER -> updateRunner(e, dt)
            EnemyType.BOSS -> updateBoss(e, dt)
            else -> updateFortEnemy(e, dt)
        }
    }

    private fun updateFortEnemy(e: Enemy, dt: Float) {
        when (e.state) {
            EState.HIDDEN -> {
                e.exposure = max(0f, e.exposure - dt * 6f)
                e.x += (e.homeX - e.x) * min(1f, dt * 4f)
                if (e.timer <= 0f) e.state = EState.RISING
            }
            EState.RISING -> {
                e.exposure += dt * 5f
                if (e.exposure >= 1f) {
                    e.exposure = 1f
                    e.state = EState.AIMING
                    e.timer = e.windup
                }
            }
            EState.AIMING -> if (e.timer <= 0f) {
                enemyThrow(e, px)
                e.state = EState.RECOVER
                e.timer = 0.35f
            }
            EState.RECOVER -> if (e.timer <= 0f) e.state = EState.DUCKING
            EState.DUCKING -> {
                e.exposure -= dt * 5f
                if (e.exposure <= 0f) {
                    e.exposure = 0f
                    e.state = EState.HIDDEN
                    e.timer = hideTime()
                    val f = forts[e.fortIdx]
                    e.homeX = f.slotX(e.slot) + rf(-18f, 18f) * f.s
                }
            }
            else -> {}
        }
    }

    private fun updateRunner(e: Enemy, dt: Float) {
        when (e.state) {
            EState.RUNNING -> {
                e.x += e.vx * dt
                if (!e.hasThrown && ((e.vx > 0f && e.x >= e.throwX) || (e.vx < 0f && e.x <= e.throwX))) {
                    e.state = EState.AIMING
                    e.timer = e.windup
                }
                if (e.x < -160f || e.x > W + 160f) e.remove = true
            }
            EState.AIMING -> if (e.timer <= 0f) {
                enemyThrow(e, px)
                e.hasThrown = true
                e.state = EState.RECOVER
                e.timer = 0.3f
            }
            EState.RECOVER -> if (e.timer <= 0f) e.state = EState.RUNNING
            else -> e.state = EState.RUNNING
        }
    }

    private fun updateBoss(e: Enemy, dt: Float) {
        when (e.state) {
            EState.RUNNING -> {
                e.x += e.vx * dt
                if (e.x < W * 0.18f && e.vx < 0f) e.vx = -e.vx
                if (e.x > W * 0.82f && e.vx > 0f) e.vx = -e.vx
                e.attackTimer -= dt
                if (e.attackTimer <= 0f && e.x > 0f && e.x < W) {
                    e.state = EState.AIMING
                    e.timer = e.windup
                }
            }
            EState.AIMING -> if (e.timer <= 0f) {
                val angry = e.hp < e.maxHp / 2
                val offsets = if (angry) floatArrayOf(-300f, -150f, 0f, 150f, 300f) else floatArrayOf(-170f, 0f, 170f)
                for (o in offsets) enemyThrow(e, px + o, exact = true)
                e.state = EState.RUNNING
                e.attackTimer = rf(1.4f, 2.2f) * (0.6f + 0.4f * e.hp / e.maxHp)
                shake = max(shake, 6f)
            }
            else -> e.state = EState.RUNNING
        }
    }

    private fun enemyThrow(e: Enemy, aimX: Float, exact: Boolean = false) {
        val s = e.total
        val hx: Float
        val hy: Float
        if (e.type == EnemyType.BOSS) {
            hx = e.x + 120f * e.s; hy = e.y - 320f * e.s
        } else {
            hx = e.x + 40f * s; hy = e.y - e.offsetY() - 240f * s
        }
        var dur = enemyFlight()
        var noise = when (e.type) {
            EnemyType.SNIPER -> 30f
            EnemyType.TOUGH -> 130f
            EnemyType.RUNNER -> 90f
            EnemyType.BOSS -> 20f
            else -> 110f
        } * max(0.6f, 1f - 0.03f * wave)
        if (e.type == EnemyType.SNIPER) dur *= 0.75f
        if (e.type == EnemyType.BOSS) dur *= 1.1f
        if (exact) noise *= 0.3f
        var tx = aimX + rf(-1f, 1f) * noise
        if (e.type == EnemyType.SNIPER) tx += pvx * dur * 0.6f
        tx = tx.coerceIn(40f, W - 40f)
        val ty = feetY - 150f
        val big = e.type == EnemyType.TOUGH || e.type == EnemyType.BOSS
        balls.add(Ball(false, hx, hy, tx, ty, dur, rf(240f, 360f), if (big) 30f else 24f, big))
        sound.play(SoundFx.THROW, 0.35f, 0.8f)
    }

    // ----------------------------------------------------------- oyuncu atışı

    private fun playerThrow(x: Float, y0: Float) {
        if (hp <= 0 || gameOverTimer >= 0f) return
        if (throwCooldown > 0f) return
        if (ammo <= 0) {
            if (noAmmoMsg <= 0f) {
                addText("KAR BİTTİ! EĞİL", px, feetY - 330f, 0xFFFF8A80.toInt(), 50f, 1f)
                noAmmoMsg = 1f
            }
            sound.play(SoundFx.CLICK, 0.5f, 0.7f)
            return
        }
        val y = min(y0, controlTop - 20f)
        ammo--
        throwCooldown = 0.17f
        throwAnim = 0.25f
        popTimer = 0.4f
        val sx = px + 34f
        val sy = feetY - 240f
        val big = bigTimer > 0f
        if (tripleTimer > 0f) {
            val v = Volley(3)
            val off = 120f * persp(y)
            fireBall(sx, sy, x, y, big, v)
            fireBall(sx, sy, x - off, y, big, v)
            fireBall(sx, sy, x + off, y, big, v)
        } else {
            fireBall(sx, sy, x, y, big, Volley(1))
        }
        sound.play(SoundFx.THROW, 0.7f, rf(0.95f, 1.15f))
    }

    private fun fireBall(sx: Float, sy: Float, tx: Float, ty: Float, big: Boolean, v: Volley) {
        val dist = hypot(tx - sx, ty - sy)
        val dur = 0.16f + dist / 3400f
        val arc = 40f + dist * 0.18f
        balls.add(Ball(true, sx, sy, tx, ty, dur, arc, if (big) 40f else 24f, big, v))
    }

    private fun landPlayerBall(b: Ball) {
        val tx = b.tx
        val ty = b.ty
        val s = persp(ty)
        var hit = false

        // güç-ünitesi
        val pit = powerUps.iterator()
        while (pit.hasNext()) {
            val p = pit.next()
            if (hypot(tx - p.x, ty - p.y) < 80f * p.s + b.r) {
                collect(p)
                pit.remove()
                hit = true
            }
        }

        // düşmanlar
        val splash = if (b.big) 110f * s else 0f
        var hitEnemy = false
        var bestE: Enemy? = null
        var bestD = Float.MAX_VALUE
        for (e in enemies) {
            if (!e.hittable()) continue
            val d = hypot(tx - e.hitX(), ty - e.hitY())
            val reach = e.hitR() + b.r * s + 18f
            if (b.big) {
                if (d < reach + splash) {
                    damageEnemy(e, if (e.type == EnemyType.BOSS) 3 else 2)
                    hitEnemy = true
                }
            } else if (d < reach && d < bestD) {
                bestD = d; bestE = e
            }
        }
        bestE?.let { damageEnemy(it, 1); hitEnemy = true }

        if (hitEnemy) {
            hit = true
            hitsInRow++
            if (hitsInRow % 4 == 0 && comboMult() > 1) {
                addText("KOMBO x${comboMult()}!", W / 2f, H * 0.30f, 0xFFFFD54F.toInt(), 64f, 1.2f)
                sound.play(SoundFx.COMBO, 0.6f)
            }
        }

        if (!hit) {
            var onFort = false
            for (f in forts) if (f.contains(tx, ty)) { f.flash = 0.15f; onFort = true; break }
            snowBurst(tx, ty, if (onFort) 10 else 7, s, onFort)
            sound.play(SoundFx.SPLAT, 0.35f, rf(1.0f, 1.3f))
        }

        b.volley?.let { v ->
            if (hit) v.hits++
            v.remaining--
            if (v.remaining <= 0 && v.hits == 0) hitsInRow = 0
        }
        if (b.big) {
            snowBurst(tx, ty, 18, s * 1.5f, false)
            shake = max(shake, 5f)
        }
    }

    fun comboMult() = min(5, 1 + hitsInRow / 4)

    private fun damageEnemy(e: Enemy, dmg: Int) {
        if (!e.alive) return
        e.hp -= dmg
        e.hitFlash = 0.22f
        snowBurst(e.hitX(), e.hitY(), 14, e.total, false)
        if (e.hp <= 0) {
            e.state = EState.DYING
            e.timer = e.deathTime
            e.spinDir = if (rnd.nextBoolean()) 1f else -1f
            kills++
            val mult = comboMult()
            val pts = e.type.score * mult
            score += pts
            addText("+$pts", e.hitX(), e.hitY() - 40f, 0xFFFFFFFF.toInt(), 54f * max(0.8f, e.s), 1f)
            sound.play(SoundFx.POOF, 0.7f)
            if (e.type == EnemyType.BOSS) {
                shake = 24f
                snowBurst(e.x, e.y - 200f * e.s, 50, e.s * 2f, false)
                addText("KARDAN ADAM ERİDİ!", W / 2f, H * 0.33f, 0xFFFFE082.toInt(), 68f, 2f)
                dropPower(e.x - 120f * e.s, e.y - 120f * e.s)
                dropPower(e.x + 120f * e.s, e.y - 120f * e.s)
            } else if (rnd.nextFloat() < 0.15f) {
                dropPower(e.hitX(), e.hitY())
            }
        } else {
            score += 10 * comboMult()
            sound.play(SoundFx.HIT, 0.6f)
            if (e.fortIdx >= 0 && (e.state == EState.RISING || e.state == EState.AIMING || e.state == EState.RECOVER)) {
                e.state = EState.DUCKING
            }
            if (e.type == EnemyType.BOSS) shake = max(shake, 4f)
        }
    }

    private fun dropPower(x: Float, y: Float) {
        val pool = ArrayList<PowerType>()
        pool.add(PowerType.TRIPLE); pool.add(PowerType.BIG); pool.add(PowerType.FREEZE)
        if (hp < MAX_HP) { pool.add(PowerType.COCOA); pool.add(PowerType.COCOA) }
        if (wall.any { it < WALL_MAX }) pool.add(PowerType.REPAIR)
        val t = pool[rnd.nextInt(pool.size)]
        val yy = min(y, controlTop - 120f)
        powerUps.add(PowerUp(t, x.coerceIn(80f, W - 80f), yy, persp(yy)))
    }

    private fun collect(p: PowerUp) {
        sound.play(SoundFx.POWER, 0.8f)
        val msg = when (p.type) {
            PowerType.COCOA -> { hp = min(MAX_HP, hp + 1); "+1 CAN" }
            PowerType.TRIPLE -> { tripleTimer = 9f; "ÜÇLÜ ATIŞ!" }
            PowerType.BIG -> { bigTimer = 9f; "DEV KARTOPU!" }
            PowerType.FREEZE -> { freezeTimer = 4.5f; "HERKES DONDU!" }
            PowerType.REPAIR -> {
                for (i in 0 until WALL_SEGS) wall[i] = WALL_MAX
                ammo = MAX_AMMO
                "DUVAR ONARILDI!"
            }
        }
        addText(msg, p.x, p.y - 60f, 0xFFFFF59D.toInt(), 56f, 1.4f)
        snowBurst(p.x, p.y, 16, p.s, false, p.type.color)
    }

    // ---------------------------------------------------------- düşman topları

    fun wallIndex(x: Float) = (x / (W / WALL_SEGS)).toInt().coerceIn(0, WALL_SEGS - 1)

    private fun landEnemyBall(b: Ball) {
        val tx = b.tx
        if (gameOverTimer >= 0f) {
            snowBurst(tx, b.ty, 8, 1f, false)
            return
        }
        if (abs(tx - px) < 72f) {
            if (isDucking()) {
                val wi = wallIndex(tx)
                if (wall[wi] > 0) {
                    wall[wi]--
                    wallFlash[wi] = 0.2f
                    snowBurst(tx, feetY - 100f, 14, 1.1f, true)
                    sound.play(SoundFx.BLOCK, 0.7f)
                    if (wall[wi] == 0) addText("DUVAR YIKILDI!", tx, feetY - 260f, 0xFFFF8A80.toInt(), 46f, 1f)
                    return
                }
            }
            hurtPlayer(tx, b.ty)
        } else {
            snowBurst(tx, b.ty + 60f, 9, 1.1f, false)
            sound.play(SoundFx.SPLAT, 0.25f, 0.8f)
        }
    }

    private fun hurtPlayer(x: Float, y: Float) {
        snowBurst(x, y, 20, 1.3f, false)
        if (invuln > 0f) {
            sound.play(SoundFx.SPLAT, 0.4f)
            return
        }
        hp--
        invuln = 1.2f
        shake = 18f
        redFlash = 0.45f
        hitsInRow = 0
        sound.play(SoundFx.HURT, 0.9f)
        vibrate(120)
        if (hp <= 0) {
            hp = 0
            gameOverTimer = 1.4f
            duckHeld = false
        } else {
            addText("AYY!", px, feetY - 320f, 0xFFFF8A80.toInt(), 60f, 0.8f)
        }
    }

    private fun vibrate(ms: Long) {
        val v = vibrator ?: return
        try {
            if (Build.VERSION.SDK_INT >= 26) {
                v.vibrate(VibrationEffect.createOneShot(ms, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                @Suppress("DEPRECATION")
                v.vibrate(ms)
            }
        } catch (e: Exception) {
            // titreşim yoksa sessizce geç
        }
    }

    // ------------------------------------------------------------------ efekt

    fun snowBurst(x: Float, y: Float, n: Int, s: Float, icy: Boolean, tint: Int = 0) {
        for (k in 0 until n) {
            val c = when {
                tint != 0 && k % 2 == 0 -> tint
                icy && k % 3 == 0 -> 0xFFBFD9F0.toInt()
                k % 4 == 0 -> 0xFFDCEBFA.toInt()
                else -> 0xFFFFFFFF.toInt()
            }
            particles.add(
                Particle(
                    x, y,
                    rf(-320f, 320f) * s, rf(-480f, -80f) * s,
                    rf(5f, 12f) * s, rf(0.35f, 0.8f), c
                )
            )
        }
        if (particles.size > 500) particles.subList(0, particles.size - 500).clear()
    }

    private fun updateParticles(dt: Float) {
        var i = particles.size - 1
        while (i >= 0) {
            val p = particles[i]
            p.life -= dt
            if (p.life <= 0f) {
                particles.removeAt(i)
            } else {
                p.vy += p.gravity * dt
                p.x += p.vx * dt
                p.y += p.vy * dt
            }
            i--
        }
    }

    private fun updateTexts(dt: Float) {
        var i = texts.size - 1
        while (i >= 0) {
            val t = texts[i]
            t.life -= dt
            t.y -= 60f * dt
            if (t.life <= 0f) texts.removeAt(i)
            i--
        }
    }

    fun addText(s: String, x: Float, y: Float, color: Int, size: Float, life: Float = 1.2f) {
        texts.add(FloatText(s, x.coerceIn(200f, W - 200f), y, color, size, life))
    }

    // ================================================================= girdi

    private fun processInput() {
        while (true) {
            val e = events.poll() ?: break
            when (e.kind) {
                EV_RESIZE -> {
                    viewW = e.x.toInt(); viewH = e.y.toInt()
                    if (viewW > 0 && viewH > 0) {
                        scale = viewW / W
                        H = viewH / scale
                        layout()
                        renderer.rebuild(viewW, viewH)
                    }
                }
                EV_INSETS -> {
                    insetTopPx = e.x
                    insetBottomPx = e.y
                    layout()
                    if (viewW > 0) renderer.rebuild(viewW, viewH)
                }
                EV_BACK -> onBack()
                EV_APP_PAUSE -> {
                    if (mode == Mode.PLAYING) mode = Mode.PAUSED
                    duckHeld = false; duckPointer = -1; movePointer = -1
                }
                else -> handleTouch(e.kind, e.id, e.x / scale, e.y / scale)
            }
        }
    }

    private fun onBack() {
        when (mode) {
            Mode.PLAYING -> mode = Mode.PAUSED
            Mode.PAUSED -> mode = Mode.PLAYING
            Mode.GAME_OVER -> mode = Mode.MENU
            Mode.MENU -> if (showHelp) showHelp = false else onExit?.invoke()
        }
        duckHeld = false; duckPointer = -1; movePointer = -1
    }

    private fun currentButtons(): List<UiButton> = when (mode) {
        Mode.MENU -> if (showHelp) listOf(btnHelpOk) else listOf(btnPlay, btnHelp, btnSound)
        Mode.PAUSED -> listOf(btnResume, btnRestart, btnMenu)
        Mode.GAME_OVER -> if (gameOverAge() > 0.6f) listOf(btnAgain, btnOverMenu) else emptyList()
        Mode.PLAYING -> emptyList()
    }

    private var overStart = 0f
    fun gameOverAge() = time - overStart

    private fun handleTouch(kind: Int, id: Int, x: Float, y: Float) {
        if (mode == Mode.PLAYING) {
            handlePlayTouch(kind, id, x, y)
            return
        }
        val buttons = currentButtons()
        when (kind) {
            EV_DOWN -> for (b in buttons) if (b.contains(x, y)) b.pressed = true
            EV_MOVE -> for (b in buttons) if (b.pressed && !b.contains(x, y)) b.pressed = false
            EV_UP -> {
                for (b in buttons) {
                    if (b.pressed && b.contains(x, y)) {
                        b.pressed = false
                        sound.play(SoundFx.CLICK, 0.6f)
                        onButton(b)
                        return
                    }
                    b.pressed = false
                }
            }
            EV_CANCEL -> for (b in buttons) b.pressed = false
        }
    }

    private fun onButton(b: UiButton) {
        when (b) {
            btnPlay -> startGame()
            btnHelp -> showHelp = true
            btnHelpOk -> showHelp = false
            btnSound -> {
                soundOn = !soundOn
                sound.enabled = soundOn
                btnSound.label = soundLabel()
                prefs.edit().putBoolean("sound", soundOn).apply()
            }
            btnResume -> mode = Mode.PLAYING
            btnRestart -> startGame()
            btnMenu, btnOverMenu -> { mode = Mode.MENU; showHelp = false }
            btnAgain -> startGame()
        }
    }

    private fun handlePlayTouch(kind: Int, id: Int, x: Float, y: Float) {
        when (kind) {
            EV_DOWN -> {
                if (hypot(x - pauseCx, y - pauseCy) < pauseR * 1.5f) {
                    mode = Mode.PAUSED
                    duckHeld = false; duckPointer = -1; movePointer = -1
                    return
                }
                if (hypot(x - duckCx, y - duckCy) < duckR * 1.15f) {
                    duckPointer = id
                    duckHeld = true
                } else if (y >= controlTop) {
                    movePointer = id
                    moveLastX = x
                } else {
                    playerThrow(x, y)
                }
            }
            EV_MOVE -> if (id == movePointer) {
                targetX = (targetX + (x - moveLastX) * 1.3f).coerceIn(70f, W - 70f)
                moveLastX = x
            }
            EV_UP -> {
                if (id == duckPointer) { duckPointer = -1; duckHeld = false }
                if (id == movePointer) movePointer = -1
            }
            EV_CANCEL -> { duckPointer = -1; duckHeld = false; movePointer = -1 }
        }
    }

    // ================================================================== çizim

    fun draw(c: Canvas) = renderer.draw(c)
}
