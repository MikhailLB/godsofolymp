"""Generate small procedural SFX (wav) for Gods of Olymp."""
import math
import os
import struct
import wave

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
os.makedirs(OUT, exist_ok=True)


def write_wav(name, samples):
    path = os.path.join(OUT, name)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames += struct.pack("<h", int(v * 32767))
        w.writeframes(bytes(frames))
    print("wrote", name, len(samples), "samples")


def env(i, n, attack=0.01, release=0.3):
    t = i / n
    a = attack
    r = release
    if t < a:
        return t / a
    if t > 1 - r:
        return max(0.0, (1 - t) / r)
    return 1.0


def tone(freq, dur, vol=0.5, kind="sine", attack=0.005, release=0.4, fm=0.0, fmfreq=0.0):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        f = freq + fm * math.sin(2 * math.pi * fmfreq * t)
        ph = 2 * math.pi * f * t
        if kind == "sine":
            v = math.sin(ph)
        elif kind == "square":
            v = 1.0 if math.sin(ph) >= 0 else -1.0
        elif kind == "saw":
            v = 2 * ((f * t) % 1.0) - 1.0
        elif kind == "tri":
            v = 2 * abs(2 * ((f * t) % 1.0) - 1) - 1
        else:
            v = math.sin(ph)
        out.append(v * vol * env(i, n, attack, release))
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for tr in tracks:
        for i, s in enumerate(tr):
            out[i] += s
    return out


def noise(dur, vol=0.5, attack=0.001, release=0.5, lp=0.0):
    import random
    n = int(SR * dur)
    out = []
    prev = 0.0
    for i in range(n):
        r = random.uniform(-1, 1)
        if lp > 0:
            prev = prev + (r - prev) * lp
            r = prev
        out.append(r * vol * env(i, n, attack, release))
    return out


def sweep(f0, f1, dur, vol=0.5, kind="sine", attack=0.01, release=0.2):
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t
        phase += 2 * math.pi * f / SR
        if kind == "saw":
            v = 2 * ((phase / (2 * math.pi)) % 1.0) - 1.0
        else:
            v = math.sin(phase)
        out.append(v * vol * env(i, n, attack, release))
    return out


# Gem smash: bright zap (high blip + quick noise)
write_wav("tap.wav", mix(
    sweep(900, 1500, 0.10, 0.35, "sine", 0.002, 0.6),
    noise(0.07, 0.18, 0.001, 0.7, lp=0.6),
))

# Coin: two-tone ding (classic)
coin = tone(988, 0.08, 0.4, "square", 0.002, 0.4) + tone(1319, 0.18, 0.4, "square", 0.002, 0.5)
write_wav("coin.wav", coin)

# Rock explosion: low noise burst + thump
write_wav("rock.wav", mix(
    noise(0.45, 0.5, 0.001, 0.9, lp=0.12),
    sweep(180, 40, 0.4, 0.45, "sine", 0.002, 0.8),
))

# Wrath unleash: rising power sweep + shimmer
write_wav("wrath.wav", mix(
    sweep(220, 1200, 0.7, 0.4, "saw", 0.02, 0.4),
    sweep(440, 2400, 0.7, 0.2, "sine", 0.02, 0.4),
))

# Button click
write_wav("button.wav", tone(660, 0.06, 0.3, "square", 0.002, 0.5))

# Unlock / reward arpeggio
arp = []
for f in [523, 659, 784, 1047]:
    arp += tone(f, 0.12, 0.35, "square", 0.003, 0.4)
write_wav("unlock.wav", arp)

# Game over: descending
go = []
for f in [659, 523, 392, 262]:
    go += tone(f, 0.18, 0.35, "tri", 0.005, 0.4)
write_wav("gameover.wav", go)

# Miss / life lost soft
write_wav("miss.wav", sweep(500, 120, 0.25, 0.3, "tri", 0.005, 0.6))

print("done")
