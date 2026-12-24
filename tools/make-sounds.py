#!/usr/bin/python3 -I
"""Make the default sounds from plain sine waves, so no sound files have to be shipped.
  make-sounds.py <folder>     writes <name>.wav, leaving files that already exist alone"""
import array, math, os, sys, wave
RATE = 48000
# name: (seconds between notes, seconds a note rings, notes in Hz)
SOUNDS = {
    "login":      (.13, 1.1, (523.25, 659.25, 783.99, 1046.5, 1318.5)),
    "open":       (.05, .22, (783.99, 1046.5)),
    "close":      (.05, .20, (1046.5, 783.99)),
    "workspace":  (.04, .18, (659.25, 987.77)),
    "notify":     (.11, .60, (1046.5, 1318.5)),
    "screenshot": (.05, .10, (2093.0, 1568.0)),
    "plug":       (.10, .50, (587.33, 880.0)),
    "unplug":     (.10, .50, (880.0, 587.33)),
    "device":     (.08, .40, (659.25, 880.0, 1174.7)),
    "device-off": (.08, .40, (1174.7, 880.0, 659.25)),
    "on":         (.09, .60, (783.99, 987.77, 1174.7)),
}

def render(gap, ring, notes):
    out = [0.0] * (int(RATE * (gap * (len(notes) - 1) + ring)) + len(notes))
    for i, hz in enumerate(notes):
        first = int(RATE * gap * i)
        for n in range(int(RATE * ring)):
            t = n / RATE
            fade = min(1, t / .004) * math.exp(-5 * t / ring) * min(1, (ring - t) / .01)
            out[first + n] += fade * (math.sin(math.tau * hz * t) + .25 * math.sin(math.tau * 2 * hz * t))
    top = max(map(abs, out))
    return array.array("h", (int(16000 * v / top) for v in out))

def main(folder):
    os.makedirs(folder, exist_ok=True)
    for name, spec in SOUNDS.items():
        path = os.path.join(folder, name + ".wav")
        if os.path.exists(path): continue
        data = render(*spec)
        if sys.byteorder == "big": data.byteswap()
        with wave.open(path, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(data.tobytes())

if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    main(sys.argv[1])
