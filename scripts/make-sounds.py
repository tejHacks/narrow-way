#!/usr/bin/env python3
"""Makes every sound in the game from scratch (no samples, no libraries).

    python3 scripts/make-sounds.py

Writes assets/audio/*.wav, and music.m4a if ffmpeg is installed.
"""
import array
import math
import os
import random
import subprocess
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rnd = random.Random(7)


def silence(sec):
    return [0.0] * int(sec * SR)


def mix(dst, src, at=0.0, gain=1.0):
    i0 = int(at * SR)
    need = i0 + len(src)
    if need > len(dst):
        dst.extend([0.0] * (need - len(dst)))
    for i, v in enumerate(src):
        dst[i0 + i] += v * gain
    return dst


def env(n, a=0.005, d=None, curve=4.0):
    """Attack then exponential decay over n samples."""
    a_n = max(1, int(a * SR))
    out = []
    for i in range(n):
        if i < a_n:
            out.append(i / a_n)
        else:
            t = (i - a_n) / max(1, n - a_n)
            out.append(math.exp(-curve * t))
    return out


def tone(freq, sec, shape='sine', a=0.005, curve=4.0, glide=None, vib=0.0):
    n = int(sec * SR)
    e = env(n, a, curve=curve)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / n
        f = freq if glide is None else freq + (glide - freq) * t
        if vib:
            f *= 1 + vib * math.sin(2 * math.pi * 5.5 * i / SR)
        ph += f / SR
        p = ph % 1.0
        if shape == 'sine':
            v = math.sin(2 * math.pi * p)
        elif shape == 'tri':
            v = 4 * abs(p - 0.5) - 1
        elif shape == 'saw':
            v = 2 * p - 1
        else:
            v = 1.0 if p < 0.5 else -1.0
        out.append(v * e[i])
    return out


def noise(sec, a=0.002, curve=5.0):
    n = int(sec * SR)
    e = env(n, a, curve=curve)
    return [(rnd.random() * 2 - 1) * e[i] for i in range(n)]


def lowpass(x, cutoff, end=None):
    out = []
    y = 0.0
    n = len(x)
    for i, v in enumerate(x):
        c = cutoff if end is None else cutoff + (end - cutoff) * i / n
        k = 1 - math.exp(-2 * math.pi * c / SR)
        y += k * (v - y)
        out.append(y)
    return out


def highpass(x, cutoff):
    lp = lowpass(x, cutoff)
    return [a - b for a, b in zip(x, lp)]


def bandpass(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


def reverb(x, wet=0.25, tail=1.2):
    """A few feedback combs: a small stone room."""
    out = list(x) + [0.0] * int(tail * SR)
    res = [0.0] * len(out)
    for delay_ms, fb in ((29.7, 0.72), (37.1, 0.7), (41.1, 0.68), (43.7, 0.66)):
        d = int(delay_ms * SR / 1000)
        buf = [0.0] * len(out)
        for i in range(len(out)):
            v = out[i] + (buf[i - d] * fb if i >= d else 0.0)
            buf[i] = v
            res[i] += v * 0.25
    return [a * (1 - wet) + b * wet for a, b in zip(out, res)]


def pluck(freq, sec, bright=0.5, decay=0.996):
    """Karplus-Strong: an oud-ish plucked string."""
    n = int(sec * SR)
    period = max(2, int(SR / freq))
    buf = [(rnd.random() * 2 - 1) for _ in range(period)]
    buf = lowpass(buf, 1500 + 5000 * bright)
    out = []
    for i in range(n):
        v = buf[i % period]
        nxt = buf[(i + 1) % period]
        buf[i % period] = decay * 0.5 * (v + nxt)
        out.append(v)
    fade = int(0.02 * SR)
    for i in range(min(fade, n)):
        out[n - 1 - i] *= i / fade
    return out


def normalize(x, peak=0.89):
    m = max(1e-9, max(abs(v) for v in x))
    return [v * peak / m for v in x]


def save(name, x, peak=0.89):
    x = normalize(x, peak)
    data = array.array('h', [int(max(-1, min(1, v)) * 32767) for v in x])
    path = os.path.join(OUT, name + '.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    return path


def note(name):
    names = {'C': -9, 'Db': -8, 'D': -7, 'Eb': -6, 'E': -5, 'F': -4, 'F#': -3, 'G': -2, 'Ab': -1, 'A': 0, 'Bb': 1, 'B': 2}
    pitch, octave = name[:-1], int(name[-1])
    return 440 * 2 ** ((names[pitch] + (octave - 4) * 12) / 12)


# Sound effects.

def sfx():
    # Manna: a bell that climbs a pentatonic scale as you chain them.
    steps = [0, 2, 4, 7, 9, 12, 14, 16]
    for k, s in enumerate(steps):
        f = 784 * 2 ** (s / 12)
        x = tone(f, 0.32, curve=7)
        mix(x, tone(f * 2.76, 0.12, curve=10), gain=0.25)
        mix(x, tone(f * 2, 0.2, curve=8), gain=0.2)
        save(f'ding{k}', x, 0.6)

    x = tone(260, 0.16, glide=620, curve=3)
    mix(x, bandpass(noise(0.16, curve=3), 800, 3000), gain=0.35)
    save('jump', x, 0.55)

    save('slide', lowpass(noise(0.32, a=0.02, curve=3), 3000, 300), 0.5)

    x = tone(90, 0.14, glide=50, curve=6)
    mix(x, lowpass(noise(0.08), 900), gain=0.5)
    save('land', x, 0.45)

    x = tone(110, 0.22, glide=55, curve=5)
    mix(x, lowpass(noise(0.18, curve=6), 1200), gain=0.8)
    mix(x, tone(330, 0.2, 'square', glide=160, curve=5), gain=0.12)
    save('stumble', x, 0.8)

    x = lowpass(noise(0.7, curve=4), 2200, 300)
    mix(x, tone(70, 0.5, glide=35, curve=4), gain=1.2)
    save('crash', reverb(x, 0.3, 0.8), 0.9)

    x = lowpass(noise(0.22, curve=7), 3000)
    mix(x, tone(140, 0.15, glide=70, curve=7), gain=0.8)
    save('smash', x, 0.7)

    x = []
    for i, n in enumerate(['C6', 'E6', 'G6', 'C7', 'E7']):
        mix(x, tone(note(n), 0.35, curve=6), at=i * 0.055, gain=0.8)
        mix(x, tone(note(n) * 3, 0.1, curve=10), at=i * 0.055, gain=0.15)
    save('gift', reverb(x, 0.3, 0.6), 0.7)

    # Choir: detuned saws through a soft filter, slow swell.
    x = []
    for n in ['D4', 'A4', 'D5', 'F#5', 'A5']:
        for det in (-0.004, 0.0, 0.005):
            v = tone(note(n) * (1 + det), 1.9, 'saw', a=0.45, curve=2.2, vib=0.004)
            mix(x, lowpass(v, 1400), gain=0.25)
    save('choir', reverb(x, 0.45, 1.4), 0.75)

    # Ram's horn: a reedy note that bends up, then a higher call.
    x = []
    v = tone(220, 0.55, 'saw', a=0.06, curve=1.0, glide=330, vib=0.006)
    mix(x, lowpass(v, 1800), gain=1)
    v = tone(330, 1.1, 'saw', a=0.05, curve=2.0, vib=0.008)
    mix(x, lowpass(v, 2200), at=0.5, gain=1)
    mix(x, lowpass(noise(1.5, a=0.05, curve=2), 1200), gain=0.06)
    save('shofar', reverb(x, 0.35, 1.0), 0.8)

    # Thunder: a crack and a long rumble.
    x = highpass(noise(0.12, curve=8), 1500)
    r = lowpass(noise(2.6, a=0.08, curve=2.2), 160)
    r = [v * (0.6 + 0.4 * math.sin(i / SR * 9) ** 2) for i, v in enumerate(r)]
    mix(x, r, at=0.05, gain=3.5)
    save('thunder', x, 0.9)

    # Lion: growling noise with a rough low tone.
    n = noise(1.3, a=0.12, curve=2.5)
    g = lowpass(n, 600)
    g = [v * (0.7 + 0.3 * math.sin(2 * math.pi * 23 * i / SR)) for i, v in enumerate(g)]
    mix(g, lowpass(tone(120, 1.3, 'saw', a=0.1, curve=2.5, glide=80), 500), gain=0.6)
    save('roar', reverb(g, 0.25, 0.6), 0.85)

    x = []
    for i, n in enumerate(['G5', 'C6', 'E6']):
        mix(x, tone(note(n), 0.18, 'tri', curve=4), at=i * 0.12)
    mix(x, tone(note('G6'), 0.7, 'tri', curve=3, vib=0.006), at=0.36)
    mix(x, tone(note('C6'), 0.7, 'tri', curve=3), at=0.36, gain=0.6)
    save('fanfare', reverb(x, 0.3, 0.8), 0.7)

    x = bandpass(noise(0.25, a=0.03, curve=3), 600, 2500)
    mix(x, highpass(noise(0.03, curve=10), 2000), at=0.22, gain=0.9)
    save('sling', x, 0.6)

    save('spear', bandpass(noise(0.35, a=0.12, curve=2.5), 900, 3500), 0.6)

    x = tone(55, 0.9, glide=30, curve=4)
    mix(x, lowpass(noise(0.4, curve=5), 500), gain=0.9)
    save('stomp', reverb(x, 0.3, 0.6), 0.95)

    x = tone(70, 1.6, glide=28, curve=3)
    mix(x, lowpass(noise(1.6, a=0.01, curve=2.5), 700), gain=1.2)
    for k in range(6):
        mix(x, lowpass(noise(0.15, curve=6), 1500), at=0.3 + k * 0.13, gain=0.4)
    save('giantfall', reverb(x, 0.35, 1.0), 0.95)

    # Hooves: a gallop, three beats then a gap, with a rumble.
    x = lowpass(noise(1.4, a=0.2, curve=1.5), 200)
    x = [v * 1.8 for v in x]
    for bar in range(4):
        for k, off in enumerate((0, 0.07, 0.14)):
            hit = lowpass(noise(0.06, curve=9), 1800)
            mix(hit, tone(160 - k * 20, 0.06, curve=9), gain=0.6)
            mix(x, hit, at=bar * 0.33 + off, gain=0.9)
    save('hooves', x, 0.8)

    x = []
    for i, n in enumerate(['D5', 'F#5', 'A5', 'D6', 'F#6', 'A6', 'D7']):
        mix(x, pluck(note(n), 0.8, 0.8, 0.997), at=i * 0.06, gain=0.7)
    save('rise', reverb(x, 0.4, 1.0), 0.75)

    x = []
    for i, n in enumerate(['D5', 'A5', 'F#5', 'D6']):
        mix(x, pluck(note(n), 1.0, 0.7, 0.998), at=i * 0.09, gain=0.7)
    save('harp', reverb(x, 0.35, 1.0), 0.65)

    x = tone(1200, 0.4, curve=6)
    mix(x, tone(1870, 0.3, curve=8), gain=0.5)
    mix(x, highpass(noise(0.03, curve=10), 2500), gain=0.5)
    save('clang', reverb(x, 0.2, 0.4), 0.55)

    x = []
    for k in range(3):
        mix(x, lowpass(noise(0.5, a=0.15, curve=2), 900 + k * 300, 200), at=k * 0.2, gain=0.6)
    save('water', reverb(x, 0.3, 0.8), 0.7)


# Music: a loop in the Hijaz mode on D.

BPM = 104
EIGHTH = 60 / BPM / 2
BARS = 8

MELODY = [
    ('D4', 2), ('Eb4', 1), ('F#4', 1), ('G4', 2), ('F#4', 1), ('Eb4', 1),
    ('F#4', 2), ('G4', 1), ('A4', 1), ('A4', 4),
    ('Bb4', 1), ('A4', 1), ('G4', 1), ('F#4', 1), ('G4', 2), ('A4', 2),
    ('F#4', 1), ('Eb4', 1), ('D4', 2), ('D4', 4),
    ('A4', 2), ('C5', 1), ('Bb4', 1), ('A4', 2), ('G4', 2),
    ('A4', 1), ('Bb4', 1), ('A4', 1), ('G4', 1), ('F#4', 4),
    ('G4', 1), ('F#4', 1), ('Eb4', 1), ('F#4', 1), ('G4', 2), ('F#4', 2),
    ('Eb4', 2), ('D4', 6),
]

# Maqsum: dum tek - tek dum - tek -
GROOVE = ['D', 'T', '', 'T', 'D', '', 'T', '']


def dum():
    x = tone(95, 0.35, glide=55, curve=5)
    mix(x, lowpass(noise(0.05, curve=8), 600), gain=0.4)
    return x


def tek():
    x = bandpass(noise(0.07, curve=9), 2000, 6000)
    mix(x, tone(800, 0.04, curve=10), gain=0.2)
    return x


def jingle():
    return highpass(noise(0.09, a=0.004, curve=6), 6000)


def music():
    length = BARS * 8 * EIGHTH
    x = silence(length + 2.5)
    d, t, j = dum(), tek(), jingle()
    for bar in range(BARS):
        for k, hit in enumerate(GROOVE):
            at = (bar * 8 + k) * EIGHTH
            if hit == 'D':
                mix(x, d, at, 0.55)
            elif hit == 'T':
                mix(x, t, at, 0.3)
            if k % 2 == 1:
                mix(x, j, at, 0.12)
        if bar % 2 == 1:
            mix(x, t, (bar * 8 + 7.5) * EIGHTH, 0.25)
    # Drone on D and A.
    drone = []
    for f, g in ((note('D2'), 0.5), (note('A2'), 0.3), (note('D3'), 0.2)):
        v = tone(f, length, 'saw', a=0.5, curve=0.0001, vib=0.002)
        mix(drone, lowpass(v, 420), gain=g)
    mix(x, drone, 0, 0.45)
    # Oud melody, with tremolo on long notes.
    pos = 0
    for name, eighths in MELODY:
        f = note(name)
        if eighths >= 4:
            for k in range(eighths * 2):
                mix(x, pluck(f, EIGHTH * 1.2, 0.55, 0.995), (pos + k / 2) * EIGHTH, 0.8 if k else 1.1)
        else:
            mix(x, pluck(f, EIGHTH * eighths + 0.3, 0.6, 0.996), pos * EIGHTH, 1.1)
        pos += eighths
    x = reverb(x, 0.22, 0)
    # Wrap the tail round so the loop is seamless.
    n = int(length * SR)
    head, tail = x[:n], x[n:]
    for i, v in enumerate(tail[:n]):
        head[i] += v
    return head


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    sfx()
    path = save('music', music(), 0.8)
    try:
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', path, '-c:a', 'aac', '-b:a', '96k',
                        os.path.join(OUT, 'music.m4a')], check=True)
        os.remove(path)
    except (OSError, subprocess.CalledProcessError):
        pass
    print('sounds in', os.path.normpath(OUT))
