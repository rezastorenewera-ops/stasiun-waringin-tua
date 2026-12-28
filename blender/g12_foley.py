"""Small mechanical sounds for KA 63. Run with Python and NumPy."""
from pathlib import Path
import wave

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / 'game' / 'audio'


def foley(name, duration, impacts, friction):
    rng = np.random.default_rng(2347)
    samples = np.zeros(round(RATE * duration))
    # Damped modes for bakelite, enamel, steel and the window pane.
    for at, weight, modes in impacts:
        dest = samples[round(RATE * at):]
        t = np.arange(len(dest)) / RATE
        transient = rng.standard_normal(len(t)) * np.exp(-t / .005) * .29
        for freq, decay, gain in modes:
            transient += gain * np.sin(2 * np.pi * freq * t) * np.exp(-t / decay)
        dest += weight * transient * np.minimum(t / .0007, 1.)
    for at, length, level, width in friction:
        dest = samples[round(RATE * at):round(RATE * (at + length))]
        t = np.arange(len(dest)) / RATE
        noise = rng.standard_normal(len(t))
        low = np.convolve(noise, np.ones(width) / width, 'same')
        air = low - np.convolve(low, np.ones(width * 5) / (width * 5), 'same')
        dest += level * air * np.sin(np.pi * t / length) ** .6 * (1 + .23 * np.sin(190 * t))
    samples[-2205:] *= np.linspace(1, 0, 2205)
    with wave.open(str(OUT / (name + '.wav')), 'wb') as wav:
        wav.setparams((1, 2, RATE, 0, 'NONE', ''))
        wav.writeframes(np.rint(samples * (23500 / np.max(np.abs(samples)))).astype('<i2').tobytes())


if __name__ == '__main__':
    shell = [(390, .028, .8), (1120, .04, .41), (2520, .011, .22)]
    bell = [(913, .19, .35), (1930, .28, .14), (3160, .12, .11)]
    steel = [(85, .29, .8), (173, .21, .44), (580, .13, .17), (1690, .15, .11)]
    pane = [(143, .16, .9), (523, .092, .38), (2740, .063, .13)]
    foley('dudukan', .9, [(0, 1, shell), (.047, .62, shell), (.077, .64, bell)], [])
    foley('kopling', 1.95, [(0, .72, steel), (.114, 1, steel), (.24, .36, shell),
                             (.53, .28, steel)], [(.21, 1.56, .63, 6)])
    foley('kaca', 1.4, [(0, 1, pane), (.036, .53, steel), (.082, .37, pane)],
          [(.06, .14, .67, 3), (.22, .52, .36, 11)])
    foley('pensil', .64, [], [(0, .125, .29, 5), (.13, .08, .28, 4), (.225, .19, .36, 5),
                              (.42, .064, .25, 3), (.52, .046, .28, 5)])
