#!/usr/bin/env python3
"""Kartopu Savaşı 2.5D - tüm ses efektlerini ve müzikleri sentezler.

Hazır ses dosyası kullanılmaz; her şey bu betikle üretilir.
Kullanım:  python3 tools/gen_audio.py          (hepsi; çıktı: assets/audio/*.wav)
           python3 tools/gen_audio.py school   (yalnız okul içi sesleri ve müziği)
           python3 tools/gen_audio.py story    (yalnız hikâye sahnelerinin sesleri ve müziği)
"""
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(7)


# ---------------------------------------------------------------- temel araçlar

def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env_adsr(n, a=0.005, d=0.05, s=0.6, r=0.05):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = max(na, 1)
    e[:na] = np.linspace(0, 1, na)
    if nd > 0:
        e[na:na + nd] = np.linspace(1, s, len(e[na:na + nd]))
    if nr > 0 and nr < n:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


def env_exp(n, k):
    return np.exp(-np.arange(n) / SR * k)


def sweep(f0, f1, dur, kind="sine", curve=1.0):
    n = int(SR * dur)
    x = np.linspace(0, 1, n) ** curve
    f = f0 + (f1 - f0) * x
    ph = np.cumsum(2 * np.pi * f / SR)
    return osc_from_phase(ph, kind)


def osc_from_phase(ph, kind):
    if kind == "sine":
        return np.sin(ph)
    if kind == "square":
        return np.sign(np.sin(ph)) * 0.6
    if kind == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if kind == "saw":
        return ((ph / np.pi) % 2.0) - 1.0
    if kind.startswith("pulse"):
        duty = float(kind[5:]) if len(kind) > 5 else 0.25
        return np.where((ph / (2 * np.pi)) % 1.0 < duty, 0.6, -0.6)
    raise ValueError(kind)


def tone(freq, dur, kind="sine", vib=0.0, vib_rate=5.5):
    t = t_axis(dur)
    f = freq * (1 + vib * np.sin(2 * np.pi * vib_rate * t))
    ph = np.cumsum(2 * np.pi * f / SR)
    return osc_from_phase(ph, kind)


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def lowpass_fast(x, cutoff):
    # Basit FIR ortalaması (uzun müzik parçaları için hızlı)
    k = max(1, int(SR / cutoff / 2))
    if k <= 1:
        return x
    ker = np.ones(k) / k
    return np.convolve(x, ker, mode="same")


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bandnoise(dur, lo, hi):
    return highpass(lowpass(noise(dur), hi), lo)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(x, offset, total=None):
    pad = np.zeros(int(offset * SR))
    y = np.concatenate([pad, x])
    if total is not None:
        n = int(total * SR)
        y = np.pad(y, (0, max(0, n - len(y))))[:n]
    return y


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def save(name, x, peak=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) if len(x) else 1.0
    if m > 0:
        x = x / m * peak
    fade = min(len(x), int(0.004 * SR))
    if fade > 1:
        x[-fade:] *= np.linspace(1, 0, fade)
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(f"{name}.wav  {len(x) / SR:.2f}s")


# ---------------------------------------------------------------- efektler

def sfx():
    # Kartopu fırlatma: hava süpürmesi
    n = noise(0.2)
    w = lowpass(n, 2500) * env_adsr(len(n), 0.02, 0.05, 0.5, 0.12)
    w = mix(w, sweep(700, 300, 0.2, "sine") * 0.15 * env_exp(len(n), 18))
    save("throw", w, 0.6)

    n = noise(0.34)
    w = lowpass(n, 1500) * env_adsr(len(n), 0.04, 0.08, 0.6, 0.2)
    w = mix(w, sweep(300, 120, 0.34, "sine") * 0.3 * env_exp(len(n), 8))
    save("throw_big", w, 0.75)

    # Pof! (kartopu dağılması)
    n = noise(0.16)
    w = lowpass(n, 1800) * env_exp(len(n), 28)
    w = mix(w, sweep(220, 80, 0.16) * env_exp(len(n), 25) * 0.8)
    save("splat", w, 0.7)

    # Bonk (düşmana isabet)
    a = sweep(900, 260, 0.13, "tri") * env_exp(int(SR * 0.13), 22)
    b = lowpass(noise(0.08), 3000) * env_exp(int(SR * 0.08), 40) * 0.5
    save("hit", mix(a, b), 0.75)

    # Çatırtı (kardan adam dağılması)
    parts = []
    for i in range(5):
        c = lowpass(noise(0.09), 2200 + i * 300) * env_exp(int(SR * 0.09), 35)
        parts.append(at(c, i * 0.045))
    boom = sweep(160, 50, 0.35) * env_exp(int(SR * 0.35), 9)
    save("break", mix(boom, *parts), 0.85)

    # Pes etme: "vah vah"
    w1 = tone(midi(67), 0.22, "pulse0.3", 0.01) * env_adsr(int(SR * 0.22), 0.01, 0.05, 0.7, 0.05)
    w2 = sweep(midi(64), midi(58), 0.4, "pulse0.3") * env_adsr(int(SR * 0.4), 0.01, 0.1, 0.7, 0.15)
    save("surrender", lowpass(mix(w1, at(w2, 0.24)), 3000), 0.6)

    # Penguen "vak!"
    v = []
    for k, off in enumerate([0.0, 0.12]):
        s = sweep(1100 - k * 150, 650, 0.09, "pulse0.2") * env_adsr(int(SR * 0.09), 0.005, 0.02, 0.8, 0.03)
        v.append(at(lowpass(s, 2600), off))
    save("penguin", mix(*v), 0.55)

    # Kayma (şşşt)
    n = noise(0.45)
    w = highpass(lowpass(n, 5000), 900) * env_adsr(len(n), 0.03, 0.1, 0.6, 0.25)
    save("slide", w, 0.5)

    # Kayma hamlesi (oyuncu)
    n = noise(0.25)
    w = lowpass(n, 3500) * env_adsr(len(n), 0.01, 0.06, 0.5, 0.15)
    w = mix(w, sweep(300, 900, 0.25, "sine") * 0.2 * env_exp(len(n), 10))
    save("dash", w, 0.55)

    # Donma: kristal çınlama
    notes = [88, 91, 95, 100]
    parts = [at(tone(midi(n), 0.35, "sine") * env_exp(int(SR * 0.35), 10), i * 0.05) for i, n in enumerate(notes)]
    crack = highpass(noise(0.06), 2000) * env_exp(int(SR * 0.06), 50)
    save("freeze", mix(crack, *parts), 0.55)

    # Kar toplama (hafif çıtırtı)
    n = noise(0.07)
    save("pack", lowpass(n, 2000) * env_exp(len(n), 45), 0.4)

    # Kar bitti (boş "blup")
    w = sweep(260, 160, 0.14, "tri") * env_adsr(int(SR * 0.14), 0.005, 0.03, 0.6, 0.06)
    save("empty", w, 0.5)

    # Acıdı (oyuncu vuruldu)
    w = sweep(520, 180, 0.28, "pulse0.4") * env_adsr(int(SR * 0.28), 0.005, 0.05, 0.6, 0.1)
    w = mix(lowpass(w, 2200), lowpass(noise(0.1), 1500) * env_exp(int(SR * 0.1), 30) * 0.6)
    save("hurt", w, 0.7)

    # Kalkan
    p = [tone(f, 0.5) * env_exp(int(SR * 0.5), 7) for f in (1320, 1980, 2640)]
    save("shield", mix(p[0], p[1] * 0.5, p[2] * 0.3), 0.5)

    # Yıldız (iki notalı çın)
    a = tone(midi(83), 0.07, "pulse0.5") * env_adsr(int(SR * 0.07), 0.002, 0.02, 0.7, 0.02)
    b = tone(midi(88), 0.16, "pulse0.5") * env_exp(int(SR * 0.16), 14)
    save("coin", lowpass(mix(a, at(b, 0.065)), 5000), 0.45)

    # Güçlendirme (yükselen arpej)
    seq = [72, 76, 79, 84, 88]
    parts = [at(tone(midi(n), 0.14, "pulse0.25") * env_exp(int(SR * 0.14), 12), i * 0.06) for i, n in enumerate(seq)]
    save("powerup", lowpass(mix(*parts), 4500), 0.55)

    # Okul zili (metalik, titreşimli)
    dur = 1.4
    t = t_axis(dur)
    bell = np.zeros_like(t)
    for f, amp in ((1046, 1.0), (2093, 0.5), (2637, 0.35), (3520, 0.2)):
        bell += amp * np.sin(2 * np.pi * f * t)
    trem = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 18 * t))
    bell *= trem * env_adsr(len(t), 0.005, 0.1, 0.8, 0.35)
    save("bell", lowpass(bell, 6000), 0.45)

    # Teneffüs bitti fanfarı
    seq = [(72, 0.0, 0.14), (76, 0.14, 0.14), (79, 0.28, 0.14), (84, 0.42, 0.5)]
    parts = []
    for n, off, d in seq:
        x = tone(midi(n), d + 0.15, "pulse0.25") * env_adsr(int(SR * (d + 0.15)), 0.005, 0.05, 0.7, 0.12)
        y = tone(midi(n - 12), d + 0.15, "tri") * env_adsr(int(SR * (d + 0.15)), 0.005, 0.05, 0.7, 0.12) * 0.6
        parts.append(at(mix(x, y), off))
    for n in (76, 79):
        parts.append(at(tone(midi(n), 0.6, "pulse0.25") * env_adsr(int(SR * 0.6), 0.005, 0.05, 0.6, 0.3) * 0.5, 0.42))
    save("win", lowpass(mix(*parts), 4500), 0.6)

    # Oyun bitti (hüzünlü inen melodi)
    seq = [(72, 0.0), (71, 0.22), (69, 0.44), (65, 0.66)]
    parts = [at(tone(midi(n), 0.3 if i < 3 else 0.7, "tri", 0.01) * env_adsr(int(SR * (0.3 if i < 3 else 0.7)), 0.01, 0.05, 0.7, 0.2), off) for i, (n, off) in enumerate(seq)]
    save("lose", mix(*parts), 0.6)

    # Övgü (parıltılı glissando)
    seq = list(range(84, 100, 2))
    parts = [at(tone(midi(n), 0.12) * env_exp(int(SR * 0.12), 15), i * 0.03) for i, n in enumerate(seq)]
    save("praise", mix(*parts), 0.45)

    # Boss borusu
    dur = 1.1
    h = sum(tone(f, dur, "saw") * a for f, a in ((55, 1.0), (82.4, 0.6), (110, 0.4)))
    h = lowpass(h, 700) * env_adsr(int(SR * dur), 0.12, 0.2, 0.8, 0.35)
    save("boss_horn", h, 0.75)

    # Boss zıplaması
    w = sweep(120, 500, 0.5, "tri") * env_adsr(int(SR * 0.5), 0.05, 0.1, 0.7, 0.2)
    w = mix(w, lowpass(noise(0.5), 1500) * env_adsr(int(SR * 0.5), 0.1, 0.1, 0.5, 0.2) * 0.4)
    save("boss_jump", w, 0.6)

    # Boss yere çakılma
    boom = sweep(90, 35, 0.7) * env_exp(int(SR * 0.7), 5)
    crunch = lowpass(noise(0.4), 1200) * env_exp(int(SR * 0.4), 9)
    save("boss_slam", mix(boom, crunch * 0.7), 0.9)

    # Çağırma (sihirli pırıltı)
    parts = [at(tone(midi(n), 0.2) * env_exp(int(SR * 0.2), 12) * 0.7, i * 0.04) for i, n in enumerate([79, 83, 86, 91, 95, 98])]
    save("summon", mix(*parts, highpass(noise(0.4), 4000) * env_exp(int(SR * 0.4), 6) * 0.2), 0.5)

    # Boss yenildi: büyük fanfar
    seq = [(67, 0.0, 0.12), (72, 0.12, 0.12), (76, 0.24, 0.12), (79, 0.36, 0.3), (76, 0.66, 0.12), (79, 0.78, 0.12), (84, 0.9, 0.8)]
    parts = []
    for n, off, d in seq:
        x = tone(midi(n), d + 0.12, "pulse0.25") * env_adsr(int(SR * (d + 0.12)), 0.005, 0.05, 0.7, 0.1)
        y = tone(midi(n - 12), d + 0.12, "tri") * env_adsr(int(SR * (d + 0.12)), 0.005, 0.05, 0.7, 0.1) * 0.6
        parts.append(at(mix(x, y), off))
    save("boss_down", lowpass(mix(*parts), 4500), 0.65)

    # Tık (buton)
    w = tone(1400, 0.04, "sine") * env_exp(int(SR * 0.04), 80)
    save("click", w, 0.4)


# ---------------------------------------------------------------- okul içi efektleri

def marimba(freq, dur, k=9.0):
    x = tone(freq, dur) + 0.35 * tone(freq * 4.0, dur) * env_exp(int(SR * dur), 25) + 0.12 * tone(freq * 9.9, dur) * env_exp(int(SR * dur), 45)
    return x * env_exp(int(SR * dur), k) * env_adsr(int(SR * dur), 0.002, 0.0, 1.0, 0.02)


def school_sfx():
    # Kapı: gıcırtı + tok kapanma
    dur = 0.55
    t = t_axis(dur)
    f = 95 + 45 * np.sin(2 * np.pi * 1.7 * t) + 18 * np.sin(2 * np.pi * 13 * t)
    cr = osc_from_phase(np.cumsum(2 * np.pi * f / SR), "saw")
    cr = lowpass(cr, 1400) * env_adsr(len(t), 0.05, 0.1, 0.7, 0.15) * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 9 * t)))
    thud = mix(sweep(110, 50, 0.25) * env_exp(int(SR * 0.25), 14), lowpass(noise(0.12), 900) * env_exp(int(SR * 0.12), 30) * 0.6)
    save("door", mix(cr * 0.5, at(thud, 0.48)), 0.7)

    # Nota (marimba Do5): piyano/ksilofon için perdesi kodda değişir
    save("note", marimba(midi(72), 0.7), 0.6)

    # Büyük davul: güm!
    boom = sweep(120, 42, 0.7) * env_exp(int(SR * 0.7), 6)
    click = lowpass(noise(0.03), 4000) * env_exp(int(SR * 0.03), 90)
    save("drum", mix(boom, click * 0.5, lowpass(noise(0.5), 300) * env_exp(int(SR * 0.5), 9) * 0.4), 0.9)

    # Dolap: metal tıngırtı
    dur = 0.45
    parts = [tone(fq, dur) * env_exp(int(SR * dur), k) * a for fq, k, a in ((523, 9, 1.0), (1231, 14, 0.6), (1873, 18, 0.45), (2563, 24, 0.3), (3410, 30, 0.2))]
    clank = lowpass(noise(0.05), 3500) * env_exp(int(SR * 0.05), 70)
    save("locker", mix(*parts, clank), 0.55)

    # Boya: şlap! (ıslak sıçrama)
    n = noise(0.38)
    w = lowpass(n, 1100) * env_exp(len(n), 10)
    blub = sweep(420, 140, 0.25, "sine") * env_exp(int(SR * 0.25), 14) * (0.6 + 0.4 * np.sin(2 * np.pi * 30 * t_axis(0.25)))
    save("paint", mix(w, blub * 0.7, at(sweep(300, 600, 0.1) * env_exp(int(SR * 0.1), 30) * 0.3, 0.18)), 0.75)

    # Kitaplar: pıt pıt düşen kitaplar
    parts = []
    for i, (off, g) in enumerate([(0.0, 1.0), (0.08, 0.7), (0.15, 0.9), (0.24, 0.6), (0.33, 0.8), (0.45, 0.5)]):
        th = lowpass(noise(0.1), 700 + i * 90) * env_exp(int(SR * 0.1), 35) + sweep(180 - i * 8, 90, 0.1) * env_exp(int(SR * 0.1), 30) * 0.6
        parts.append(at(th * g, off))
    save("books", mix(*parts), 0.75)

    # Buz kırılması: çatırtı + cam şıngırtısı
    shards = [at(tone(rng.uniform(2200, 6200), 0.3) * env_exp(int(SR * 0.3), rng.uniform(12, 25)) * rng.uniform(0.2, 0.5), rng.uniform(0.0, 0.25)) for _ in range(14)]
    crack = highpass(noise(0.18), 1500) * env_exp(int(SR * 0.18), 18)
    boom = sweep(140, 55, 0.4) * env_exp(int(SR * 0.4), 8)
    save("ice_break", mix(crack, boom * 0.8, *shards), 0.8)

    # Sihir: sınıf eridi, ışıklar yandı (yükselen pırıltı)
    seq = [72, 76, 79, 84, 88, 91, 96]
    parts = [at(marimba(midi(n), 0.6, 6.0) * 0.6, i * 0.07) for i, n in enumerate(seq)]
    shimmer = highpass(noise(1.2), 5000) * env_adsr(int(SR * 1.2), 0.3, 0.2, 0.6, 0.6) * 0.15
    pad = sum(tone(midi(n), 1.3, "tri", 0.004) for n in (60, 64, 67, 72)) * env_adsr(int(SR * 1.3), 0.25, 0.2, 0.7, 0.6) * 0.18
    save("magic", mix(pad, shimmer, *parts), 0.6)


# ---------------------------------------------------------------- hikâye sahneleri

def story_sfx():
    # Konuşma "bip"i: harf harf yazarken çalar, perdesi konuşana göre kodda değişir
    d = 0.06
    x = tone(midi(76), d, "tri") * env_adsr(int(SR * d), 0.003, 0.02, 0.5, 0.03)
    x = mix(x, 0.25 * tone(midi(88), d, "sine") * env_exp(int(SR * d), 40))
    save("talk", lowpass(x, 3800), 0.35)

    # Gök gürültüsü: çatırtı + uzun gürleme
    dur = 2.4
    crack = highpass(noise(0.25), 1200) * env_exp(int(SR * 0.25), 14)
    rumble = lowpass_fast(noise(dur), 160) * env_adsr(int(SR * dur), 0.05, 0.4, 0.6, 1.4)
    t = t_axis(dur)
    rumble *= 0.7 + 0.3 * np.sin(2 * np.pi * 3.1 * t) * np.sin(2 * np.pi * 1.3 * t)
    boom = sweep(70, 32, 1.2) * env_exp(int(SR * 1.2), 3)
    save("thunder", mix(crack * 0.5, rumble * 2.5, boom * 0.8), 0.9)

    # Kötü karakter girişi: "dan dan daaan!" (kalın, titreşimli bakır sesi + timpani)
    parts = []
    for n, off, dd in ((50, 0.0, 0.22), (49, 0.28, 0.22), (45, 0.58, 1.5)):
        x = sum(tone(midi(n + o), dd, "saw", 0.006, 5.0) * g for o, g in ((0, 1.0), (12, 0.5), (7, 0.35)))
        x = lowpass(x, 900) * env_adsr(int(SR * dd), 0.03, 0.1, 0.8, min(0.5, dd * 0.6))
        tim = sweep(midi(n - 12) * 1.5, midi(n - 12), 0.4) * env_exp(int(SR * 0.4), 7)
        parts.append(at(mix(x, tim * 0.9), off))
    shimmer = highpass(noise(1.6), 6000) * env_adsr(int(SR * 1.6), 0.4, 0.3, 0.5, 0.8) * 0.06
    save("villain", mix(*parts, at(shimmer, 0.5)), 0.85)

    # Soğuk rüzgâr uğultusu
    dur = 3.2
    t = t_axis(dur)
    w = bandnoise(dur, 250, 1400)
    w *= (0.45 + 0.55 * np.sin(2 * np.pi * 0.42 * t + 0.6) ** 2) * env_adsr(len(t), 0.6, 0.3, 0.8, 1.0)
    f = 520 + 160 * np.sin(2 * np.pi * 0.35 * t)
    howl = np.sin(np.cumsum(2 * np.pi * f / SR)) * env_adsr(len(t), 0.9, 0.3, 0.5, 1.0) * 0.06
    save("wind", mix(w, howl), 0.6)

    # Parıltı (havuç burun takılınca, sevgi büyüsü)
    seq = [84, 88, 91, 96, 100]
    parts = [at(tone(midi(n), 0.4) * env_exp(int(SR * 0.4), 9) * (1.0 - i * 0.12), i * 0.055) for i, n in enumerate(seq)]
    parts += [at(0.3 * tone(midi(n) * 2.0, 0.3) * env_exp(int(SR * 0.3), 14), i * 0.055 + 0.02) for i, n in enumerate(seq)]
    save("twinkle", mix(*parts, highpass(noise(0.5), 6000) * env_exp(int(SR * 0.5), 6) * 0.12), 0.5)

    # Buz büyüsü ışını: vınlayan, titreyen inen ses + kristal çınlamaları
    dur = 1.3
    t = t_axis(dur)
    f = 1400 * np.exp(-t * 1.2) + 300 + 60 * np.sin(2 * np.pi * 23 * t)
    zap = osc_from_phase(np.cumsum(2 * np.pi * f / SR), "pulse0.3") * env_adsr(len(t), 0.02, 0.2, 0.7, 0.5)
    zap = lowpass(zap, 3500) * (0.7 + 0.3 * np.sin(2 * np.pi * 31 * t))
    bells = [at(tone(rng.uniform(2500, 5000), 0.4) * env_exp(int(SR * 0.4), 12) * 0.25, rng.uniform(0.1, 0.9)) for _ in range(10)]
    save("spell", mix(zap * 0.6, *bells, highpass(noise(dur), 5000) * env_adsr(len(t), 0.1, 0.2, 0.5, 0.5) * 0.1), 0.6)

    # Hızlı geçiş "vuuş"u
    dur = 0.55
    t = t_axis(dur)
    sw = bandnoise(dur, 400, 3000) * np.sin(np.pi * t / dur) ** 2
    save("whoosh", sw, 0.5)

    # Çay höpürdetme: "hüüüp!" (yükselen ıslık gibi hava + ıslak fokurtu)
    dur = 0.75
    t = t_axis(dur)
    f = 500 + 900 * (t / dur) ** 1.4
    whistle = np.sin(np.cumsum(2 * np.pi * f / SR)) * 0.25
    air = bandnoise(dur, 900, 3200) * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * t))
    slurp = (air + whistle) * env_adsr(len(t), 0.05, 0.1, 0.8, 0.2)
    gulp = sweep(260, 120, 0.12) * env_exp(int(SR * 0.12), 25)
    save("slurp", mix(slurp, at(gulp * 0.8, 0.72)), 0.6)

    # Tebeşir gıcırtısı: kısa, tiz, titrek çizgiler
    parts = []
    for i, off in enumerate([0.0, 0.18, 0.34, 0.55]):
        d = rng.uniform(0.09, 0.15)
        tt = t_axis(d)
        ff = rng.uniform(2300, 3100) + 250 * np.sin(2 * np.pi * 37 * tt)
        sq = np.sin(np.cumsum(2 * np.pi * ff / SR)) * env_adsr(len(tt), 0.01, 0.02, 0.7, 0.03) * 0.35
        scr = highpass(noise(d), 2500) * env_adsr(len(tt), 0.01, 0.02, 0.7, 0.03) * 0.5
        parts.append(at(sq + scr, off))
    save("chalk", mix(*parts), 0.45)

    # Çocuk kıkırdaması: "hi-hi-hi-hi!" (tiz, kısa heceler)
    parts = []
    for i in range(5):
        d = 0.09
        tt = t_axis(d)
        f0 = 900 - i * 45 + rng.uniform(-30, 30)
        voice = osc_from_phase(np.cumsum(2 * np.pi * (f0 * (1 + 0.04 * np.sin(2 * np.pi * 30 * tt))) / SR), "pulse0.3")
        breath = bandnoise(d, 2500, 6000) * 0.35
        syl = lowpass(voice * 0.6 + breath, 3500) * env_adsr(len(tt), 0.005, 0.03, 0.6, 0.04)
        parts.append(at(syl, i * 0.13))
    save("giggle", mix(*parts), 0.5)

    # Buz içinden boğuk ses: "Mmmf! Mmf mmmf!"
    parts = []
    for off, d, f0 in ((0.0, 0.32, 150), (0.4, 0.18, 175), (0.62, 0.38, 140)):
        tt = t_axis(d)
        ff = f0 * (1 + 0.15 * np.sin(np.pi * tt / d))
        hum = osc_from_phase(np.cumsum(2 * np.pi * ff / SR), "saw")
        hum = lowpass(hum, 420) * env_adsr(len(tt), 0.03, 0.05, 0.8, 0.08)
        parts.append(at(hum, off))
    save("mmf", mix(*parts), 0.7)

    # Horlama: "hrrr... fiyuuu"
    dur = 1.5
    t = t_axis(dur)
    snore = lowpass(noise(0.6), 300) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 28 * t_axis(0.6)))) * env_adsr(int(SR * 0.6), 0.1, 0.1, 0.8, 0.15)
    whistle = sweep(1200, 1700, 0.5) * env_adsr(int(SR * 0.5), 0.05, 0.1, 0.6, 0.2) * 0.25
    save("snore", mix(snore, at(whistle, 0.8)), 0.55)

    # Beden eğitimi düdüğü: "düüüt!" (tiz, titreşimli, iki kısa bir uzun)
    parts = []
    for off, d in ((0.0, 0.12), (0.17, 0.12), (0.34, 0.55)):
        tt = t_axis(d)
        ff = 2650 * (1 + 0.012 * np.sign(np.sin(2 * np.pi * 34 * tt)))
        w = np.sin(np.cumsum(2 * np.pi * ff / SR)) + 0.3 * np.sin(np.cumsum(2 * np.pi * 2 * ff / SR))
        w += highpass(noise(d), 3000) * 0.35
        parts.append(at(w * env_adsr(len(tt), 0.01, 0.03, 0.85, 0.04), off))
    save("whistle", mix(*parts), 0.45)

    # Burun çekme / hıçkırık: "hıçk!" (kısa iki nefes + minik inen ses)
    parts = []
    for off in (0.0, 0.32):
        n = bandnoise(0.18, 700, 3500) * env_adsr(int(SR * 0.18), 0.02, 0.05, 0.6, 0.08)
        hic = sweep(520, 360, 0.09, "tri") * env_exp(int(SR * 0.09), 18) * 0.5
        parts.append(at(mix(n, at(hic, 0.1)), off))
    save("sniff", mix(*parts), 0.5)

    # Karga: "gak! gak!" (sessiz, garip anlar için)
    parts = []
    for off in (0.0, 0.34):
        d = 0.24
        tt = t_axis(d)
        ff = 560 - 160 * (tt / d)
        caw = osc_from_phase(np.cumsum(2 * np.pi * ff / SR), "saw") + 0.5 * bandnoise(d, 800, 2600)
        caw = mix(lowpass(caw, 2400) - lowpass(caw, 700)) * env_adsr(len(tt), 0.01, 0.05, 0.8, 0.08)
        parts.append(at(caw, off))
    save("crow", mix(*parts), 0.55)

    # Yuvarlanan kartopu: karda çıtırdayarak yuvarlanma (vahşi batı çalı yumağı gibi)
    dur = 2.4
    t = t_axis(dur)
    roll = lowpass(noise(dur), 900) * (0.55 + 0.45 * np.abs(np.sin(2 * np.pi * 3.2 * t)))
    crunch = highpass(noise(dur), 2500) * (np.random.default_rng(3).random(len(t)) > 0.996) * 0.8
    save("tumble", mix(roll, crunch) * env_adsr(len(t), 0.3, 0.2, 0.8, 0.6), 0.5)


def loop_seam(x, fade=1.0):
    """Döngü dikişi: sondaki fade saniyeyi başa çapraz karıştırarak kesintisiz döngü yapar."""
    n = int(fade * SR)
    head, body, tail = x[:n], x[n:-n], x[-n:]
    w = np.linspace(0, 1, n)
    return np.concatenate([tail * (1 - w) + head * w, body])


def story_ambience():
    # Rüzgâr uğultusu (20 sn, kesintisiz döngü): yavaş esen, arada bir hafif sertleşen
    dur = 21.0
    t = t_axis(dur)
    base = bandnoise(dur, 180, 1100)
    gust = 0.5 + 0.3 * np.sin(2 * np.pi * 0.09 * t) + 0.2 * np.sin(2 * np.pi * 0.23 * t + 1.3)
    howl = np.sin(np.cumsum(2 * np.pi * (430 + 120 * np.sin(2 * np.pi * 0.07 * t)) / SR)) * 0.05 * gust
    whistle = highpass(noise(dur), 3000) * 0.05 * np.clip(gust - 0.6, 0, 1)
    w = loop_seam(base * gust + howl + whistle, 1.0)
    save("amb_ruzgar", w, 0.5)
    to_ogg_loop("amb_ruzgar")


def karplus(freq, dur, damp=0.996, bright=0.5):
    n = int(SR * dur)
    p = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, p) * bright + rng.uniform(-1, 1, p) * (1 - bright) * 0.3
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = damp * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    return out


def duel_music():
    """Vahşi batı düellosu: ıslık, tıngırdayan gitar, tık-tık at nalı, uzak çan. 8 ölçü, döngü."""
    bpm = 84
    beat = 60.0 / bpm
    bars = 8
    total = bars * 4 * beat
    n = int(total * SR) + SR
    out = np.zeros(n)

    def add(x, st, g=1.0):
        i = int(st * SR)
        j = min(n, i + len(x))
        out[i:j] += x[: j - i] * g

    # Islık melodisi (vuruş, süre, MIDI) — la minör
    mel = [(0, 1.5, 69), (1.5, 0.5, 76), (2, 2, 81),
           (4, 0.5, 79), (4.5, 0.5, 76), (5, 1, 74), (6, 2, 76),
           (12, 0.5, 69), (12.5, 0.5, 74), (13, 0.5, 76), (13.5, 2.5, 69),
           (16, 1.5, 69), (17.5, 0.5, 76), (18, 1, 81), (19, 1, 84),
           (20, 0.5, 83), (20.5, 0.5, 81), (21, 1, 79), (22, 2, 76),
           (24, 1, 74), (25, 1, 76), (26, 1, 72), (27, 1, 71), (28, 4, 69)]
    for st, d, m in mel:
        dd = d * beat
        tt = t_axis(dd + 0.15)
        f = midi(m) * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * tt) * np.clip((tt - 0.25) * 3, 0, 1))
        # Nota başında küçük bir kayma (ıslıkta doğal)
        f *= 1 - 0.03 * np.exp(-tt * 25)
        w = np.sin(np.cumsum(2 * np.pi * f / SR)) + 0.04 * highpass(noise(dd + 0.15), 2000)
        add(w * env_adsr(len(tt), 0.04, 0.05, 0.8, 0.12), st * beat, 0.32)
    # Gitar: bas (la, mi) ve akor tıngırtısı, kısa yankı
    chords = ["Am", "Am", "Dm", "Am", "Am", "Am", "E", "Am"]
    notes = {"Am": (45, [57, 60, 64]), "Dm": (50, [57, 62, 65]), "E": (40, [56, 59, 64])}
    for b in range(bars):
        root, tri = notes[chords[b]]
        for q in range(4):
            st = (b * 4 + q) * beat
            if q in (0, 2):
                bass = root if q == 0 else root + 7
                add(karplus(midi(bass), beat * 1.6, 0.995, 0.6), st, 0.5)
            else:
                for k, m in enumerate(tri):
                    add(karplus(midi(m), beat * 0.9, 0.992, 0.8), st + k * 0.018, 0.16)
    # Tık-tık (at nalı gibi tahta tıkırtısı)
    for b in range(bars):
        for e in range(8):
            st = (b * 8 + e) * beat / 2
            f = 1500 if e % 2 == 0 else 1150
            add(tone(f, 0.05) * env_exp(int(SR * 0.05), 70), st, 0.1)
    # Uzak çan (1. ve 5. ölçü başında)
    for b in (0, 4):
        bell = sum(tone(f, 3.0) * a for f, a in ((220, 1.0), (440 * 1.19, 0.4), (660 * 1.05, 0.2))) * env_exp(int(SR * 3.0), 1.4)
        add(bell, b * 4 * beat, 0.16)
    tail = out[int(total * SR):]
    out = out[: int(total * SR)]
    out[: len(tail)] += tail
    # Gitar yankısı (slapback)
    d = int(0.11 * SR)
    echo = np.zeros_like(out)
    echo[d:] = out[:-d] * 0.25
    save("music_duel", lowpass_fast(out + echo, 8000), 0.75)
    to_ogg("music_duel")


# Kötü Profesör ezgisi: parmak ucunda yürüyen, sinsi ama komik bir marş (la minör)
MELODY_V_A = [
    [57, ".", 60, ".", 64, ".", 63, 64],
    [65, ".", 64, ".", 60, ".", ".", "."],
    [57, ".", 60, ".", 64, ".", 63, 64],
    [69, "-", 68, ".", 64, ".", ".", "."],
    [62, ".", 65, ".", 69, ".", 68, 69],
    [71, ".", 69, ".", 65, ".", ".", "."],
    [64, ".", 68, ".", 71, ".", 74, 72],
    [71, "-", 69, ".", 68, ".", 64, "."],
]
MELODY_V_B = [
    [69, 72, 76, 72, 69, ".", 64, "."],
    [65, 69, 72, 69, 65, ".", 60, "."],
    [62, 65, 69, 65, 62, ".", 57, "."],
    [64, ".", 68, ".", 71, "-", ".", "."],
    [69, 72, 76, 72, 69, ".", 64, "."],
    [65, 69, 72, 69, 74, ".", 72, "."],
    [71, ".", 68, ".", 64, ".", 68, 71],
    [69, "-", "-", ".", 57, ".", ".", "."],
]
PROG_V_A = ["Am", "F", "Am", "E", "Dm", "F", "E", "E"]
PROG_V_B = ["Am", "F", "Dm", "E", "Am", "F", "E", "Am"]


def story_music():
    villain = render_song(104, "pulse0.25", 0.3, plucks=True, drums=True, bells=False, pad=True,
                          mel_a=MELODY_V_A, mel_b=MELODY_V_B, prog_a=PROG_V_A, prog_b=PROG_V_B,
                          marimba_lead=True, light_drums=True)
    save("music_villain", lowpass_fast(villain, 6000), 0.75)
    to_ogg("music_villain")


# ---------------------------------------------------------------- müzik

CHORDS = {
    "E": [40, 47, 52, 56, 59],
    "C": [48, 55, 60, 64, 67], "Am": [45, 52, 57, 60, 64], "F": [41, 48, 53, 57, 60],
    "G": [43, 50, 55, 59, 62], "Em": [40, 47, 52, 55, 59], "Dm": [38, 45, 50, 53, 57],
}

# 8'lik notalar: sayı = MIDI, "-" = uzat, "." = sus
MELODY_A = [
    [76, 79, 76, 72, 74, 76, 79, "-"],
    [81, "-", 79, 76, 72, "-", 76, "-"],
    [77, 81, 84, 81, 79, 77, 76, 77],
    [79, "-", "-", 74, 79, "-", 71, "."],
    [76, 79, 84, 79, 76, 79, 84, 88],
    [86, 84, 81, 76, 84, "-", 81, "-"],
    [81, 79, 77, 81, 79, 77, 74, 71],
    [72, 76, 79, 84, 84, "-", ".", "."],
]
MELODY_B = [
    [84, "-", 81, "-", 77, 81, 84, "-"],
    [83, "-", 79, "-", 74, 79, 83, "-"],
    [79, 76, 71, 76, 79, 83, 79, 76],
    [81, "-", "-", "-", 76, 81, 84, 81],
    [77, 81, 84, 89, 88, 86, 84, 81],
    [83, 86, 83, 79, 81, 83, 86, "-"],
    [84, "-", 79, 76, 79, "-", 76, 74],
    [72, "-", "-", "-", ".", ".", ".", "."],
]
PROG_A = ["C", "Am", "F", "G", "C", "Am", "F", "C"]
PROG_B = ["F", "G", "Em", "Am", "F", "G", "C", "C"]


def render_song(bpm, melody_kind, lead_gain, plucks=True, drums=True, bells=True, pad=False, glock=False,
                mel_a=None, mel_b=None, prog_a=None, prog_b=None, marimba_lead=False, light_drums=False):
    beat = 60.0 / bpm
    eighth = beat / 2
    mel_a, mel_b = mel_a or MELODY_A, mel_b or MELODY_B
    prog_a, prog_b = prog_a or PROG_A, prog_b or PROG_B
    bars = prog_a + prog_b + prog_a + prog_b
    mel = mel_a + mel_b + mel_a + mel_b
    total = len(bars) * 4 * beat
    n_total = int(total * SR) + SR
    out = np.zeros(n_total)

    def add(x, start):
        i = int(start * SR)
        j = min(n_total, i + len(x))
        out[i:j] += x[: j - i]

    # Melodi
    for b, bar in enumerate(mel):
        for k, note in enumerate(bar):
            if note in ("-", "."):
                continue
            length = 1
            while k + length < 8 and bar[k + length] == "-":
                length += 1
            d = length * eighth
            st = (b * 8 + k) * eighth
            if marimba_lead:
                x = mix(marimba(midi(note), d + 0.3, 7.0), 0.25 * tone(midi(note), d * 0.9, "pulse0.25") * env_exp(int(SR * d * 0.9), 10))
            elif glock:
                x = tone(midi(note), d + 0.5, "sine") + 0.3 * tone(midi(note) * 2.76, d + 0.5, "sine")
                x *= env_exp(len(x), 5.5)
            else:
                x = tone(midi(note), d * 0.95, melody_kind, 0.004) * env_adsr(int(SR * d * 0.95), 0.008, 0.06, 0.7, 0.05)
                x += 0.5 * tone(midi(note), d * 0.95, "tri") * env_adsr(int(SR * d * 0.95), 0.008, 0.06, 0.7, 0.05)
            add(x * lead_gain, st)
    # Bas ve akorlar
    for b, ch in enumerate(bars):
        notes = CHORDS[ch]
        root = notes[0] - 12 if notes[0] > 45 else notes[0]
        for q in range(4):
            st = (b * 4 + q) * beat
            bn = root if q % 2 == 0 else root + 7
            x = tone(midi(bn), beat * 0.9, "tri") * env_adsr(int(SR * beat * 0.9), 0.005, 0.08, 0.6, 0.06)
            add(x * 0.55, st)
            if plucks:
                for e in (1,):
                    pst = st + e * eighth
                    for cn in notes[2:5]:
                        y = tone(midi(cn), eighth * 0.8, "pulse0.5") * env_exp(int(SR * eighth * 0.8), 18)
                        add(y * 0.07, pst)
        if pad:
            d = 4 * beat
            for cn in notes[1:5]:
                y = tone(midi(cn), d, "tri", 0.003, 4.0) * env_adsr(int(SR * d), 0.3, 0.3, 0.7, 0.5)
                add(y * 0.08, b * 4 * beat)
    # Davul
    if drums:
        kick = sweep(150, 45, 0.18) * env_exp(int(SR * 0.18), 18)
        snare = mix(lowpass(noise(0.16), 5000) * env_exp(int(SR * 0.16), 22) * 0.6, tone(190, 0.1) * env_exp(int(SR * 0.1), 30) * 0.3)
        hat = highpass(noise(0.04), 6000) * env_exp(int(SR * 0.04), 90) * 0.35
        rim = highpass(noise(0.03), 2500) * env_exp(int(SR * 0.03), 80) + tone(1700, 0.03) * env_exp(int(SR * 0.03), 90) * 0.5
        for b in range(len(bars)):
            for q in range(4):
                st = (b * 4 + q) * beat
                if q in (0, 2):
                    add(kick * (0.7 if light_drums else 0.9), st)
                elif light_drums:
                    add(rim * 0.4, st)
                else:
                    add(snare * 0.55, st)
                add(hat, st + eighth)
    # Kızak çıngırakları (kış havası!)
    if bells:
        jb = highpass(noise(0.07), 5500) * env_exp(int(SR * 0.07), 50)
        for b in range(len(bars)):
            for s in range(8):
                st = (b * 8 + s) * eighth
                g = 0.22 if s % 2 == 0 else 0.12
                add(jb * g * rng.uniform(0.7, 1.0), st)
    n_song = int(total * SR)
    # Döngü dikişi: sondaki kuyruğu başa ekle
    tail = out[n_song:]
    out = out[:n_song]
    out[: len(tail)] += tail
    return out


# Okulun içi: sinsi ama neşeli bir macera ezgisi (marimba)
MELODY_S_A = [
    [69, 72, 76, 72, 74, 72, 69, "."],
    [65, 69, 72, 69, 71, 72, 74, "-"],
    [76, ".", 76, 79, 77, 76, 74, 72],
    [74, "-", 71, 67, 71, 74, 79, "."],
    [81, 79, 76, 72, 76, 79, 81, 84],
    [84, "-", 81, 77, 81, 84, 81, 77],
    [77, 76, 74, 72, 74, 76, 77, 79],
    [80, "-", 76, 71, 76, "-", ".", "."],
]
MELODY_S_B = [
    [72, 76, 79, 84, 83, 79, 76, 79],
    [74, 79, 83, 86, 84, 83, 79, 74],
    [76, 81, 84, 81, 76, 72, 76, 81],
    [79, "-", 76, 71, 76, 79, 83, "."],
    [77, 81, 84, 89, 88, 84, 81, 77],
    [79, 83, 86, 91, 89, 86, 83, 79],
    [84, 79, 76, 72, 76, 79, 84, 88],
    [84, "-", "-", ".", 72, ".", ".", "."],
]
PROG_S_A = ["Am", "F", "C", "G", "Am", "F", "Dm", "E"]
PROG_S_B = ["C", "G", "Am", "Em", "F", "G", "C", "C"]


def to_ogg_loop(name):
    """Ortam sesi döngüsü: OGG'ye çevir (oyunda döngüde çalar)."""
    to_ogg(name)


def to_ogg(name):
    # Müzikleri küçük tutmak için OGG Vorbis'e çevir (ffmpeg gerekir)
    src = os.path.join(OUT, name + ".wav")
    dst = os.path.join(OUT, name + ".ogg")
    if os.system(f'ffmpeg -y -loglevel error -i "{src}" -c:a libvorbis -q:a 3 "{dst}"') == 0:
        os.remove(src)


def music():
    game = render_song(138, "pulse0.25", 0.32, plucks=True, drums=True, bells=True)
    save("music_game", lowpass_fast(game, 7000), 0.8)
    to_ogg("music_game")
    menu = render_song(100, "sine", 0.4, plucks=False, drums=False, bells=True, pad=True, glock=True)
    save("music_menu", lowpass_fast(menu, 7000), 0.75)
    to_ogg("music_menu")


def school_music():
    school = render_song(126, "pulse0.25", 0.36, plucks=True, drums=True, bells=False, pad=True,
                         mel_a=MELODY_S_A, mel_b=MELODY_S_B, prog_a=PROG_S_A, prog_b=PROG_S_B,
                         marimba_lead=True, light_drums=True)
    save("music_school", lowpass_fast(school, 7000), 0.8)
    to_ogg("music_school")


if __name__ == "__main__":
    import sys
    if "school" in sys.argv[1:]:
        school_sfx()
        school_music()
    elif "story" in sys.argv[1:]:
        story_sfx()
        story_music()
        story_ambience()
        duel_music()
    else:
        sfx()
        school_sfx()
        story_sfx()
        music()
        school_music()
        story_music()
        story_ambience()
        duel_music()
