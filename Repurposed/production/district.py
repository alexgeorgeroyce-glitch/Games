"""Build the wind-shaped fir for the north catchment. Blender 4.3."""
import bpy, random, math
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=random.Random(194)
verts=[]; faces=[]; ids=[]
def ring(a,b,r,s,n,material):
    axis=(b-a).normalized()
    u=axis.orthogonal().normalized()
    v=axis.cross(u)
    k=len(verts)
    for p,size in [(a,r),(b,s)]:
        for i in range(n):
            t=math.tau*i/n
            verts.append(p+size*(u*math.cos(t)+v*math.sin(t)))
    for i in range(n):
        j=(i+1)%n
        faces.append((k+i,k+j,k+n+j,k+n+i))
        ids.append(material)
def trunk(z):
    return Vector((.006*z*z,.09*math.sin(z),z))
for i in range(10):
    ring(trunk(i),trunk(i+1),.24-.022*i,.218-.022*i,9,0)
for i in range(53):
    z=1.15+i*.165
    t=i*2.4+rng.random()*.5
    d=Vector((math.cos(t), math.sin(t),0))
    side=Vector((-d.y,d.x,0))
    h=Vector((0,0,1))
    a=trunk(z)
    length=(10.5-z)**.65*rng.uniform(.35,.61)
    b=a+d*length+h*rng.uniform(-.6,.35)
    ring(a,b,.065,.009,4,0)
    if i<6:continue
    for j in range(6):
        f=.15+.15*j
        p=a.lerp(b,f)
        w=(1-f*.7)*length
        for sign in [-1,1]:
            tip=p+w*(d*.27+side*sign*rng.uniform(.16,.41)-h*rng.uniform(.1,.46))
            k=len(verts)
            verts.extend([p-h*.1,p+d*w*.22+h*.24,tip,tip-d*w*.17-h*.065])
            faces.extend([(k,k+1,k+2),(k,k+2,k+3)])
            ids.extend([1,1])
mesh=bpy.data.meshes.new('North fir')
mesh.from_pydata(verts,[],faces)
obj=bpy.data.objects.new('Catchment fir',mesh)
bpy.context.collection.objects.link(obj)
bpy.context.view_layer.objects.active=obj
obj.select_set(True)
for surface, tint in [('coated_pine',(.23,.18,.15,1)),('brown_mud_leaves_01',(.12,.34,.26,1))]:
    mat=bpy.data.materials.new(surface)
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    link=mat.node_tree.links.new
    bs=nodes.get('Principled BSDF')
    for suffix in ['diff','nor_gl']:
        tex=nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(root/'game/surfaces'/f'{surface}_{suffix}.jpg'))
        if suffix=='diff':
            mult=nodes.new('ShaderNodeMixRGB')
            mult.blend_type='MULTIPLY'
            mult.inputs[0].default_value=1
            mult.inputs[2].default_value=tint
            link(tex.outputs[0],mult.inputs[1])
            link(mult.outputs[0],bs.inputs['Base Color'])
        else:
            tex.image.colorspace_settings.name='Non-Color'
            norm=nodes.new('ShaderNodeNormalMap')
            link(tex.outputs[0],norm.inputs['Color'])
            link(norm.outputs[0],bs.inputs['Normal'])
    mesh.materials.append(mat)
for f,m in zip(mesh.polygons,ids):f.material_index=m
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.cube_project(cube_size=1)
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(root/'blends/fir.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'game/models/fir.glb'),export_format='GLB')
