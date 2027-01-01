"""Blender 4.3 background asset builds. All dimensions in metres, front -Y."""
import bpy, bmesh, math, os, sys, shutil
from mathutils import Vector, Quaternion
from math import sin, cos, pi, radians
from pathlib import Path

root = Path(__file__).resolve().parents[1]
src = Path(sys.argv[sys.argv.index('--')+1]).resolve()
out = root / 'game/models'
surfaces = root / 'game/surfaces'
blends = root / 'blends'
blends.mkdir(exist_ok=True)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
def select(*objects):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objects: ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
def meshes():
    return [o for o in bpy.context.scene.objects if o.type=='MESH' and o.name!='Icosphere']
def join(objects, name):
    select(*objects)
    if len(objects)>1:bpy.ops.object.join()
    o=objects[0]; o.name=name
    return o
def weld(o):
    bm=bmesh.new();bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000003)
    bmesh.ops.dissolve_degenerate(bm,edges=list(bm.edges),dist=.000001)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    bm.to_mesh(o.data);bm.free()
    o.data.validate();o.data.update()
def triangles(o):return sum(len(p.vertices)-2 for p in o.data.polygons)
def reduce(o,budget):
    if triangles(o)<=budget:return
    select(o)
    m=o.modifiers.new('Budget','DECIMATE')
    m.ratio=(budget-8)/triangles(o);m.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier=m.name)
def uv(o):
    select(o)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(65),island_margin=.002)
    bpy.ops.object.mode_set(mode='OBJECT')
def save(name,rig=None):
    objects=meshes()
    for o in objects:
        bm=bmesh.new();bm.from_mesh(o.data)
        bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4])
        bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_area()<1e-11],context='FACES')
        bm.to_mesh(o.data);bm.free()
        o.data.update()
    print('OUTPUT',name,sum(map(triangles,objects)))
    select(*(objects+([rig] if rig else [])))
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(blends/(name+'.blend')),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',
        use_selection=True,export_yup=True,export_animations=rig is not None,
        export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_skins=True,
        export_tangents=name not in {"metal_office_desk","security_camera_01","classic_laptop","transport"},export_image_format='AUTO',export_all_influences=False)
def mat(name, col, metal=0, rough=.55, texture=None, glow=0):
    m=bpy.data.materials.new(name);m.use_nodes=True
    nodes=m.node_tree.nodes;link=m.node_tree.links.new
    p=nodes.get('Principled BSDF')
    def val(k,v):p.inputs[k].default_value=v
    val('Metallic',metal);val('Roughness',rough);val('Base Color',(*col,1))
    if glow:val('Emission Color',(*col,1));val('Emission Strength',glow)
    if texture:
        def tex(kind):
            n=nodes.new('ShaderNodeTexImage')
            n.image=bpy.data.images.load(str(surfaces/(texture+'_'+kind+'.jpg')),check_existing=True)
            if kind!='diff':n.image.colorspace_settings.name='Non-Color'
            return n.outputs['Color']
        mul=nodes.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY'
        mul.inputs[0].default_value=1;mul.inputs[2].default_value=(*col,1)
        link(tex('diff'),mul.inputs[1]);link(mul.outputs[0],p.inputs['Base Color'])
        n=nodes.new('ShaderNodeNormalMap');n.inputs['Strength'].default_value=.55
        link(tex('nor_gl'),n.inputs['Color']);link(n.outputs[0],p.inputs['Normal'])
        sep=nodes.new('ShaderNodeSeparateColor');link(tex('arm'),sep.inputs[0])
        link(sep.outputs[1],p.inputs['Roughness'])
        if metal:link(sep.outputs[2],p.inputs['Metallic'])
    return m
def block(pos,size,material,edge=.01,rot=(0,0,0),segments=2):
    bpy.ops.mesh.primitive_cube_add(location=pos)
    o=bpy.context.object;o.dimensions=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler=rot
    if edge:
        m=o.modifiers.new('Machined radius','BEVEL');m.width=edge;m.segments=segments
        bpy.ops.object.modifier_apply(modifier=m.name)
    o.data.materials.append(material);return o
def ring(pos,r,t,material,rot=(0,0,0),n=20):
    bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=t,major_segments=n,minor_segments=6,location=pos,rotation=rot)
    o=bpy.context.object;o.data.materials.append(material);return o
def profile(name,rows,segments,materials,choose):
    # Tailored cross-sections, with selectable panels between rings.
    verts=[];faces=[];slots=[]
    for z,rx,ry,cy in rows:
        for i in range(segments):
            a=2*pi*i/segments
            verts.append((rx*sin(a),cy-ry*cos(a),z))
    for j in range(len(rows)-1):
        for i in range(segments):
            k=j*segments+i;l=j*segments+(i+1)%segments
            faces.append((k,l,l+segments,k+segments));slots.append(choose(j,cos(2*pi*(i+.5)/segments)))
    faces.extend([tuple(reversed(range(segments))),tuple(range(len(verts)-segments,len(verts)))])
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces)
    for m in materials:mesh.materials.append(m)
    for face,slot in zip(mesh.polygons,slots):face.material_index=slot;face.use_smooth=True
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob);return ob

def props():
    for name,budget in {'industrial_microscope':1490,'metal_office_desk':1490,'metal_stool_01':1200,
        'portable_generator':3900,'classic_laptop':1490,'industrial_storage_cart':2850,
        'security_camera_01':1250,'power_box_01':1490,'chemistry_set':1480}.items():
        reset()
        bpy.ops.import_scene.gltf(filepath=str(src/name/(name+'_1k.gltf')))
        if name=='chemistry_set':
            for o in meshes():
                if not any(o.name.endswith(t) for t in ('beaker_med','beaker_small','beaker_large','bottle_dark_d','bottle_dark_d_cork')):
                    bpy.data.objects.remove(o,do_unlink=True)
        o=join(meshes(),name)
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        weld(o)
        print('INPUT',name,triangles(o))
        reduce(o,budget)
        for ax in range(3):
            values=[v.co[ax] for v in o.data.vertices]
            shift=min(values) if ax==2 else (max(values)+min(values))/2
            for v in o.data.vertices:v.co[ax]-=shift
        if name=='chemistry_set':
            for m in o.data.materials:
                if not m:continue
                p=m.node_tree.nodes.get('Principled BSDF')
                if p and 'glass' in m.name.lower():
                    p.inputs['Transmission Weight'].default_value=0
                    p.inputs['Alpha'].default_value=.48
                    m.surface_render_method='BLENDED'
        save(name)

def surfaces_copy():
    for d in src.iterdir():
        for f in d.glob('*_1k.jpg'):
            shutil.copyfile(f,surfaces/f.name.replace('_1k',''))
    shutil.copyfile(src/'originals/warehouse.hdr',surfaces/'warehouse.hdr')
if __name__=='__main__':
    surfaces_copy()
    if 'props' in sys.argv:props()
    for mode in ('researcher','transport','organism','growth'):
        if mode in sys.argv:exec((root/'production'/(mode+'.py')).read_text())
