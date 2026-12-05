"""Procedural sound effects for AlienHellRift (numpy + wave, no samples used).
    python3 tools/audio/gen_sfx.py      # writes Assets/Audio/*.wav (22.05 kHz, 16 bit mono)
"""
import os, wave
import numpy as np

SR = 22050
rng = np.random.RandomState(7)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Assets', 'Audio')


def t_(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, r=None, curve=3.0):
    t = np.arange(n) / SR; d = n / SR
    r = r if r is not None else d
    e = np.minimum(1, t / max(a, 1e-4)) * np.exp(-curve * t / max(d, 1e-4))
    return e
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def sine(f, d, ph=0):
    f = np.broadcast_to(f, (int(SR * d),)) if np.isscalar(f) else f
    return np.sin(2 * np.pi * np.cumsum(f) / SR + ph)
def saw(f, d):
    f = np.full(int(SR * d), f) if np.isscalar(f) else f
    return 2 * ((np.cumsum(f) / SR) % 1) - 1
def square(f, d): return np.sign(sine(f, d))
def sweep(f0, f1, d, power=1.0):
    t = np.linspace(0, 1, int(SR * d)); return f0 + (f1 - f0) * t ** power
def lp(x, k):
    k = max(1, int(k)); return np.convolve(x, np.ones(k) / k, mode='same')
def hp(x, k): return x - lp(x, k)
def norm(x, peak=0.85): return x / (np.max(np.abs(x)) + 1e-9) * peak
def crush(x, bits): q = 2 ** bits; return np.round(x * q) / q
def fade(x, ms=4):
    n = int(SR * ms / 1000); x = x.copy(); x[-n:] *= np.linspace(1, 0, n); return x
def reverb(x, d=0.12, g=0.35):
    out = np.concatenate([x, np.zeros(int(SR * d * 3))])
    for i, k in enumerate((1, 1.7, 2.6)):
        s = int(SR * d * k); out[s:s + len(x)] += x * g ** (i + 1)
    return out


def shoot(f0=900, f1=150, d=0.14, body=0.6):
    n = int(SR * d)
    x = square(sweep(f0, f1, d, 0.5), d) * 0.5 + noise(d) * 0.5
    return x * env(n, 0.001, curve=7)
def shoot_heavy():
    d = 0.35; n = int(SR * d)
    x = sine(sweep(160, 40, d, 0.4), d) * 1.0 + lp(noise(d), 6) * 1.0
    return crush(x * env(n, 0.001, curve=5), 6)
def shoot_shotgun():
    d = 0.3; n = int(SR * d)
    return lp(noise(d), 3) * env(n, 0.001, curve=6) + sine(sweep(120, 50, d), d) * env(n, 0.001, curve=8) * 0.8
def shoot_laser():
    d = 0.18; n = int(SR * d)
    return sine(sweep(1800, 400, d, 0.6), d) * env(n, 0.001, curve=5) * 0.8
def melee_swing():
    d = 0.16; n = int(SR * d)
    x = hp(noise(d), 12) * np.sin(np.linspace(0, np.pi, n)) ** 1.5
    return lp(x, 3)
def hit_flesh():
    d = 0.14; n = int(SR * d)
    x = lp(noise(d), 5) * env(n, 0.001, curve=9) + sine(sweep(220, 70, d), d) * env(n, 0.001, curve=10)
    return x
def hit_crit():
    d = 0.22; n = int(SR * d)
    x = hit_flesh() if False else (lp(noise(d), 4) * env(n, 0.001, curve=7) + sine(sweep(300, 60, d), d) * env(n, 0.001, curve=7))
    return x + sine(sweep(1400, 900, d), d) * env(n, 0.001, curve=12) * 0.4
def splat():
    d = 0.25; n = int(SR * d)
    x = lp(noise(d), 9) * env(n, 0.002, curve=6)
    wet = hp(noise(d), 4) * env(n, 0.01, curve=14) * 0.5
    return x + wet + sine(sweep(140, 50, d), d) * env(n, 0.001, curve=9) * 0.7
def enemy_die():
    d = 0.4; n = int(SR * d)
    f = sweep(420, 70, d, 0.7) * (1 + 0.04 * sine(28, d))
    return (saw(f, d) * 0.5 + lp(noise(d), 4) * 0.4) * env(n, 0.003, curve=4.5)
def boss_die():
    d = 1.6; n = int(SR * d)
    x = saw(sweep(180, 25, d, 0.5) * (1 + 0.05 * sine(7, d)), d) * 0.6 + lp(noise(d), 12) * 0.7
    x *= env(n, 0.01, curve=2.2)
    return crush(x, 7)
def explosion():
    d = 0.7; n = int(SR * d)
    x = lp(noise(d), 14) * 1.0 + sine(sweep(90, 28, d, 0.4), d) * 1.1
    return crush(x * env(n, 0.002, curve=4), 7)
def moan(base=110, d=0.9, wob=5, vow=0):
    n = int(SR * d)
    f = base * (1 + 0.06 * sine(wob, d)) * (1 + 0.25 * np.sin(np.linspace(0, np.pi, n)) * 0.4)
    x = saw(f, d)
    # crude formants
    formants = [(600, 0.5), (900, 0.3)] if vow == 0 else [(400, 0.5), (1700, 0.3)]
    y = np.zeros(n)
    for fc, g in formants:
        k = int(SR / fc / 2)
        y += hp(lp(x, max(1, int(SR / (fc * 0.6)))), max(2, int(SR / (fc * 2.2)))) * g
    y += x * 0.3
    amp = np.sin(np.linspace(0, np.pi, n)) ** 0.8
    return y * amp * (1 + 0.15 * noise(d))
def growl():
    d = 0.7; n = int(SR * d)
    f = 70 * (1 + 0.15 * sine(18, d))
    x = square(f, d) * (0.6 + 0.4 * sine(35, d)) + lp(noise(d), 3) * 0.3
    return lp(x, 3) * np.sin(np.linspace(0, np.pi, n)) ** 0.6
def boss_roar():
    d = 1.6; n = int(SR * d)
    f = sweep(60, 120, d, 0.6) * (1 + 0.08 * sine(11, d))
    x = saw(f, d) * 0.7 + square(f * 0.5, d) * 0.5 + lp(noise(d), 4) * 0.4
    return crush(lp(x, 2) * np.sin(np.linspace(0, np.pi, n)) ** 0.5, 7)
def spawn():
    d = 0.3; n = int(SR * d)
    return sine(sweep(120, 360, d, 1.5), d) * np.sin(np.linspace(0, np.pi, n)) * 0.7 + lp(noise(d), 8) * 0.2 * env(n, 0.01, curve=3)
def player_hurt():
    d = 0.3; n = int(SR * d)
    return (square(sweep(300, 90, d), d) * 0.5 + lp(noise(d), 3) * 0.5) * env(n, 0.001, curve=6)
def player_die():
    d = 1.2; n = int(SR * d)
    x = saw(sweep(300, 30, d, 0.5), d) * 0.6 + lp(noise(d), 8) * 0.4
    return crush(x * env(n, 0.005, curve=3), 6)
def click():
    d = 0.06; n = int(SR * d)
    return (square(sweep(900, 600, d), d) * 0.5) * env(n, 0.001, curve=14)
def back():
    d = 0.08; n = int(SR * d)
    return (square(sweep(600, 380, d), d) * 0.5) * env(n, 0.001, curve=12)
def coin():
    d = 0.22; n = int(SR * d)
    a = square(np.full(n, 988.0), d)[:n // 3]
    b = square(np.full(n, 1319.0), d)
    x = np.concatenate([a * 0.6, b[len(a):]]) * env(n, 0.001, curve=7)
    return x
def buy():
    d = 0.3; n = int(SR * d)
    x = np.concatenate([square(np.full(n // 3, 660.0), 0.1)[:n // 3], square(np.full(n // 3, 880.0), 0.1)[:n // 3], square(np.full(n - 2 * (n // 3), 1175.0), d)[:n - 2 * (n // 3)]])
    return x * env(n, 0.001, curve=4) * 0.7
def denied():
    d = 0.2; n = int(SR * d)
    return square(np.concatenate([np.full(n // 2, 200.0), np.full(n - n // 2, 150.0)]), d) * env(n, 0.001, curve=5) * 0.6
def powerup():
    d = 0.55; n = int(SR * d)
    f = np.concatenate([np.full(n // 4, 440.0), np.full(n // 4, 554.0), np.full(n // 4, 659.0), np.full(n - 3 * (n // 4), 880.0)])
    return (sine(f, d) * 0.6 + square(f * 2, d) * 0.2) * env(n, 0.002, curve=2.5)
def levelup():
    d = 0.8; n = int(SR * d); k = n // 5
    f = np.concatenate([np.full(k, 392.0), np.full(k, 494.0), np.full(k, 587.0), np.full(k, 784.0), np.full(n - 4 * k, 988.0)])
    return (square(f, d) * 0.45 + sine(f, d) * 0.4) * env(n, 0.002, curve=2.0)
def wave_start():
    d = 0.7; n = int(SR * d)
    return (saw(sweep(80, 60, d), d) * 0.6 + sine(sweep(160, 120, d), d) * 0.5) * env(n, 0.01, curve=3)
def wave_end():
    d = 0.8; n = int(SR * d); k = n // 3
    f = np.concatenate([np.full(k, 330.0), np.full(k, 440.0), np.full(n - 2 * k, 659.0)])
    return (sine(f, d) * 0.6 + square(f, d) * 0.2) * env(n, 0.005, curve=2.5)
def portal_open():
    d = 2.2; n = int(SR * d)
    x = sine(sweep(60, 700, d, 2.0) * (1 + 0.05 * sine(9, d)), d) * 0.6 + lp(noise(d), 5) * 0.2 * np.linspace(0, 1, n)
    return x * np.sin(np.linspace(0, np.pi, n)) ** 0.6
def portal_hum():
    d = 1.0; n = int(SR * d)
    x = sine(np.full(n, 110.0) * (1 + 0.03 * sine(4, d)), d) * 0.6 + sine(np.full(n, 221.0), d) * 0.3
    return x * (0.7 + 0.3 * sine(2, d))
def heal():
    d = 0.35; n = int(SR * d)
    return sine(sweep(500, 900, d), d) * np.sin(np.linspace(0, np.pi, n)) * 0.7
def shield():
    d = 0.4; n = int(SR * d)
    return (sine(sweep(300, 150, d), d) * 0.6 + hp(noise(d), 6) * 0.2) * np.sin(np.linspace(0, np.pi, n)) ** 0.5
def victory():
    d = 1.6; n = int(SR * d)
    notes = [523, 659, 784, 1047, 784, 1047]
    k = n // len(notes); f = np.concatenate([np.full(k, float(x)) for x in notes] + [np.full(n - k * len(notes), 1047.0)])
    return (square(f, d) * 0.35 + sine(f, d) * 0.5) * env(n, 0.002, curve=1.6)
def defeat():
    d = 1.6; n = int(SR * d)
    notes = [330, 311, 294, 220]
    k = n // len(notes); f = np.concatenate([np.full(k, float(x)) for x in notes] + [np.full(n - k * len(notes), 220.0)])
    return (saw(f, d) * 0.4 + sine(f * 0.5, d) * 0.5) * env(n, 0.01, curve=1.8)


def portal_player():
    # spectacular arrival: exponential swell (rising whoosh + shimmer), bright pop at the opening, chime sparkle tail
    d = 1.6; n = int(SR * d); t = np.arange(n) / SR
    tp = 0.95
    rise = np.where(t < tp, (np.exp(5.0 * t / tp) - 1) / (np.exp(5.0) - 1), 0.0)
    f = 70 * (14.0 ** np.clip(t / tp, 0, 1))                      # exponential pitch rise 70 -> ~980 Hz
    body = sine(f * (1 + 0.02 * np.sin(2 * np.pi * 9 * t)), d) * 0.6 + sine(f * 2.01, d) * 0.25 + saw(f * 0.5, d) * 0.12
    air = hp(noise(d), 6) * 0.5 * rise
    sw = (body * rise) + air
    # pop + chime tail
    tt = np.clip(t - tp, 0, None); tail = (t >= tp) * np.exp(-tt * 3.2)
    chime = sum(sine(np.full(n, fr), d) * a for fr, a in ((587.3, 0.5), (880.0, 0.4), (1174.7, 0.3), (1760.0, 0.2)))
    pop = sine(sweep(900, 120, d, 0.2), d) * (t >= tp) * np.exp(-tt * 14) * 0.9
    x = sw + chime * tail * 0.6 + pop
    return x * np.minimum(1, (n - np.arange(n)) / (SR * 0.05))


def portal_enemy():
    # subtle: soft low swell with a wobble, small blip when the enemy steps out
    d = 1.0; n = int(SR * d); t = np.arange(n) / SR
    rise = (np.exp(4.0 * np.minimum(t / 0.85, 1)) - 1) / (np.exp(4.0) - 1)
    f = 140 * (2.6 ** np.clip(t / 0.85, 0, 1))
    x = sine(f * (1 + 0.04 * np.sin(2 * np.pi * 11 * t)), d) * 0.6 * rise + lp(noise(d), 4) * 0.25 * rise
    tt = np.clip(t - 0.85, 0, None)
    x += sine(np.full(n, 520.0), d) * (t >= 0.85) * np.exp(-tt * 30) * 0.5
    return x


NOTE = {'D3': 146.8, 'A3': 220.0, 'Bb3': 233.1, 'C4': 261.6, 'D4': 293.7, 'E4': 329.6, 'F4': 349.2, 'G4': 392.0, 'A4': 440.0}
TRANCE_MELODIES = [   # handpan phrases in D minor (kurd scale): (notes, final chord)
    (['D4', 'F4', 'E4', 'D4', 'C4', 'Bb3', 'A3'], ['D4', 'F4', 'A4']),
    (['A3', 'C4', 'D4', 'F4', 'E4', 'D4', 'C4', 'A3'], ['A3', 'D4', 'F4']),
    (['D4', 'E4', 'F4', 'A4', 'G4', 'F4', 'E4', 'D4'], ['D4', 'F4', 'A4']),
    (['F4', 'E4', 'D4', 'C4', 'D4', 'A3', 'Bb3', 'A3'], ['A3', 'C4', 'E4']),
    (['G4', 'F4', 'D4', 'E4', 'F4', 'D4', 'C4', 'D4'], ['D4', 'A4', 'F4']),
]


def trance(idx):
    notes, chord = TRANCE_MELODIES[idx]
    d = 3.0; n = int(SR * d); out = np.zeros(n)
    def pan(f, t0, vel=1.0, dec=2.6):
        s0 = int(t0 * SR); t = np.arange(n - s0) / SR
        tone = (np.sin(2 * np.pi * f * t * (1 + 0.012 * np.exp(-t * 18))) + 0.45 * np.sin(2 * np.pi * f * 2.0 * t)
                + 0.22 * np.sin(2 * np.pi * f * 3.0 * t) + 0.08 * np.sin(2 * np.pi * f * 4.2 * t))
        tone *= np.exp(-dec * t) * np.minimum(1.0, t * 900)
        out[s0:] += tone * vel
    pan(NOTE['D3'], 0.0, 0.18, 2.2)
    step = 2.2 / (len(notes) - 1)
    for i, nt in enumerate(notes):
        pan(NOTE[nt], 0.05 + i * step, 1.5 - 0.1 * (i % 2), 3.4)
    for nt in chord:
        pan(NOTE[nt], 0.05 + (len(notes) - 1) * step, 0.4, 1.6)
    out = out + 0.5 * np.roll(out, int(SR * 0.19)) + 0.3 * np.roll(out, int(SR * 0.37))
    return lp(out, 2) * env(n, 0.002, curve=0.5)


def power_trance(): return trance(0)
def power_charm():
    d = 1.0; n = int(SR * d)
    f = sweep(300, 900, d, 1.3) * (1 + 0.08 * sine(14, d))
    return (sine(f, d) * 0.6 + sine(f * 1.5, d) * 0.3) * np.sin(np.linspace(0, np.pi, n)) ** 0.7
def power_spin():
    d = 1.0; n = int(SR * d)
    x = hp(noise(d), 10) * (0.6 + 0.4 * sine(16, d)) * np.sin(np.linspace(0, np.pi, n))
    return x + sine(sweep(120, 260, d), d) * 0.4 * np.sin(np.linspace(0, np.pi, n))
def power_rap():
    # fast horror mumbling: ~13 syllables/s, formant-shaped growly voice, distorted
    d = 1.1; n = int(SR * d); out = np.zeros(n)
    r = np.random.default_rng(7)
    vowels = [(700, 1100), (400, 2000), (300, 800), (550, 900), (800, 1300), (350, 1700)]
    pos = 0.0
    while pos < d - 0.08:
        L = r.uniform(0.045, 0.085)
        f0 = r.uniform(80, 150)
        f1, f2 = vowels[r.integers(len(vowels))]
        t = np.arange(int(SR * L)) / SR
        sy = np.zeros_like(t)
        for h in range(1, 40):
            fh = f0 * h * (1 + 0.02 * np.sin(2 * np.pi * 30 * t))
            amp = np.exp(-((f0 * h - f1) / 160.0) ** 2) + 0.7 * np.exp(-((f0 * h - f2) / 260.0) ** 2) + 0.05 / h
            sy += amp * np.sin(2 * np.pi * np.cumsum(fh) / SR)
        sy *= np.sin(np.pi * t / L) ** 0.8
        if r.random() < 0.35:                      # consonant burst
            sy += 0.5 * hp(noise(L), 3) * np.exp(-t * 90)
        s0 = int(pos * SR)
        out[s0:s0 + len(sy)] += sy[: n - s0]
        pos += L * r.uniform(0.85, 1.15)
    out = norm(out) 
    out = np.tanh(out * 3.0)
    out = out + 0.25 * np.roll(out, int(SR * 0.035)) 
    sub = sine(55, d) * 0.25 * (np.sin(2 * np.pi * 6.5 * np.arange(n) / SR) > 0)
    return (out + sub) * env(n, 0.01, curve=1.2)
def voice(segs, gain=1.0, pitch=1.0, form=1.0, warble=0.0, ring=0.0):
    """tiny formant voice. segs: (dur, f1, f2, f0_start, f0_end, amp, noise) - formants glide between segments"""
    n_tot = int(sum(sg[0] for sg in segs) * SR)
    f1 = np.zeros(n_tot); f2 = np.zeros(n_tot); f0 = np.zeros(n_tot); amp = np.zeros(n_tot); nz = np.zeros(n_tot)
    p = 0
    for d, a1, a2, p0, p1, am, nzv in segs:
        n = int(d * SR)
        f1[p:p + n] = a1; f2[p:p + n] = a2
        f0[p:p + n] = np.linspace(p0, p1, n); amp[p:p + n] = am * np.sin(np.linspace(0.15, np.pi - 0.15, n)) ** 0.5
        nz[p:p + n] = nzv * np.exp(-np.arange(n) / (SR * 0.02))
        p += n
    k = 441
    sm = lambda x: np.convolve(x, np.ones(k) / k, mode='same')
    f1, f2, f0 = sm(f1) * form, sm(f2) * form, sm(f0) * pitch
    if warble > 0:
        f0 = f0 * (1 + warble * np.sin(2 * np.pi * 27 * np.arange(n_tot) / SR))
    ph = np.cumsum(f0) / SR
    out = np.zeros(n_tot)
    for h in range(1, 36):
        fh = h * f0
        w = np.exp(-((fh - f1) / 150.0) ** 2) + 0.6 * np.exp(-((fh - f2) / 250.0) ** 2) + 0.03 / h
        out += w * np.sin(2 * np.pi * h * ph)
    out *= amp
    out += hp(noise(n_tot / SR), 3) * nz * 0.7
    out = np.tanh(out / (np.max(np.abs(out)) + 1e-9) * 1.8)
    if ring > 0:
        out = out * (1 - ring + ring * np.sin(2 * np.pi * 95 * np.arange(n_tot) / SR))
    return out * gain * env(n_tot, 0.004, curve=1.2)


E, A_, U_, O_, I_ = (450, 2000), (800, 1300), (320, 800), (500, 900), (300, 2300)
def jrxd_hehe():
    # shrill alien giggle "hi-hi-hi", pitch dropping, warbling
    return voice([(0.05, 500, 1500, 260, 260, 0.0, 1.0), (0.10, E[0], E[1], 260, 230, 1.0, 0), (0.05, 500, 1500, 230, 230, 0.0, 1.0),
                  (0.10, E[0], E[1], 235, 205, 1.0, 0), (0.05, 500, 1500, 200, 200, 0.0, 1.0), (0.14, E[0], E[1], 205, 170, 1.0, 0)],
                 pitch=2.1, form=1.3, warble=0.07, ring=0.35)
def jrxd_welcome():
    # "weeel-come" in a thin, warbling alien voice
    return voice([(0.10, 300, 700, 130, 140, 0.8, 0), (0.18, 550, 1800, 140, 150, 1.0, 0), (0.07, 400, 1000, 150, 140, 0.6, 0),
                  (0.04, 600, 1500, 0, 0, 0.0, 1.0), (0.14, 520, 1150, 140, 125, 1.0, 0), (0.12, 280, 1000, 125, 110, 0.5, 0)],
                 pitch=2.3, form=1.25, warble=0.06, ring=0.3)
def donjimbo_yeah():
    # motivated "yeaaah!"
    return voice([(0.08, 300, 2300, 170, 200, 0.9, 0), (0.12, 600, 1900, 200, 260, 1.0, 0), (0.28, 800, 1300, 260, 215, 1.0, 0)], 1.0)
def donjimbo_woo():
    # "wooo!" rising
    return voice([(0.08, 300, 700, 180, 200, 0.8, 0), (0.35, 350, 800, 200, 330, 1.0, 0)], 1.0)


def blast():
    d = 0.35; n = int(SR * d)
    return crush((lp(noise(d), 7) + sine(sweep(110, 40, d), d)) * env(n, 0.001, curve=7), 7)


def power_inhale():
    """VMaschine's Soul Inhale: a long breath in that gets stronger, ghostly wails pulled along, a soft gulp"""
    r = np.random.default_rng(11)
    d = 1.0
    n = int(SR * d)
    t = np.arange(n) / SR
    breath = r.uniform(-1, 1, n)
    breath = hp(lp(breath, 3), 40)                       # airy band
    breath *= np.minimum(1, (t / 0.85) ** 1.6) * (t < 0.88)
    air = lp(r.uniform(-1, 1, n), 12) * np.minimum(1, (t / 0.8) ** 2) * 0.6 * (t < 0.88)
    wail = 0
    for k, (f0, f1) in enumerate(((880, 330), (1180, 420), (700, 260))):
        f = sweep(f0, f1, d, 0.7) * (1 + 0.025 * np.sin(2 * np.pi * (5 + k) * t))
        wail = wail + sine(f, d) * np.exp(-((t - 0.25 - k * 0.15) / 0.22) ** 2) * 0.22
    gulp = np.zeros(n)
    g = t_(0.12)
    s0 = int(SR * 0.86)
    gulp[s0:s0 + len(g)] = sine(sweep(180, 70, 0.12), 0.12) * np.exp(-g * 30)
    return breath * 0.8 + air + wail + gulp * 0.9


SOUNDS = {
    'jrxd_hehe': jrxd_hehe, 'jrxd_welcome': jrxd_welcome, 'donjimbo_yeah': donjimbo_yeah, 'donjimbo_woo': donjimbo_woo,
    'portal_player': portal_player, 'portal_enemy': portal_enemy, 'power_trance': power_trance, 'power_trance1': lambda: trance(1), 'power_trance2': lambda: trance(2), 'power_trance3': lambda: trance(3), 'power_trance4': lambda: trance(4), 'power_charm': power_charm, 'power_spin': power_spin, 'power_rap': power_rap, 'power_inhale': power_inhale, 'blast': blast,
    'shoot': lambda: shoot(), 'shoot2': lambda: shoot(1200, 220, 0.12), 'shoot_heavy': shoot_heavy,
    'shoot_shotgun': shoot_shotgun, 'shoot_laser': shoot_laser, 'melee_swing': melee_swing,
    'hit': hit_flesh, 'hit_crit': hit_crit, 'splat': splat, 'enemy_die': enemy_die, 'boss_die': boss_die, 'explosion': explosion,
    'moan1': lambda: moan(110, 0.9, 5, 0), 'moan2': lambda: moan(85, 1.1, 4, 1), 'moan3': lambda: moan(140, 0.7, 7, 0),
    'growl': growl, 'boss_roar': boss_roar, 'spawn': spawn,
    'player_hurt': player_hurt, 'player_die': player_die,
    'click': click, 'back': back, 'coin': coin, 'buy': buy, 'denied': denied,
    'powerup': powerup, 'levelup': levelup, 'wave_start': wave_start, 'wave_end': wave_end,
    'portal_open': portal_open, 'portal_hum': portal_hum, 'heal': heal, 'shield': shield,
    'victory': victory, 'defeat': defeat,
}


def write(name, x):
    x = norm(fade(x))
    x = reverb(x, 0.04, 0.2) if name.startswith(('moan', 'boss', 'growl', 'portal')) else x
    x = norm(x)
    path = os.path.join(OUT, name + '.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for k, fn in SOUNDS.items():
        write(k, fn())
    print(len(SOUNDS), 'sounds ->', os.path.abspath(OUT))
