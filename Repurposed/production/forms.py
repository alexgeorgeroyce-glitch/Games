"""Run in Blender on the Phase 2 organism rig. Add two blend shapes without changing the armature."""
import bpy
from pathlib import Path
root=Path(__file__).resolve().parents[1]
bpy.context.preferences.filepaths.save_version=0
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.name.startswith('Suture'))
if not mesh.data.shape_keys:
    mesh.shape_key_add(name='Basis')
    feed=mesh.shape_key_add(name='Assimilator')
    build=mesh.shape_key_add(name='Architect')
    for v in mesh.data.vertices:
        x,y,z=v.co
        bone=mesh.vertex_groups[max(v.groups,key=lambda g:g.weight).group].name
        if bone.startswith('Whisker'):
            reach=max(0,-.9-y)
            feed.data[v.index].co=(x*1.34,y-1.46*reach,z+.21*reach)
        if bone=='Crown':
            hood=max(0,z-.8)
            feed.data[v.index].co=(x*(1+hood*2.5),y-hood*.74,z+hood*.52)
        if bone in ('Keel','Mantle'):
            ridge=max(0,z-.8)
            build.data[v.index].co=(x*(1+ridge*1.78),y+ridge*(y+.62),z+ridge*(1.35+max(0,y)))
        if bone.startswith('Limb'):
            build.data[v.index].co.z+=max(0,z-1)*.82
bpy.ops.wm.save_as_mainfile(filepath=str(root/'blends/organism.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/'game/models/organism.glb'),export_format='GLB',export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_skins=True,export_tangents=True,export_morph=True)
