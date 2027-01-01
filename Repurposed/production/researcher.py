# Refit Quaternius' rig and clothing with a sealed field suit.
reset()
bpy.ops.import_scene.gltf(filepath=str(src/'originals/doc.glb'))
body=bpy.data.objects['Body'];rig=body.parent
rig.animation_data.action=None
for tr in list(rig.animation_data.nla_tracks):
    if tr.name not in ('Idle','Walk','Run','PickUp','Death','Jump','RecieveHit'):
        rig.animation_data.nla_tracks.remove(tr)
    else:
        tr.mute=False
        if tr.name=='RecieveHit':tr.name='Flinch'
for a in list(bpy.data.actions):
    if not any(t.strips[0].action==a for t in rig.animation_data.nla_tracks):bpy.data.actions.remove(a)
bm=bmesh.new();bm.from_mesh(body.data)
bmesh.ops.delete(bm,geom=[p for p in bm.faces if p.material_index in (0,1) or p.calc_center_median().z>2.09],context='FACES')
bm.to_mesh(body.data);bm.free();weld(body)
rubber=mat('Seals',(.018,.033,.043),.12,.46)
ceramic=mat('Ivory polymer',(.59,.60,.52),.24,.37)
visor=mat('Smoked faceplate',(.017,.074,.085),.68,.15)
strap=mat('Rescue orange',(.86,.17,.028),.22)
cloth=mat('Woven protective outer',(.74,.85,.78),texture='cotton_jersey')
led=mat('Status',(.15,.95,.87),glow=2)
for i,m in enumerate([rubber,rubber,rubber,cloth,strap,rubber]):body.data.materials[i]=m
select(body)
sub=body.modifiers.new('Tailored folds','SUBSURF');sub.levels=1
bpy.ops.object.modifier_move_to_index(modifier=sub.name,index=0)
bpy.ops.object.modifier_apply(modifier=sub.name)
for p in body.data.polygons:p.use_smooth=True
def bind(parts,bone):
    for o in parts:
        g=o.vertex_groups.new(name=bone);g.add(list(range(len(o.data.vertices))),1,'REPLACE')
helmet=profile('Sealed hood',[(1.99,.217,.19,.01),(2.08,.242,.245,0),(2.12,.256,.255,0),
    (2.18,.25,.264,-.005),(2.24,.245,.29,-.017),(2.4,.239,.275,-.013),(2.43,.23,.266,-.01),
    (2.46,.223,.253,0),(2.53,.177,.185,.01),(2.56,.09,.128,0),(2.57,.032,.045,0)],24,
    [ceramic,visor,rubber,strap],lambda i,c:2 if i in (0,2,5) else 3 if i==1 else 1 if i in (3,4) and c>.18 else 0)
parts=[helmet,block((0,-.273,2.425),(.26,.036,.055),rubber),block((0,-.293,2.427),(.16,.016,.021),led,.004),
       block((0,-.27,2.155),(.2,.108,.13),rubber,.035)]
for i in range(4):parts.append(block((0,-.324,2.12+i*.022),(.139,.01,.008),ceramic,.003,segments=1))
for s in [-1,1]:
    parts.append(block((s*.244,-.015,2.265),(.07,.151,.201),rubber,.03))
    parts.append(ring((s*.279,-.012,2.27),.058,.013,strap,(0,pi/2,0),14))
bind(parts,'Head')
bind([block((0,.282,1.62),(.53,.242,.55),rubber,.067),block((0,.4,1.62),(.433,.08,.44),ceramic,.034),
      block((0,.45,1.62),(.3,.03,.048),strap),block((0,-.249,1.68),(.33,.084,.205),rubber,.025),
      block((0,-.298,1.72),(.19,.015,.038),led,.004)]+
     [block((s*.215,-.195,1.68),(.077,.087,.529),strap,.018,(.02,s*.15,0)) for s in [-1,1]],'Torso')
for s,side in [(-1,'R'),(1,'L')]:
    bind([block((s*.258,-.058,.096),(.235,.337,.183),rubber,.065,segments=3),block((s*.258,-.06,.023),(.246,.369,.057),strap,.02)],'LowerLeg.'+side)
    bind([block((s*.256,-.151,.56),(.202,.104,.217),ceramic,.042)],'LowerLeg.'+side)
    bind([block((s*.52,.01,2.003),(.254,.28,.071),strap,.03)],'UpperArm.'+side)
join([body]+[o for o in meshes() if o!=body],'Field_Suit')
rig.data.pose_position='REST'
reduce(body,9800)
rig.data.pose_position='POSE'
uv(body)
select(body);bpy.ops.object.vertex_group_normalize_all(lock_active=False)
rig.scale=(.706,)*3
bpy.context.scene.frame_set(0)
save('researcher',rig)
