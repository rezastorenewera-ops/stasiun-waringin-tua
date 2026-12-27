"""Render the carriage window knocks and the sudden door rattle. Run with Python + NumPy."""
from pathlib import Path
import wave
import numpy as np

HZ = 44100
OUT = Path(__file__).resolve().parents[1] / "game" / "audio"


def render(name, length, hits):
    rng = np.random.default_rng(63)
    signal = np.zeros(round(HZ * length))
    for start, weight, scale, metal in hits:
        dest = signal[round(start * HZ):]
        t = np.arange(len(dest)) / HZ
        # Knuckle against glass, or the door flexing on its hinges.
        modes = [(171, .055), (492, .08), (1106, .145), (1864, .11)]
        if metal:
            modes = [(83, .20), (212, .29), (537, .19), (2230, .18)]
        hit = np.zeros_like(t)
        for (freq, decay), level in zip(modes, [1., .58, .25, .17]):
            hit += level * np.sin(2 * np.pi * freq * scale * t) * np.exp(-t / decay)
        noise = rng.standard_normal(len(t))
        hit += .34 * noise * np.exp(-t / .009)
        if metal:
            hit += np.convolve(noise, np.ones(12)/12, 'same') * np.exp(-t / .21)
        dest += weight * hit * np.minimum(1., t/.001)
    for delay, level in [(.028, .16), (.073, .09), (.122, .055)]:
        i = round(HZ * delay)
        signal[i:] += level * signal[:-i]
    signal[-2205:] *= np.linspace(1, 0, 2205)
    with wave.open(str(OUT / (name + '.wav')), 'wb') as wav:
        wav.setparams((1, 2, HZ, 0, 'NONE', ''))
        wav.writeframes(np.rint(signal * (26000 / np.max(np.abs(signal)))).astype('<i2').tobytes())


if __name__ == '__main__':
    render('ketuk', 1.4, [(0., .72, 1., False), (.185, 1., .97, False), (.68, .87, 1.05, False)])
    render('gebrak', 1.8, [(0., 1., 1., True), (.058, .58, 1.24, True), (.195, .28, 1.07, True)])
