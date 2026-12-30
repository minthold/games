"""효과음과 배경 음악을 코드로 만든다 (외부 음원 없음). python3 tools/sfx_src/make.py"""
import os, wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "../../assets/sfx")
rng = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def env(d, a=0.005, curve=4.0):
    x = t(d)
    return np.minimum(1.0, x / a) * np.exp(-curve * x / d)
def tone(f, d, shape="sin"):
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(f, t(d).shape)) / SR
    return {"sin": np.sin(ph), "sq": np.sign(np.sin(ph)), "tri": 2 / np.pi * np.arcsin(np.sin(ph))}[shape]
def noise(d, lp=1.0):
    n = rng.uniform(-1, 1, int(SR * d))
    if lp < 1.0:
        out = np.zeros_like(n); acc = 0.0
        for i, v in enumerate(n):
            acc += lp * (v - acc); out[i] = acc
        n = out / max(1e-6, np.abs(out).max())
    return n
def save(name, x, vol=0.8):
    x = x / max(1e-6, np.abs(x).max()) * vol
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
def sweep(f0, f1, d): return np.linspace(f0, f1, int(SR * d))

save("throw", noise(0.16, 0.25) * env(0.16, 0.03, 3) + 0.3 * tone(sweep(500, 900, 0.16), 0.16) * env(0.16), 0.35)
save("burst", noise(0.3, 0.12) * env(0.3, 0.002, 6) + 0.8 * tone(sweep(180, 50, 0.3), 0.3) * env(0.3, 0.002, 5), 0.7)
save("glass", sum(tone(f, 0.22) * env(0.22, 0.001, 7) for f in (2100, 3170, 4300, 5200)) + noise(0.22) * env(0.22, 0.001, 14), 0.3)
save("kill", tone(sweep(700, 180, 0.14), 0.14, "tri") * env(0.14, 0.002, 4) + 0.4 * noise(0.14, 0.4) * env(0.14, 0.001, 9), 0.55)
save("chain", tone(880, 0.18, "tri") * env(0.18, 0.002, 5) + 0.6 * np.concatenate([np.zeros(int(SR * 0.05)), tone(1320, 0.13, "tri") * env(0.13, 0.002, 5)]), 0.5)
save("zap", tone(sweep(2400, 300, 0.18), 0.18, "sq") * (0.5 + 0.5 * noise(0.18)) * env(0.18, 0.001, 5), 0.3)
save("shatter", noise(0.35) * env(0.35, 0.001, 8) + sum(tone(f, 0.35) * env(0.35, 0.001, 9) for f in (2800, 3900, 5100)), 0.4)
save("hurt", tone(sweep(260, 90, 0.3), 0.3, "sq") * env(0.3, 0.003, 4) + 0.5 * noise(0.3, 0.2) * env(0.3, 0.002, 7), 0.6)
save("orb", tone(sweep(900, 1500, 0.09), 0.09) * env(0.09, 0.003, 4), 0.25)
save("dash", noise(0.22, 0.08) * env(0.22, 0.05, 3), 0.5)
save("click", tone(600, 0.05, "tri") * env(0.05, 0.001, 6), 0.4)
save("place", tone(sweep(300, 200, 0.09), 0.09, "tri") * env(0.09, 0.001, 5) + 0.3 * noise(0.09, 0.3) * env(0.09, 0.001, 12), 0.5)
save("merge", np.concatenate([tone(f, 0.09, "tri") * env(0.09, 0.002, 3) for f in (660, 880, 1320)]), 0.5)
save("buy", np.concatenate([tone(f, 0.07) * env(0.07, 0.002, 3) for f in (1320, 1760)]) , 0.45)
save("slam", tone(sweep(120, 35, 0.5), 0.5) * env(0.5, 0.002, 4) + noise(0.5, 0.05) * env(0.5, 0.002, 6), 0.9)
save("boss", tone(sweep(110, 70, 1.2), 1.2, "sq") * (0.6 + 0.4 * tone(11, 1.2)) * env(1.2, 0.15, 2.5) + 0.4 * noise(1.2, 0.03) * env(1.2, 0.2, 2), 0.7)
save("reward", np.concatenate([tone(f, 0.12, "tri") * env(0.12, 0.003, 2.5) for f in (523, 659, 784, 1047)]), 0.5)
save("lose", np.concatenate([tone(f, 0.28, "tri") * env(0.28, 0.005, 2.5) for f in (392, 349, 311, 233)]), 0.5)

# 음악: 느린 단조 오르골 + 낮은 지속음. 16마디, 끊김 없이 돈다.
BPM = 84; beat = 60 / BPM; bars = 16; total = int(SR * beat * 4 * bars)
mus = np.zeros(total + SR * 3)
def note(midi): return 440 * 2 ** ((midi - 69) / 12)
def pluck(midi, d=1.6, v=1.0):
    f = note(midi)
    return v * (tone(f, d) + 0.35 * tone(f * 2, d) + 0.15 * tone(f * 3.01, d)) * env(d, 0.002, 5)
def pad(midi, d, v):
    f = note(midi); x = t(d)
    e = np.minimum(1, x / 1.2) * np.minimum(1, (d - x) / 1.2)
    return v * (tone(f, d, "tri") + tone(f * 1.005, d, "tri")) * e
chords = [(45, [57, 60, 64]), (41, [53, 57, 60]), (48, [55, 60, 64]), (43, [55, 59, 62])] * 2 + [(45, [57, 60, 64]), (50, [57, 62, 65]), (40, [56, 59, 64]), (45, [57, 60, 64])] * 2
mel = [76, 72, 69, 72, 77, 72, 69, 65, 76, 72, 67, 72, 74, 71, 67, 62] * 2 + [76, 81, 72, 76, 77, 74, 69, 74, 76, 71, 68, 71, 72, 69, 64, 69] * 2
for b, (root, tri) in enumerate(chords):
    at = int(b * 4 * beat * SR)
    for m, v in ((root, 0.5), (root + 12, 0.25)):
        p = pad(m, 4 * beat + 1.0, v); mus[at:at + len(p)] += p
    for k in range(8):
        p = pluck(tri[[0, 1, 2, 1, 0, 2, 1, 2][k]] , 1.2, 0.22)
        a2 = at + int(k * beat / 2 * SR); mus[a2:a2 + len(p)] += p
    for k in range(4):
        m = mel[b * 4 + k]
        if (b * 4 + k) % 8 == 7: continue
        p = pluck(m, 2.0, 0.5); a2 = at + int(k * beat * SR); mus[a2:a2 + len(p)] += p
mus[:SR * 3] += mus[total:total + SR * 3]   # 꼬리를 앞에 접어 끊김 없이
save("music", mus[:total], 0.5)
os.system("cd %s && ffmpeg -loglevel error -y -i music.wav -c:a libvorbis -q:a 3 music.ogg && rm music.wav" % OUT)
