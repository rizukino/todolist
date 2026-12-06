"""Suara latar Fokus untuk Beres, disintesis dari nol (tanpa rekaman).

Setiap loop dibuat periodik sempurna: noise difilter di domain frekuensi (FFT melingkar),
modulasi memakai jumlah siklus bulat, kejadian (tetes, kicau, denting) ditaruh modulo panjang loop,
dan gema dibuat dengan konvolusi melingkar. Jadi ujung dan awal file menyambung tanpa klik.

Pakai: python3 gen_ambient.py <folder keluaran>
"""

import os
import subprocess
import sys

import numpy as np

SR = 44100
DUR = 48  # detik
N = SR * DUR
rng = np.random.default_rng(20261206)
t = np.arange(N) / SR
freqs = np.fft.rfftfreq(N, 1 / SR)


def shaped_noise(gain_fn, seed=None):
    """Noise putih yang spektrumnya dibentuk gain_fn(freqs); hasilnya periodik di N."""
    r = np.random.default_rng(seed) if seed is not None else rng
    spec = np.fft.rfft(r.standard_normal(N))
    g = gain_fn(np.maximum(freqs, 1.0))
    g[0] = 0
    out = np.fft.irfft(spec * g, N)
    return out / (np.std(out) + 1e-12)


def band(lo, hi, slope=2.0):
    def f(fr):
        return 1 / np.sqrt(1 + (lo / fr) ** (2 * slope)) / np.sqrt(1 + (fr / hi) ** (2 * slope))

    return f


def pink(fr):
    return 1 / np.sqrt(fr)


def brown(fr):
    return 1 / fr


def periodic_lfo(cycles_list, depth=1.0, seed=0):
    """Gelombang lambat periodik: jumlah beberapa sinus dengan siklus bulat per loop."""
    r = np.random.default_rng(seed)
    x = np.zeros(N)
    for c in cycles_list:
        x += np.sin(2 * np.pi * c * t / DUR + r.uniform(0, 2 * np.pi)) / len(cycles_list)
    return 1 + depth * x


def place(buf, ev, start):
    """Tambahkan kejadian ev ke buf mulai sampel start, membungkus ke awal (melingkar)."""
    idx = (start + np.arange(len(ev))) % N
    np.add.at(buf, idx, ev)


def circ_reverb(x, rt=1.2, pre=0.012, wet=0.35, tone=6000, seed=1):
    """Gema sederhana: konvolusi melingkar dengan ekor noise yang meluruh."""
    r = np.random.default_rng(seed)
    L = int(rt * SR)
    ir = np.zeros(N)
    tail = r.standard_normal(L) * np.exp(-6.9 * np.arange(L) / L)
    # ekor makin gelap
    spec = np.fft.rfft(np.pad(tail, (0, N - L)))
    spec *= 1 / np.sqrt(1 + (freqs / tone) ** 2)
    tail = np.fft.irfft(spec, N)[:L]
    p = int(pre * SR)
    ir[p : p + L] = tail
    ir /= np.sqrt(np.sum(ir**2)) + 1e-12
    y = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir), N)
    return (1 - wet) * x + wet * y * (np.std(x) / (np.std(y) + 1e-12))


def finish(x, rms_db=-21.0, peak=0.89):
    x = x - np.mean(x)
    x *= 10 ** (rms_db / 20) / (np.sqrt(np.mean(x**2)) + 1e-12)
    # pembatas lunak: hampir linear di level normal, hanya meredam puncak
    x = peak * np.tanh(x / peak)
    return np.clip(x, -0.99, 0.99)


# ----------------------------------------------------------------------------- hujan
def rain():
    # desis hujan rapat + gemuruh jauh, naik turun pelan
    hiss = shaped_noise(lambda f: band(500, 9000, 1.5)(f) * (f / 2000) ** -0.25, seed=11)
    body = shaped_noise(lambda f: band(150, 1800, 1.5)(f) * pink(f), seed=12)
    rumble = shaped_noise(lambda f: band(30, 220, 2)(f), seed=13)
    swell = periodic_lfo([2, 3, 5], depth=0.25, seed=3)
    x = 0.55 * hiss * swell + 0.35 * body * periodic_lfo([1, 4], 0.2, 4) + 0.25 * rumble

    # tetes kecil: letupan pendek berfrekuensi tinggi
    drops = np.zeros(N)
    n_drops = int(DUR * 55)
    for _ in range(n_drops):
        L = rng.integers(60, 260)
        env = np.exp(-np.arange(L) / (L / 5))
        ev = rng.standard_normal(L) * env * rng.uniform(0.2, 1.0) ** 2
        place(drops, ev, rng.integers(0, N))
    drops = np.fft.irfft(np.fft.rfft(drops) * band(1800, 11000, 1.5)(np.maximum(freqs, 1)), N)
    drops /= np.std(drops) + 1e-12

    # tetes di atap/daun: "plip" bernada, jarang
    plips = np.zeros(N)
    for _ in range(int(DUR * 4)):
        L = int(SR * 0.05)
        tt = np.arange(L) / SR
        f0 = rng.uniform(1400, 3200)
        ev = np.sin(2 * np.pi * (f0 * tt + 900 * tt * tt * 20)) * np.exp(-tt / 0.010) * rng.uniform(0.1, 0.5)
        place(plips, ev, rng.integers(0, N))
    plips /= np.std(plips) + 1e-12

    x = x + 0.32 * drops + 0.10 * plips
    x = circ_reverb(x, rt=0.9, wet=0.25, tone=5000, seed=5)
    return finish(x, -22)


# ----------------------------------------------------------------------------- ombak
def waves():
    dark = shaped_noise(lambda f: band(40, 700, 1.2)(f) * pink(f), seed=21)
    bright = shaped_noise(lambda f: band(300, 7000, 1.2)(f) * (f / 1000) ** -0.4, seed=22)
    # 5 gelombang per 48 detik dengan panjang dan kekuatan berbeda; total tetap periodik
    lengths = np.array([10.5, 8.5, 10.0, 9.0, 10.0])
    lengths *= DUR / lengths.sum()
    env = np.zeros(N)
    crest = np.zeros(N)
    start = 0.0
    for L, a in zip(lengths, [1.0, 0.75, 0.9, 0.65, 0.85]):
        s = int(start * SR)
        n = int(L * SR) + int(4 * SR)  # ekor menimpa awal gelombang berikutnya
        tt = np.arange(n) / SR
        rise = 0.38 * L
        e = np.where(tt < rise, (tt / rise) ** 2.2, np.exp(-(tt - rise) / (0.30 * L)))
        # puncak pecah dengan serangan halus (0,6 s), bukan lompatan
        att = np.clip((tt - (rise - 0.6)) / 0.6, 0, 1) ** 2
        c = att * np.where(tt < rise, 1, np.exp(-(tt - rise) / 0.9))
        place(env, a * e, s)
        place(crest, a * c, s)
        start += L
    env = 0.18 + env / env.max()
    crest = crest / crest.max()
    # air surut: desis berbutir saat ombak mundur
    fizz = shaped_noise(lambda f: band(2500, 12000, 1.5)(f), seed=23)
    grains = np.abs(shaped_noise(lambda f: band(8, 40, 1)(f), seed=24))
    recede = np.roll(np.clip(env - 0.5, 0, None), int(1.5 * SR))
    x = 0.7 * dark * env + 0.45 * bright * env * (0.3 + 0.9 * crest) + 0.18 * fizz * grains * recede
    x = circ_reverb(x, rt=1.6, wet=0.3, tone=4000, seed=6)
    return finish(x, -21)


# ----------------------------------------------------------------------------- hutan
def bird_call(kind):
    """Kicau buatan: sapuan frekuensi pendek dengan sedikit harmonik."""
    notes = []
    if kind == 0:  # siulan naik-turun 3–5 nada
        for _ in range(rng.integers(3, 6)):
            notes.append((rng.uniform(0.06, 0.14), rng.uniform(2600, 3600), rng.uniform(-1500, 1500)))
    elif kind == 1:  # cicit cepat berulang
        f = rng.uniform(4200, 5600)
        for _ in range(rng.integers(5, 10)):
            notes.append((0.035, f, -2500))
    elif kind == 2:  # "tuu-wiit" panjang
        notes = [(0.28, rng.uniform(1800, 2300), 300), (0.32, rng.uniform(2400, 2900), 1400)]
    else:  # trill
        f = rng.uniform(3000, 4200)
        for _ in range(rng.integers(8, 16)):
            notes.append((0.025, f + rng.uniform(-80, 80), 600))
    out = []
    for dur, f0, sweep in notes:
        L = int(dur * SR)
        tt = np.arange(L) / SR
        ph = 2 * np.pi * (f0 * tt + 0.5 * sweep / dur * tt * tt)
        vib = 1 + 0.004 * np.sin(2 * np.pi * 28 * tt)
        sig = np.sin(ph * vib) + 0.18 * np.sin(2 * ph * vib)
        env = np.sin(np.pi * np.arange(L) / L) ** 1.5
        out.append(sig * env)
        out.append(np.zeros(int(SR * rng.uniform(0.02, 0.07))))
    return np.concatenate(out)


def forest():
    wind = shaped_noise(lambda f: band(60, 900, 1.3)(f) * pink(f), seed=31)
    gust = periodic_lfo([1, 2, 3, 7], depth=0.55, seed=7)
    leaves = shaped_noise(lambda f: band(1500, 8000, 1.5)(f), seed=32)
    flutter = np.clip(shaped_noise(lambda f: band(2, 12, 1)(f), seed=33), 0, None)
    x = 0.55 * wind * gust + 0.16 * leaves * flutter * (gust - 0.4).clip(0)

    birds_near = np.zeros(N)
    birds_far = np.zeros(N)
    # tiap "burung" punya pola sendiri dan berkicau beberapa kali di loop
    for b in range(7):
        kind = b % 4
        reps = rng.integers(3, 7)
        far = b >= 4
        base = rng.integers(0, N)
        for _ in range(reps):
            call = bird_call(kind) * rng.uniform(0.5, 1.0)
            place(birds_far if far else birds_near, call, (base + rng.integers(0, N)) % N)
    near = circ_reverb(birds_near, rt=1.4, wet=0.35, tone=7000, seed=8)
    farr = circ_reverb(birds_far, rt=2.0, wet=0.7, tone=3500, seed=9)
    s = np.std(x)
    x = x + 0.32 * s * near / (np.std(near) + 1e-12) + 0.22 * s * farr / (np.std(farr) + 1e-12)
    return finish(x, -23)


# ----------------------------------------------------------------------------- kafe
VOWELS = [  # formant (F1, F2, F3) kasar
    (730, 1090, 2440),
    (270, 2290, 3010),
    (300, 870, 2240),
    (530, 1840, 2480),
    (570, 840, 2410),
]


def syllable(f0, dur):
    L = int(dur * SR)
    tt = np.arange(L) / SR
    F = VOWELS[rng.integers(0, len(VOWELS))]
    contour = f0 * (1 + rng.uniform(-0.12, 0.12) * tt / dur)
    phase = 2 * np.pi * np.cumsum(contour) / SR
    sig = np.zeros(L)
    for h in range(1, int(3500 / f0)):
        fh = h * f0
        amp = sum(np.exp(-(((fh - fm) / (90 + 0.08 * fm)) ** 2)) for fm in F) / h**0.6
        if amp > 0.01:
            sig += amp * np.sin(h * phase)
    att = int(0.02 * SR)
    env = np.ones(L)
    env[:att] = np.linspace(0, 1, att)
    env[-att:] = np.linspace(1, 0, att)
    # konsonan: sedikit desis di awal suku kata
    cons = rng.standard_normal(att) * np.linspace(0.4, 0, att) * rng.uniform(0, 1)
    sig[:att] += cons
    return sig * env


def cafe():
    room = shaped_noise(lambda f: band(80, 1200, 1.2)(f) * pink(f), seed=41)
    babble = np.zeros(N)
    for v in range(14):
        f0 = rng.uniform(95, 140) if v % 2 else rng.uniform(170, 240)
        pos = rng.integers(0, N)
        gain = rng.uniform(0.35, 1.0)
        spoken = 0
        while spoken < DUR * rng.uniform(0.35, 0.55):
            phrase = rng.uniform(1.0, 3.2)
            p_t = 0.0
            while p_t < phrase:
                d = rng.uniform(0.11, 0.26)
                place(babble, gain * syllable(f0 * rng.uniform(0.9, 1.15), d), (pos + int(p_t * SR)) % N)
                p_t += d + rng.uniform(0.0, 0.05)
            spoken += phrase
            pos = (pos + int((phrase + rng.uniform(0.6, 3.5)) * SR)) % N
    # jauhkan dan kaburkan supaya terdengar sebagai keramaian, bukan kata-kata
    babble = np.fft.irfft(np.fft.rfft(babble) * band(150, 2600, 1.5)(np.maximum(freqs, 1)), N)
    babble = circ_reverb(babble, rt=1.3, wet=0.6, tone=3000, seed=10)
    babble /= np.std(babble) + 1e-12

    clinks = np.zeros(N)
    for _ in range(int(DUR * 0.45)):
        L = int(0.6 * SR)
        tt = np.arange(L) / SR
        base = rng.uniform(2300, 3400)
        ev = sum(a * np.sin(2 * np.pi * base * r * tt) * np.exp(-tt / d) for r, a, d in [(1, 1, 0.18), (2.32, 0.6, 0.09), (4.25, 0.35, 0.05)])
        hit = ev * rng.uniform(0.2, 0.8)
        place(clinks, hit, rng.integers(0, N))
        if rng.uniform() < 0.4:  # denting kedua (sendok di cangkir)
            place(clinks, hit * 0.6, rng.integers(0, N))
    clinks = circ_reverb(clinks, rt=1.0, wet=0.4, tone=6000, seed=11)
    clinks /= np.std(clinks) + 1e-12

    x = 0.62 * babble + 0.35 * room + 0.10 * clinks
    return finish(x, -23)


def write(name, x, out):
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    raw = os.path.join(out, f"{name}.raw")
    with open(raw, "wb") as f:
        f.write(pcm)
    mp3 = os.path.join(out, f"{name}.mp3")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", raw, "-c:a", "libmp3lame", "-b:a", "48k", mp3],
        check=True,
    )
    ogg = os.path.join(out, f"{name}.ogg")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", raw, "-c:a", "libvorbis", "-q:a", "1", ogg],
        check=True,
    )
    wav = os.path.join(out, f"{name}.wav")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", raw, wav], check=True)
    os.remove(raw)
    rms = 20 * np.log10(np.sqrt(np.mean(x**2)))
    seam = abs(x[0] - x[-1])
    print(f"{name}: rms {rms:.1f} dBFS, puncak {np.max(np.abs(x)):.2f}, lompatan sambungan {seam:.4f}, mp3 {os.path.getsize(mp3) // 1024} KB, ogg {os.path.getsize(ogg) // 1024} KB")


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    which = sys.argv[2:] or ["hujan", "ombak", "hutan", "kafe"]
    fns = {"hujan": rain, "ombak": waves, "hutan": forest, "kafe": cafe}
    for k in which:
        write(k, fns[k](), out)
