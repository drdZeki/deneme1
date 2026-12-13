#!/usr/bin/env python3
"""Kartopu Savaşı 2.5D - hikâye sahnelerinin seslendirmesi (gerçek konuşma).

Sesler açık kaynak Piper ses sentezi ile Türkçe olarak üretilir, sonra WORLD ses
çözümleyicisiyle her karaktere kendi sesi verilir: ses perdesi, tını (gırtlak boyu),
tonlamanın canlılığı ve hız; en sonda ffmpeg ile ton ayarı, hafif açık hava yankısı ve
ses yüksekliği eşitlemesi. Çıktı: assets/voice/<sahne>/<satır>.ogg

Not: Seçenekler Whisper konuşma tanıma ile ölçülerek seçildi; WORLD ile perde değiştirmek
anlaşılırlığı neredeyse ham ses kadar koruyor (rubberband ile hata oranı 3 kat artıyordu).

Gerekenler (yalnız sesleri yeniden üretmek için; oyun bunlara ihtiyaç duymaz):
    python3 -m venv .venv && .venv/bin/pip install piper-tts pyworld "setuptools<80"
    Türkçe ses modeli (CC BY-NC-SA 4.0, DFKI):
      https://huggingface.co/rhasspy/piper-voices/tree/main/tr/tr_TR/dfki/medium
      tr_TR-dfki-medium.onnx ve .onnx.json dosyalarını tools/.voices/ içine koy
    ffmpeg

Kullanım:  .venv/bin/python tools/gen_voices.py            (bütün sahneler)
           .venv/bin/python tools/gen_voices.py cete       (yalnız bir sahne)
"""
import os
import random
import subprocess
import sys
import tempfile
import wave

import numpy as np
import pyworld

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "assets", "voice")
MODEL = os.environ.get("PIPER_MODEL", os.path.join(ROOT, "tools", ".voices", "tr_TR-dfki-medium.onnx"))
SR = 22050

# Karakter sesleri. Tek bir yetişkin erkek sesinden (ortalama ~110 Hz) türetilir:
#   pitch:   ses perdesi (yarı ton; 12 = bir oktav)
#   formant: tını / gırtlak boyu (yarı ton; yukarı = daha küçük, çocuksu bir ağız)
#   expr:    tonlamanın canlılığı (1 = olduğu gibi; büyük = daha inişli çıkışlı, çizgi film gibi)
#   length:  konuşma hızı (küçük = hızlı), noise / noise_w: Piper'ın vurgu ve ritim çeşitliliği
VOICES = {
    # Çete lideri Kaan: kendinden emin, biraz kabadayı bir 11 yaş çocuğu
    "kaan": {"pitch": 10.5, "formant": 3.0, "expr": 1.25, "length": 0.95, "noise": 0.75, "noise_w": 0.9},
    # Mert: heyecanlı, hızlı konuşan küçük çete üyesi
    "mert": {"pitch": 13.0, "formant": 4.0, "expr": 1.45, "length": 0.86, "noise": 0.8, "noise_w": 1.0},
    # Ozan: hayalperest, ağır ağır konuşan
    "ozan": {"pitch": 8.5, "formant": 2.5, "expr": 1.1, "length": 1.18, "noise": 0.6, "noise_w": 0.7},
    # Pamuk: tatlı, minik kardan adam
    "pamuk": {"pitch": 15.0, "formant": 5.0, "expr": 1.35, "length": 0.97, "noise": 0.7, "noise_w": 0.8},
}

# Sahnelerin replikleri: (dosya adı, konuşan, metin). Metin sahne kodunda da yorum olarak durur.
SCENES = {
    "cete": [
        ("01_kaan", "kaan", "Demek bahçenin yeni kahramanı sensin, ha?"),
        ("02_mert", "mert", "Patron! İşte bu! Kar Kralı'nı bile yendi!"),
        ("03_kaan", "kaan", "Buz Profesörü bize söz verdi. Okul donarsa ders yok, sınav yok, ödev yok!"),
        ("04_ozan", "ozan", "Hiç ödev yok... Bütün gün teneffüs..."),
        ("05_pamuk", "pamuk", "Ama kış hiç bitmezse bahar gelmez. Yaz tatili de gelmez!"),
        ("06_mert", "mert", "Ne? Yaz tatili de mi gelmeyecek?"),
        ("07_ozan", "ozan", "Dondurma da yok mu yani?"),
        ("08_kaan", "kaan", "Olsun! Önce kartopu düellosu! Kazanan haklı sayılır!"),
        ("09_kaan", "kaan", "Hadi çocuklar, kar kalelerine!"),
    ],
}

# Uzaktan gelen çocuk sesleri (bahçe ortam sesi için, kısık ve yankılı)
WALLA = ["Hadi!", "Yakala!", "Kartopu!", "Hey!", "Benim sıram!", "Kaç!", "Ha ha ha!", "Buraya at!",
         "Vurdum!", "Kaçırdın!", "Çabuk!", "Yaşasın!"]


def semis(x):
    return 2.0 ** (x / 12.0)


def piper(text, out_wav, v):
    subprocess.run(
        [sys.executable, "-m", "piper", "-m", MODEL, "-f", out_wav,
         "--length-scale", str(v["length"]), "--noise-scale", str(v["noise"]),
         "--noise-w-scale", str(v["noise_w"]), "--sentence-silence", "0.15"],
        input=text.encode("utf-8"), check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def read_wav(path):
    with wave.open(path) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float64) / 32768.0
        return x, w.getframerate()


def write_wav(path, x, sr=SR):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())


def world_voice(inp, out, v):
    """WORLD ile karakter sesi: perdeyi kaydır, tonlamayı canlandır, tınıyı (zarfı) ölçekle."""
    x, sr = read_wav(inp)
    f0, t = pyworld.harvest(x, sr, f0_floor=60.0, f0_ceil=400.0)
    sp = pyworld.cheaptrick(x, f0, t, sr)
    ap = pyworld.d4c(x, f0, t, sr)
    voiced = f0 > 0
    if voiced.any():
        logf = np.log(f0[voiced])
        mean = logf.mean()
        f0[voiced] = np.exp(mean + (logf - mean) * v.get("expr", 1.0)) * semis(v["pitch"])
    k = semis(v["formant"])
    n = sp.shape[1]
    src = np.arange(n) / k
    sp2 = np.array([np.interp(src, np.arange(n), row) for row in sp])
    ap2 = np.array([np.interp(src, np.arange(n), row) for row in ap])
    y = pyworld.synthesize(f0, np.ascontiguousarray(sp2), np.ascontiguousarray(ap2), sr)
    write_wav(out, y / (np.max(np.abs(y)) + 1e-9) * 0.9, sr)


def voice_filter(v, extra=""):
    chain = [
        # Başta ve sonda sessizliği kırp
        "silenceremove=start_periods=1:start_threshold=-48dB",
        "areverse", "silenceremove=start_periods=1:start_threshold=-48dB", "areverse",
        "highpass=f=110", "lowpass=f=9000",
        # Sıcaklık ve netlik
        "equalizer=f=250:t=q:w=1.0:g=-2", "equalizer=f=3200:t=q:w=1.2:g=2.5",
        # Hafif açık hava yankısı (okul duvarından geri seken ses)
        "aecho=0.9:0.5:38|71:0.12|0.06",
    ]
    if extra:
        chain.append(extra)
    chain += ["loudnorm=I=-17:TP=-1.5:LRA=9", "apad=pad_dur=0.12"]
    return ",".join(chain)


def render_line(text, who, out_path):
    v = VOICES[who]
    with tempfile.TemporaryDirectory() as td:
        raw = os.path.join(td, "raw.wav")
        piper(text, raw, v)
        conv = os.path.join(td, "conv.wav")
        world_voice(raw, conv, v)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", conv, "-af", voice_filter(v),
                        "-ar", str(SR), "-ac", "1", "-c:a", "libvorbis", "-q:a", "5", out_path], check=True)
    print(f"{os.path.relpath(out_path, ROOT)}  ({who}) {text}")


def render_walla(out_path, dur=24.0):
    """Uzaktan teneffüs uğultusu: rastgele çocuk sesleri, kısık, boğuk ve yankılı; döngüye uygun."""
    rnd = random.Random(9)
    n = int(SR * dur)
    mix = np.zeros(n)
    with tempfile.TemporaryDirectory() as td:
        for i in range(26):
            text = rnd.choice(WALLA)
            v = {"pitch": rnd.uniform(9.0, 15.0), "formant": rnd.uniform(2.5, 5.0), "expr": 1.4,
                 "length": rnd.uniform(0.8, 1.1), "noise": 0.8, "noise_w": 1.0}
            raw = os.path.join(td, f"r{i}.wav")
            proc = os.path.join(td, f"p{i}.wav")
            piper(text, raw, v)
            world_voice(raw, proc, v)
            x, _ = read_wav(proc)
            x = x / (np.max(np.abs(x)) + 1e-9) * rnd.uniform(0.35, 1.0)
            start = rnd.randint(0, n - 1)
            # Döngü: sona taşan kısım başa sarılır
            for k in range(len(x)):
                mix[(start + k) % n] += x[k]
        tmp = os.path.join(td, "mix.wav")
        write_wav(tmp, mix / (np.max(np.abs(mix)) + 1e-9) * 0.8)
        # Uzaklık: boğuk (alçak geçiren) ve yankılı
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-af",
                        "lowpass=f=1800,highpass=f=200,aecho=0.8:0.7:120|230|370:0.35|0.25|0.15,volume=0.6",
                        "-t", str(dur), "-ar", str(SR), "-ac", "1", "-c:a", "libvorbis", "-q:a", "3", out_path], check=True)
    print(f"{os.path.relpath(out_path, ROOT)}  (uzaktan çocuk sesleri)")


def main():
    if not os.path.exists(MODEL):
        sys.exit(f"Ses modeli bulunamadı: {MODEL}\n(Kurulum için bu dosyanın başındaki açıklamaya bak.)")
    args = sys.argv[1:]
    which = [a for a in args if a in SCENES] if args else list(SCENES.keys())
    for scene in which:
        d = os.path.join(OUT, scene)
        os.makedirs(d, exist_ok=True)
        for name, who, text in SCENES[scene]:
            render_line(text, who, os.path.join(d, name + ".ogg"))
    if not args or "walla" in args:
        render_walla(os.path.join(ROOT, "assets", "audio", "amb_cocuklar.ogg"))


if __name__ == "__main__":
    main()
