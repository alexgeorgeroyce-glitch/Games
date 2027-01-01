"""Fetch the checksum-pinned CC0 release and extract the three inputs."""
import hashlib
import io
from pathlib import Path
import sys
import urllib.request
import zipfile

destination = Path(sys.argv[1])
destination.mkdir(parents=True, exist_ok=True)
url = ("https://github.com/Kinemiq/free-game-animations/releases/download/v1.0/"
       "KinemIQ_Free_Animations_CC0_GLB.zip")
with urllib.request.urlopen(url, timeout=30) as response:
    data = response.read()
if hashlib.sha256(data).hexdigest() != "64ca5ab4a92c9da079c5e88ca509391b0a58a24ccf2a1307b16e2f0fc6b23ffc":
    raise ValueError("KinemIQ release checksum mismatch")
with zipfile.ZipFile(io.BytesIO(data)) as release:
    for name in ("Hit_to_the_chest.glb", "Walk_zombie_forwards.glb", "Death_fall_backwards.glb"):
        (destination / name).write_bytes(release.read("GLB/" + name))
    (destination / "KinemIQ-CC0.txt").write_bytes(release.read("README.txt"))
