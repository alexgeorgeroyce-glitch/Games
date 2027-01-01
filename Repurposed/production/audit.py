"""Blender inspection of local, self-contained provider exports. No network or account access."""
import bpy,bmesh,json,struct,sys,hashlib
from pathlib import Path

def inspect(filename):
    file=Path(filename).resolve()
    if file.suffix not in ['.glb','.ply']:raise ValueError('Expected GLB or PLY')
    data=file.read_bytes()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if file.suffix=='.glb':
        size=struct.unpack_from('<I',data,12)[0]
        doc=json.loads(data[20:20+size])
        if any('uri' in obj for obj in doc.get('images',[])+doc['buffers']):
            raise ValueError('Use an embedded GLB without external references')
        bpy.ops.import_scene.gltf(filepath=str(file))
    else:bpy.ops.wm.ply_import(filepath=str(file))
    objects=[];joints=0
    for o in bpy.context.scene.objects:
        if o.type=='ARMATURE':joints+=len(o.data.bones)
        if o.type!='MESH' or o.name=='Icosphere' and o.hide_render:continue
        bm=bmesh.new();bm.from_mesh(o.data)
        objects.append(dict(name=o.name,triangles=sum(len(f.verts)-2 for f in bm.faces),
            vertices=len(bm.verts),nonmanifold_edges=sum(not e.is_manifold for e in bm.edges),
            tiny_faces=sum(f.calc_area()<1e-11 for f in bm.faces),uv_sets=len(o.data.uv_layers),
            vertex_colors=len(o.data.color_attributes),materials=[m.name for m in o.data.materials if m]))
        bm.free()
    return dict(file=file.name,sha256=hashlib.sha256(data).hexdigest(),objects=objects,bones=joints,
            images={im.name:im.size[:] for im in bpy.data.images},actions=[a.name for a in bpy.data.actions])
if __name__=='__main__':
    dest,*files=sys.argv[sys.argv.index('--')+1:]
    Path(dest).write_text(json.dumps([inspect(f) for f in files],indent=2)+'\n')
