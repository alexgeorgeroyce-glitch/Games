"""Read actual glTF buffers and map them to the versioned inputs. Requires Pillow."""
import json,struct,hashlib,io
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[1]
models=root/'game/models'
surfaces=root/'game/surfaces'
sources=json.loads(Path(__file__).with_name('sources.json').read_text())
credits={'colony':'Original • Suture wall colony in production/growth.py','researcher':'Quaternius • Ultimate Animated Character Pack, adapted suit and animation selection',
         'transport':'Kenney • Car Kit 3.1, custom interior and refit',
         'fir':'Original • production/district.py with Poly Haven coated pine and brown mud leaves',
         'organism':'Original • Suture rig, motion and morphs in production/organism.py and production/forms.py'}
inputs={'colony':[],'transport':['originals/van.glb','cotton_jersey/','concrete_slab_wall/'],
        'researcher':['originals/doc.glb','cotton_jersey/'],'organism':[]}
limits={'colony':(200,10000),'researcher':(5000,10000),'transport':(5000,15000),'organism':(10000,20000),
        'industrial_storage_cart':(200,3000),'portable_generator':(200,4000)}
inputs['fir']=['coated_pine/','brown_mud_leaves_01/']
limits['fir']=(200,2000)
def urls(prefixes):
    return [s['path'] for s in sources if any(s['path'].startswith(p) for p in prefixes)]
def sha(file):return hashlib.sha256(file.read_bytes()).hexdigest()
def glb(file):
    raw=file.read_bytes()
    magic,ver,size,n,tag=struct.unpack_from('<4sIII4s',raw)
    assert (magic,ver,size,tag)==(b'glTF',2,len(raw),b'JSON')
    doc=json.loads(raw[20:20+n]);block=raw[28+n:]
    images={}
    for i,img in enumerate(doc['images']):
        v=doc['bufferViews'][img['bufferView']];s=v.get('byteOffset',0)
        im=Image.open(io.BytesIO(block[s:s+v['byteLength']]));im.load()
        images[str(i)+' '+img.get('name','map')]=list(im.size)
    tris=0
    for mesh in doc['meshes']:
        for p in mesh['primitives']:
            assert p.get('mode',4)==4 and {'POSITION','NORMAL','TEXCOORD_0'}<=p['attributes'].keys()
            if doc.get('skins'): assert {'JOINTS_0','WEIGHTS_0'}<=p['attributes'].keys()
            tris+=doc['accessors'][p['indices']]['count']//3
    lo,hi=limits.get(file.stem,(200,1500))
    assert lo<=tris<=hi,(file,tris)
    materials=doc['materials']
    assert any('normalTexture' in m and 'baseColorTexture' in m['pbrMetallicRoughness'] and
               (file.stem=='fir' or 'metallicRoughnessTexture' in m['pbrMetallicRoughness']) for m in materials),file
    return dict(file=file.name,sha256=sha(file),license='Project original' if file.stem in ('organism','colony') else 'CC0-1.0 inputs / project edits',
                source=credits.get(file.stem,'Poly Haven • https://polyhaven.com/a/'+file.stem),
                inputs=urls(inputs.get(file.stem,[file.stem+'/'])),triangles=tris,range=[lo,hi],
                maps=images,materials=[m['name'] for m in materials],joints=sum(len(s['joints']) for s in doc.get('skins',[])),
                clips=[a['name'] for a in doc.get('animations',[])],
                motion_source='Quaternius UAL via KinemIQ v1.0 (CC0), Blender retarget and custom poses'
                    if file.stem=='researcher' else None)
assets=[glb(f) for f in sorted(models.glob('*.glb'))]
assert len(assets)==14
for f in sorted(surfaces.iterdir()):
    if f.suffix not in ['.jpg','.hdr']:continue
    item=next(s for s in sources if s['sha256']==sha(f))
    if f.suffix=='.hdr':
        line=next(l for l in f.read_bytes().split(b'\n',15) if l.startswith(b'-Y ')).split()
        resolution=[int(line[3]),int(line[1])]
    else:
        image=Image.open(f);image.load();resolution=image.size
    assets.append(dict(file=f.name,source=item['source'],license=item['license'],inputs=[item['path']],sha256=sha(f),resolution=resolution,triangles=0))
(root/'asset-manifest.json').write_text(json.dumps(assets,indent=2,ensure_ascii=False)+'\n')
print('Registered',len(assets),'models and maps')
