#!/usr/bin/env python3
"""Create original, deterministic match-event sound effects using only mathematical oscillators.

No recordings, samples, voices, TTS, models, or external services. Requires installed ffmpeg.
Run: python3 tools/make_event_audio.py [output_dir]
"""
import argparse
import math
from pathlib import Path
import random
import struct
import subprocess
import tempfile
import wave

RATE = 44100
ROOT = Path(__file__).resolve().parents[1]
DEFAULT_DEST = ROOT / "assets/audio"


def env_ar(t, duration, attack=0.006, release=0.04):
    """Smooth raised-cosine attack and release envelope to prevent clicks."""
    if t <= 0.0 or t >= duration:
        return 0.0
    a = 1.0 if t >= attack else 0.5 * (1.0 - math.cos(math.pi * t / attack))
    r = 1.0 if (duration - t) >= release else 0.5 * (1.0 - math.cos(math.pi * (duration - t) / release))
    return a * r


def synth_ppuk():
    """0.60s: dull wooden thud followed by a short descending wobble (disappointing, quiet)."""
    duration = 0.60
    n_samples = round(duration * RATE)
    rng = random.Random(20261105 + 1)
    pcm = [0.0] * n_samples

    # Low-pass state for dull wooden noise burst
    lp = 0.0
    ph_thud = 0.0
    ph_wob = 0.0

    for i in range(n_samples):
        t = i / RATE
        val = 0.0

        # 1) Dull wooden thud (0.01s .. 0.22s)
        if 0.008 <= t < 0.24:
            tt = t - 0.008
            a = min(1.0, tt / 0.004)
            f_thud = 118.0 + 95.0 * math.exp(-tt * 38.0)
            ph_thud += 2.0 * math.pi * f_thud / RATE
            wood_body = (
                math.sin(ph_thud) * math.exp(-tt * 19.0)
                + 0.45 * math.sin(2.42 * ph_thud) * math.exp(-tt * 36.0)
                + 0.22 * math.sin(3.85 * ph_thud) * math.exp(-tt * 55.0)
            )
            lp = 0.78 * lp + 0.22 * rng.uniform(-1.0, 1.0)
            knock = lp * math.exp(-tt * 75.0)
            val += a * (0.85 * wood_body + 0.40 * knock)

        # 2) Short descending wobble (0.065s .. 0.57s)
        if 0.065 <= t < 0.575:
            tw = t - 0.065
            w_dur = 0.51
            a = env_ar(tw, w_dur, attack=0.018, release=0.06)
            # Drooping pitch from 245 Hz down to 142 Hz with a 13.5 Hz wobble
            progress = tw / w_dur
            wobble = math.sin(2.0 * math.pi * 13.5 * tw) * (1.0 - 0.4 * progress)
            f_wob = (245.0 - 103.0 * (progress ** 0.75)) + 14.0 * wobble
            ph_wob += 2.0 * math.pi * f_wob / RATE
            amp_mod = 1.0 + 0.22 * math.sin(2.0 * math.pi * 13.5 * tw)
            tone = (
                math.sin(ph_wob)
                + 0.35 * math.sin(2.0 * ph_wob)
                + 0.15 * math.sin(3.0 * ph_wob) * math.exp(-tw * 5.0)
            )
            val += 0.62 * a * math.exp(-tw * 3.2) * amp_mod * tone

        pcm[i] = val * env_ar(t, duration, attack=0.005, release=0.035)
    return pcm, 0.564


def synth_eat_ppuk():
    """0.60s: crisp wooden clack followed by a bright rising glassy ding (rewarding)."""
    duration = 0.60
    n_samples = round(duration * RATE)
    rng = random.Random(20261105 + 2)
    pcm = [0.0] * n_samples

    lp = 0.0
    ph_clack = 0.0
    for i in range(n_samples):
        t = i / RATE
        val = 0.0

        # 1) Crisp wooden clack (0.01s .. 0.11s)
        if 0.01 <= t < 0.12:
            tc = t - 0.01
            a = min(1.0, tc / 0.0025)
            f_clack = 280.0 + 260.0 * math.exp(-tc * 65.0)
            ph_clack += 2.0 * math.pi * f_clack / RATE
            clack = (
                0.70 * math.sin(ph_clack) * math.exp(-tc * 34.0)
                + 0.55 * math.sin(2.68 * ph_clack) * math.exp(-tc * 52.0)
                + 0.30 * math.sin(4.35 * ph_clack) * math.exp(-tc * 80.0)
            )
            lp = 0.65 * lp + 0.35 * rng.uniform(-1.0, 1.0)
            val += a * (clack + 0.25 * lp * math.exp(-tc * 110.0))

        # 2) First rising glass chime note at 0.075s (A5 -> B5 glide + glassy partials)
        if 0.075 <= t < 0.45:
            t1 = t - 0.075
            e1 = env_ar(t1, 0.375, attack=0.005, release=0.04) * math.exp(-t1 * 7.5)
            f1 = 987.77 - 107.0 * math.exp(-t1 * 45.0)
            p1 = 2.0 * math.pi * f1 * t1
            val += 0.55 * e1 * (
                math.sin(p1)
                + 0.28 * math.sin(2.0 * p1)
                + 0.18 * math.sin(2.76 * p1) * math.exp(-t1 * 10.0)
            )

        # 3) Second brighter glassy ding at 0.145s (E6 + A6 sparkle)
        if 0.145 <= t < 0.59:
            t2 = t - 0.145
            e2 = env_ar(t2, 0.445, attack=0.005, release=0.045) * math.exp(-t2 * 5.2)
            f2 = 1318.51 + 198.0 * (1.0 - math.exp(-t2 * 35.0))
            p2 = 2.0 * math.pi * f2 * t2
            val += 0.78 * e2 * (
                math.sin(p2)
                + 0.36 * math.sin(1.5 * p2)
                + 0.22 * math.sin(2.0 * p2)
                + 0.12 * math.sin(3.42 * p2) * math.exp(-t2 * 11.0)
            )

        pcm[i] = val * env_ar(t, duration, attack=0.004, release=0.03)
    return pcm, 0.625


def synth_bonus():
    """0.50s: tiny coin sparkle jingle, two quick glittering bell notes (quiet)."""
    duration = 0.50
    n_samples = round(duration * RATE)
    pcm = [0.0] * n_samples

    notes = [
        (0.015, 0.26, 1174.66),  # D6
        (0.090, 0.39, 1567.98),  # G6
    ]
    for start_t, ring_dur, f0 in notes:
        start_idx = round(start_t * RATE)
        ring_samples = round(ring_dur * RATE)
        for n in range(ring_samples):
            if start_idx + n >= n_samples:
                break
            t = n / RATE
            env = env_ar(t, ring_dur, attack=0.004, release=0.035) * math.exp(-t * 7.2)
            p = 2.0 * math.pi * f0 * t
            # Coin + bell harmonics (fundamental, octave, metallic 2.75x shimmer)
            tone = (
                math.sin(p)
                + 0.30 * math.sin(2.0 * p)
                + 0.18 * math.sin(2.756 * p) * math.exp(-t * 12.0)
                + 0.09 * math.sin(4.12 * p) * math.exp(-t * 18.0)
            )
            pcm[start_idx + n] += env * tone

    return pcm, 0.432


def synth_steal_pee():
    """0.35s: quick soft cloth swipe whoosh with tiny paper flick (~6dB quieter than card_up)."""
    duration = 0.35
    n_samples = round(duration * RATE)
    rng = random.Random(20261105 + 4)
    pcm = [0.0] * n_samples

    # 2-pole state-variable filter state for smooth cloth whoosh
    low = 0.0
    band = 0.0
    ph_flick = 0.0

    for i in range(n_samples):
        t = i / RATE
        val = 0.0

        # 1) Soft cloth swipe whoosh (0.01s .. 0.27s)
        if 0.01 <= t < 0.28:
            tw = t - 0.01
            w_dur = 0.27
            prog = tw / w_dur
            # Bandpass center sweeps smoothly 520 Hz -> 1650 Hz -> 850 Hz
            fc = 520.0 + 1130.0 * math.sin(math.pi * prog)
            f_coeff = 2.0 * math.sin(math.pi * fc / RATE)
            q_coeff = 0.32
            white = rng.uniform(-1.0, 1.0)
            low = low + f_coeff * band
            high = white - low - q_coeff * band
            band = f_coeff * high + band
            whoosh_env = math.sin(math.pi * prog) ** 1.6
            val += 0.65 * whoosh_env * band

        # 2) Tiny crisp paper flick at 0.125s .. 0.29s
        if 0.125 <= t < 0.29:
            tf = t - 0.125
            a = min(1.0, tf / 0.002)
            f_flick = 390.0 + 420.0 * math.exp(-tf * 85.0)
            ph_flick += 2.0 * math.pi * f_flick / RATE
            flick_tone = (
                math.sin(ph_flick) * math.exp(-tf * 42.0)
                + 0.45 * math.sin(2.35 * ph_flick) * math.exp(-tf * 68.0)
            )
            paper_snap = rng.uniform(-1.0, 1.0) * math.exp(-tf * 130.0)
            val += a * (0.55 * flick_tone + 0.28 * paper_snap)

        pcm[i] = val * env_ar(t, duration, attack=0.005, release=0.03)
    return pcm, 0.441


def synth_nagari():
    """1.00s: deflating descending 'wah-waaah' comedic draw cue."""
    duration = 1.00
    n_samples = round(duration * RATE)
    pcm = [0.0] * n_samples

    # Two comedic muted-horn / reed 'wah' notes drooping in pitch
    segments = [
        # (start, seg_dur, f_start, f_end, wobble_hz, wobble_depth)
        (0.02, 0.34, 311.13, 272.0, 6.0, 4.0),
        (0.38, 0.59, 261.63, 162.0, 5.8, 9.5),
    ]
    for start_t, seg_dur, f_start, f_end, wob_hz, wob_depth in segments:
        start_idx = round(start_t * RATE)
        seg_samples = round(seg_dur * RATE)
        ph = 0.0
        for n in range(seg_samples):
            if start_idx + n >= n_samples:
                break
            t = n / RATE
            prog = t / seg_dur
            env = env_ar(t, seg_dur, attack=0.018, release=0.065) * (1.0 - 0.28 * prog)
            # Pitch droops with comic vibrato
            wob = math.sin(2.0 * math.pi * wob_hz * t)
            f = f_start + (f_end - f_start) * (prog ** 1.15) + wob_depth * wob
            ph += 2.0 * math.pi * f / RATE

            # "Wah" formant envelope: opens quickly ("wa") then closes ("uh")
            wah = 0.35 + 0.65 * math.sin(math.pi * min(1.0, prog * 1.25)) ** 1.3
            tone = (
                0.70 * math.sin(ph)
                + 0.55 * wah * math.sin(2.0 * ph)
                + 0.38 * (wah ** 1.4) * math.sin(3.0 * ph)
                + 0.20 * (wah ** 1.8) * math.sin(4.0 * ph)
                + 0.10 * (wah ** 2.2) * math.sin(5.0 * ph)
            )
            pcm[start_idx + n] += env * tone

    # Soft saturation for warm, full loudness without harsh peak
    pcm = [math.tanh(v * 0.95) for v in pcm]
    return pcm, 0.498


def synth_bak():
    """0.90s: heavy stamp slam impact with a short low boom (loud penalty cue)."""
    duration = 0.90
    n_samples = round(duration * RATE)
    rng = random.Random(20261105 + 6)
    pcm = [0.0] * n_samples

    lp1 = 0.0
    lp2 = 0.0
    ph_boom = 0.0
    ph_slam = 0.0

    for i in range(n_samples):
        t = i / RATE
        if t < 0.008:
            continue
        tt = t - 0.008
        a = min(1.0, tt / 0.003)

        # 1) Heavy stamp slam transient (wood/stone slap + mid-low punch)
        f_slam = 155.0 + 240.0 * math.exp(-tt * 48.0)
        ph_slam += 2.0 * math.pi * f_slam / RATE
        slam = (
            0.85 * math.sin(ph_slam) * math.exp(-tt * 14.0)
            + 0.55 * math.sin(2.15 * ph_slam) * math.exp(-tt * 24.0)
            + 0.35 * math.sin(3.40 * ph_slam) * math.exp(-tt * 38.0)
        )

        # Filtered impact noise burst
        raw_n = rng.uniform(-1.0, 1.0)
        lp1 = 0.72 * lp1 + 0.28 * raw_n
        lp2 = 0.72 * lp2 + 0.28 * lp1
        impact_noise = lp2 * math.exp(-tt * 28.0)

        # 2) Short heavy low boom (110 Hz -> 58 Hz + warm upper harmonics for loudness)
        f_boom = 58.0 + 62.0 * math.exp(-tt * 12.0)
        ph_boom += 2.0 * math.pi * f_boom / RATE
        boom_env = math.exp(-tt * 3.6) * env_ar(tt, duration - 0.008, attack=0.003, release=0.08)
        boom = boom_env * (
            0.95 * math.sin(ph_boom)
            + 0.75 * math.sin(2.0 * ph_boom)
            + 0.48 * math.sin(3.0 * ph_boom) * math.exp(-tt * 2.5)
            + 0.25 * math.sin(4.0 * ph_boom) * math.exp(-tt * 4.0)
        )

        val = a * (0.75 * slam + 0.50 * impact_noise) + 1.30 * boom
        # Soft limiter so boom has dense energy (-11~-13 LUFS) with low crest factor
        pcm[i] = math.tanh(val * 1.65) * env_ar(t, duration, attack=0.004, release=0.06)

    return pcm, 0.82


def synth_chongtong():
    """1.60s: dramatic gong hit with deep boom and shimmering decay (loud)."""
    duration = 1.60
    n_samples = round(duration * RATE)
    rng = random.Random(20261105 + 7)
    pcm = [0.0] * n_samples

    lp = 0.0
    ph_boom = 0.0
    for i in range(n_samples):
        t = i / RATE
        if t < 0.01:
            continue
        tt = t - 0.01
        a = min(1.0, tt / 0.004)

        # 1) Deep resonant boom (98 Hz -> 65 Hz + 2nd/3rd harmonics)
        f_boom = 65.0 + 38.0 * math.exp(-tt * 10.0)
        ph_boom += 2.0 * math.pi * f_boom / RATE
        boom = math.exp(-tt * 2.1) * (
            0.80 * math.sin(ph_boom)
            + 0.65 * math.sin(2.0 * ph_boom)
            + 0.35 * math.sin(3.0 * ph_boom)
        )

        # 2) Rich bronze gong body (G3=196Hz, D4=293.66Hz + FM metallic bloom)
        p_g1 = 2.0 * math.pi * 196.0 * tt
        p_g2 = 2.0 * math.pi * 293.66 * tt
        fm_idx = 1.6 * math.exp(-tt * 2.2)
        gong_body = math.exp(-tt * 1.45) * (
            0.75 * math.sin(p_g1 + fm_idx * math.sin(1.414 * p_g1))
            + 0.60 * math.sin(p_g2 + 0.9 * fm_idx * math.sin(1.618 * p_g2))
            + 0.42 * math.sin(2.09 * p_g1) * math.exp(-tt * 0.8)
            + 0.32 * math.sin(2.56 * p_g1) * math.exp(-tt * 1.1)
        )

        # 3) Shimmering metallic decay cluster with slow beating
        shimmer_attack = min(1.0, tt / 0.045)
        shimmer_env = shimmer_attack * math.exp(-tt * 1.65)
        beat = 1.0 + 0.28 * math.sin(2.0 * math.pi * 6.5 * tt)
        shimmer = shimmer_env * beat * (
            0.34 * math.sin(2.0 * math.pi * 587.33 * tt)
            + 0.28 * math.sin(2.0 * math.pi * 880.00 * tt + 0.4 * math.sin(2.0 * math.pi * 5.2 * tt))
            + 0.22 * math.sin(2.0 * math.pi * 1174.66 * tt)
            + 0.16 * math.sin(2.0 * math.pi * 1567.98 * tt) * math.exp(-tt * 1.2)
            + 0.11 * math.sin(2.0 * math.pi * 2093.00 * tt) * math.exp(-tt * 1.8)
        )

        # Initial mallet wash
        lp = 0.68 * lp + 0.32 * rng.uniform(-1.0, 1.0)
        strike_wash = 0.35 * lp * math.exp(-tt * 26.0)

        val = a * (0.90 * boom + 0.95 * gong_body + 0.75 * shimmer + strike_wash)
        pcm[i] = math.tanh(val * 1.25) * env_ar(t, duration, attack=0.005, release=0.10)

    return pcm, 0.79


CUES = {
    "ppuk": synth_ppuk,
    "eat_ppuk": synth_eat_ppuk,
    "bonus": synth_bonus,
    "steal_pee": synth_steal_pee,
    "nagari": synth_nagari,
    "bak": synth_bak,
    "chongtong": synth_chongtong,
}


def build_samples(fn):
    pcm, peak_target = fn()
    max_abs = max(abs(v) for v in pcm) or 1.0
    factor = peak_target / max_abs
    return [round(v * factor * 32767) for v in pcm], peak_target


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "out_dir",
        nargs="?",
        default=None,
        help="Output directory for generated .ogg files (default: assets/audio)",
    )
    parser.add_argument(
        "-o",
        "--out",
        dest="out_opt",
        default=None,
        help="Output directory for generated .ogg files",
    )
    args = parser.parse_args()
    dest = Path(args.out_opt or args.out_dir or DEFAULT_DEST)
    dest.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix="matgo-event-audio-") as directory:
        for name, fn in CUES.items():
            signal, peak_target = build_samples(fn)
            wav_path = Path(directory) / (name + ".wav")
            with wave.open(str(wav_path), "wb") as output:
                output.setnchannels(1)
                output.setsampwidth(2)
                output.setframerate(RATE)
                output.writeframes(struct.pack("<%dh" % len(signal), *signal))
            out_path = dest / f"snd_eff_{name}.ogg"
            subprocess.run([
                "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav_path),
                "-c:a", "vorbis", "-strict", "experimental", "-ac", "2", "-b:a", "96k",
                "-metadata", "title=Matgo event " + name,
                "-metadata", "comment=Original mathematical synthesis; no samples, models, or voices",
                str(out_path),
            ], check=True)
            print(f"snd_eff_{name}.ogg: {len(signal) / RATE:.2f}s, dual mono {RATE}Hz, source peak {peak_target:.3f}")


if __name__ == "__main__":
    main()
