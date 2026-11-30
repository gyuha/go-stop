#!/usr/bin/env python3
"""Create original, deterministic scoring cues using only mathematical oscillators.

No recordings, samples, voices, TTS, or external services. Requires installed ffmpeg.
Run: python3 tools/make_combo_audio.py
"""
from pathlib import Path
import math
import struct
import subprocess
import tempfile
import wave

RATE = 44100
ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "assets/audio"
# Frequencies, spacing, ringing length. A brighter ascending motif marks each tier.
CUES = {
    "godori": ([1174.66, 1567.98, 1760.0], 0.13, 0.25, "whistle"),
    "chodan": ([523.25, 783.99], 0.12, 0.32, "wood"),
    "hongdan": ([659.25, 987.77], 0.13, 0.33, "wood"),
    "cheongdan": ([587.33, 880.0], 0.14, 0.34, "wood"),
    "samgwang": ([783.99, 987.77, 1174.66], 0.09, 0.34, "bell"),
    "bisamgwang": ([698.46, 830.61, 1046.50], 0.09, 0.34, "bell"),
    "sagwang": ([783.99, 987.77, 1174.66, 1567.98], 0.085, 0.34, "bell"),
    "ogwang": ([783.99, 987.77, 1174.66, 1567.98, 1975.53], 0.085, 0.34, "bell"),
}


def samples(notes, spacing, ring, voice):
    duration = spacing * (len(notes) - 1) + ring + 0.04
    pcm = [0.0] * round(duration * RATE)
    for note_index, hz in enumerate(notes):
        start = round((0.015 + spacing * note_index) * RATE)
        for n in range(round(ring * RATE)):
            t = n / RATE
            attack = min(1.0, t / 0.007)
            release = min(1.0, (ring - t) / 0.035)
            envelope = attack * release * math.exp(-t * (8.5 if voice == "wood" else 6.0))
            phase = 2 * math.pi * hz * t
            if voice == "whistle":
                # Two soft harmonics with a falling chirp, evoking birds without a recording.
                phase += 2 * math.pi * 190 * (t - t * t / (2 * ring))
                tone = math.sin(phase) + 0.11 * math.sin(2 * phase)
            elif voice == "wood":
                tone = math.sin(phase) + 0.26 * math.sin(2.71 * phase) * math.exp(-18 * t)
            else:
                tone = math.sin(phase) + 0.22 * math.sin(2 * phase) + 0.07 * math.sin(3 * phase)
            pcm[start + n] += tone * envelope
    factor = 0.42 / max(abs(v) for v in pcm)
    return [round(v * factor * 32767) for v in pcm]


def main():
    DEST.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="matgo-combo-audio-") as directory:
        for name, args in CUES.items():
            signal = samples(*args)
            wav_path = Path(directory) / (name + ".wav")
            with wave.open(str(wav_path), "wb") as output:
                output.setnchannels(1)
                output.setsampwidth(2)
                output.setframerate(RATE)
                output.writeframes(struct.pack("<%dh" % len(signal), *signal))
            subprocess.run([
                "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav_path),
                "-c:a", "vorbis", "-strict", "experimental", "-ac", "2", "-b:a", "96k",
                "-metadata", "title=Matgo " + name,
                "-metadata", "comment=Original mathematical synthesis; no samples or voices",
                str(DEST / ("snd_combo_" + name + ".ogg")),
            ], check=True)
            print(f"{name}: {len(signal) / RATE:.3f}s, dual mono {RATE}Hz, source peak 0.42")


if __name__ == "__main__":
    main()
