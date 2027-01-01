"""Fetch only the licensed inputs pinned in sources.json. Never execute downloaded files."""
from pathlib import Path
import hashlib, json, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
base = Path(sys.argv[1]).resolve()
def fetch(entry):
    target = (base / entry['path']).resolve()
    assert target.is_relative_to(base)
    target.parent.mkdir(parents=True, exist_ok=True)
    data = target.read_bytes() if target.exists() else urllib.request.urlopen(entry['url'], timeout=90).read()
    if hashlib.sha256(data).hexdigest() != entry['sha256']:
        raise ValueError(f'Checksum mismatch: {target}')
    if not target.exists():
        target.write_bytes(data)
    return len(data)
with ThreadPoolExecutor(5) as pool:
    results = list(pool.map(fetch, json.loads(Path(__file__).with_name('sources.json').read_text())))
    print(len(results), 'verified inputs,', sum(results), 'bytes')
