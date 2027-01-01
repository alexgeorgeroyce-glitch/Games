"""Check self-contained Blender project inputs with automatic script execution disabled."""
import bpy,sys,json
from pathlib import Path
base=Path(__file__).resolve().parents[1]
rows={}
for path in sorted((base/'blends').glob('*.blend')):
    bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
    images=[im for im in bpy.data.images if im.source=='FILE' and im.users>0]
    missing=[im.name for im in images if not im.packed_file]
    rows[path.name]=dict(packed=sum(1 for im in images if im.packed_file),external=missing)
print(rows)
(base/'reports/blender.json').write_text(json.dumps(rows,indent=2)+'\n')
assert len(rows)==13 and all(not item['external'] and item['packed']>0 for item in rows.values())
