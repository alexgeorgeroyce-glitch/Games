"""Generate original, dry mono sound effects for positional playback."""
from pathlib import Path
import wave
import numpy as np

rate = 24000
rng = np.random.default_rng(17)
output = Path(__file__).resolve().parents[1] / "game/sound"
for name, length, frequency, sweep, grains in [
    ("onset", .43, 133, 102, (.024, .146)),
    ("distress", 1.50, 101, -44, (.05, .31, .74, 1.23)),
    ("conversion", 1.12, 177, -153, (.08, .19, .32, .51, .77)),
    ("impact", .49, 76, -45, (.018, .047)),
    ("recovery", .75, 88, -27, (.09, .28)),
]:
    t = np.arange(round(length * rate)) / rate
    noise = rng.normal(0, 1, len(t))
    low = np.convolve(noise, np.hanning(61) / 12, mode="same")
    vocal = np.sin(2*np.pi*(frequency*t + .5*sweep*t*t) + 1.3*np.sin(2*np.pi*29*t))
    envelope = np.sin(np.pi*t/length)**1.7
    sample = (.27*vocal + .43*low) * envelope
    for time in grains:
        sample += (.42*noise + .54*low) * np.exp(-65*np.abs(t-time))
    sample *= np.clip(np.minimum(t, length-t)*120, 0, 1)
    sample *= .72 / max(abs(sample))
    with wave.open(str(output / f"infection_{name}.wav"), "wb") as stream:
        stream.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        stream.writeframes((sample * 32767).astype("<i2").tobytes())
