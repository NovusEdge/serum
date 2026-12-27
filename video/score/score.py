# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy>=2", "scipy>=1.14", "soundfile>=0.13"]
# ///
"""Synthesises the score for the release video from the picture's cue frames.

Usage: node score/cues.mjs | uv run score/score.py out/score-raw.wav
The output is unmastered; score/master.sh brings it to -14 LUFS / -1 dBTP.
"""
import json
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

SR = 48_000
rng = np.random.default_rng(7)

cues = json.load(sys.stdin)
fps, bpm, frames = cues["fps"], cues["bpm"], cues["frames"]
n = int(frames / fps * SR)
beat = 60 / bpm


def at(frame: float) -> int:
    # Hits peak one frame after their picture event: sound on the cut frame reads as early.
    return int((frame + 1) / fps * SR)


def lowpass(x, hz, order=2):
    return sosfilt(butter(order, hz, "low", fs=SR, output="sos"), x)


def highpass(x, hz, order=2):
    return sosfilt(butter(order, hz, "high", fs=SR, output="sos"), x)


def envelope(length, attack, release):
    a = int(attack * SR)
    env = np.exp(-np.arange(length) / (release * SR))
    env[:a] *= np.linspace(0, 1, a, endpoint=False)
    return env


def place(track, sound, start):
    end = min(len(track), start + len(sound))
    track[start:end] += sound[: end - start]


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


# A minor: Am F C G, one chord per bar (4 beats = 2 s at 120 BPM).
CHORDS = [[57, 60, 64], [53, 57, 60], [48, 55, 64], [55, 59, 62]]
bar = 4 * beat
t = np.arange(n) / SR

pad = np.zeros(n)
for b in range(int(np.ceil(n / (bar * SR)))):
    s, e = int(b * bar * SR), min(n, int((b + 1) * bar * SR))
    tt = t[s:e]
    chord = CHORDS[b % 4] if s < at(cues["end"]) else CHORDS[0]
    seg = np.zeros(e - s)
    for note in chord:
        for detune in (-0.07, 0.07):
            f = hz(note) * 2 ** (detune / 12)
            # Two detuned saws per note, rolled off hard: warmth without a buzz.
            seg += 2 * ((tt * f) % 1) - 1
    pad[s:e] = seg
pad = lowpass(pad, 900, 4)
pad += 0.5 * lowpass(np.sin(2 * np.pi * hz(33) * t), 200)

first, last = cues["pulse"]
# Bed level follows the picture: building under the title, full under the pulse, thin under the code, resolve at the end.
level = np.interp(
    t * fps,
    [0, first, last, last + 10, cues["end"], frames - 30, frames],
    [0.45, 0.8, 0.8, 0.5, 0.8, 0.8, 0.0],
)
bed = pad * level

pulse = np.zeros(n)
kick_len = int(0.25 * SR)
kt = np.arange(kick_len) / SR
kick = np.sin(2 * np.pi * (45 * kt + 60 * 0.03 * (1 - np.exp(-kt / 0.03)))) * envelope(kick_len, 0.002, 0.08)
hat_len = int(0.06 * SR)
hat = highpass(rng.standard_normal(hat_len), 7000, 4) * envelope(hat_len, 0.0005, 0.012)
duck = np.ones(n)
duck_len = int(beat * 0.9 * SR)
# The bed dips 60% on each kick and recovers within the beat: the pump that makes the grid feel driven.
duck_shape = 1 - 0.6 * np.exp(-np.arange(duck_len) / (0.09 * SR))
pulse_beats = [f for f in cues["beats"] if first <= f < last]
for f in pulse_beats:
    place(pulse, kick * 0.9, at(f) - int(0.001 * SR))
    place(pulse, hat * 0.25, at(f + fps * beat / 2))
    s = at(f)
    e = min(n, s + duck_len)
    duck[s:e] = np.minimum(duck[s:e], duck_shape[: e - s])
bed *= duck

hits = np.zeros(n)
word_len = int(0.35 * SR)
wt = np.arange(word_len) / SR
for f in cues["words"]:
    # A word landing: a short band of noise over a falling tom, heavier than a cut tick.
    burst = lowpass(highpass(rng.standard_normal(word_len), 300), 3500) * envelope(word_len, 0.001, 0.05)
    tom = np.sin(2 * np.pi * np.cumsum(70 + 90 * np.exp(-wt / 0.04)) / SR) * envelope(word_len, 0.002, 0.12)
    place(hits, 0.55 * burst + 0.9 * tom, at(f))
tick_len = int(0.12 * SR)
for i, f in enumerate(cues["cuts"]):
    noise = highpass(rng.standard_normal(tick_len), 2500) * envelope(tick_len, 0.001, 0.018)
    blip_f = hz([76, 79, 81, 84][i % 4])
    blip = np.sin(2 * np.pi * blip_f * np.arange(tick_len) / SR) * envelope(tick_len, 0.002, 0.04)
    place(hits, 0.5 * noise + 0.35 * blip, at(f))

thump_len = int(1.2 * SR)
tt = np.arange(thump_len) / SR
sweep = 40 + 80 * np.exp(-tt / 0.06)
thump = np.sin(2 * np.pi * np.cumsum(sweep) / SR) * envelope(thump_len, 0.003, 0.35)
for f in cues["thumps"]:
    place(hits, 1.4 * thump, at(f))

# Synthetic room: exponentially decaying noise, 1.8 s, darkened.
ir_len = int(1.8 * SR)
ir = lowpass(rng.standard_normal(ir_len), 5000) * np.exp(-np.arange(ir_len) / (0.45 * SR))
ir /= np.sqrt(np.sum(ir**2))
dry = 0.22 * bed + 0.5 * pulse + 0.6 * hits
wet = fftconvolve(0.25 * bed + 0.35 * hits, ir)[:n]

# Slight stereo width from a 9 ms Haas offset on the wet signal only, so the hits stay centred.
d = int(0.009 * SR)
left = dry + 0.35 * wet
right = dry + 0.35 * np.concatenate([np.zeros(d), wet[:-d]])
stereo = np.stack([left, right], axis=1)
stereo /= np.max(np.abs(stereo)) * 1.12
sf.write(sys.argv[1], stereo.astype(np.float32), SR, subtype="FLOAT")
print(f"{sys.argv[1]}: {n / SR:.2f} s, {len(pulse_beats)} kicks, {len(cues['cuts'])} cuts, {len(cues['words'])} words, {len(cues['thumps'])} thumps")
