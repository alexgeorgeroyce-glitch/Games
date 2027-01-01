"""The Suture. Build an original six-limbed benthic organism, skin and three clips."""
import numpy as np
reset()
# Seamless veined skin maps. Store packed data inside Blender and GLB.
def skin():
    m=mat('Vascular mantle',(.18,.04,.03))
    nodes=m.node_tree.nodes;link=m.node_tree.links.new;p=nodes.get('Principled BSDF')
    y,x=np.mgrid[0:1024,0:1024]*2*pi/1024
    rng=np.random.default_rng(804)
    f=sum(np.sin(x*i+y*j+phi)/max(1,(i*i+j*j)**.45) for i,j,phi in rng.integers(-12,13,(42,3)))
    veins=np.exp(-8*np.abs(np.sin(8*x+3*f+np.sin(3*y))))
    h=f*.35+veins*.24+.09*np.sin(35*y+9*f)+rng.normal(0,.018,x.shape)
    def image(name,rgb,linear=False):
        im=bpy.data.images.new(name,1024,1024,alpha=False)
        if linear:im.colorspace_settings.name='Non-Color'
        im.pixels.foreach_set(np.clip(np.dstack((*rgb,np.ones_like(x))),0,1).astype('f').ravel())
        im.pack()
        t=nodes.new('ShaderNodeTexImage');t.image=im;return t.outputs[0]
    link(image('Mantle',(.097+.048*h+.22*veins,.018+.017*h+.025*veins,.025+.012*h+.017*veins)),p.inputs['Base Color'])
    a,b=np.gradient(h);n=nodes.new('ShaderNodeNormalMap')
    link(image('Raised capillaries',(.5-b*1.65,.5-a*1.65,1-a*a-b*b),True),n.inputs[1]);link(n.outputs[0],p.inputs['Normal'])
    t=nodes.new('ShaderNodeSeparateColor')
    link(image('Membrane ARM',(np.ones_like(x),.32-h*.13,np.zeros_like(x)),True),t.inputs[0])
    link(t.outputs[1],p.inputs['Roughness']);link(t.outputs[2],p.inputs['Metallic'])
    return m
materials=[skin(),mat('Opaline cuticle',(.45,.32,.15),.09,.28),mat('Obsidian',(.011,.026,.03),.34,.22),
           mat('Signal organs',(1,.139,.019),glow=3),mat('Striae',(.28,.04,.024),.1,.31)]
vs=[];fs=[];slots=[];weights=[];bones={}
def bone(name,start,end,parent=None):
    bones[name]=(Vector(start),Vector(end),parent)
    return name
def loft(rows,n,material,group,flat=1,flute=0):
    start=len(vs)
    pts=[Vector(r[:3]) for r in rows]
    for i,(pt,row) in enumerate(zip(pts,rows)):
        direction=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        if not i:side=direction.cross(Vector((0,0,1) if abs(direction.z)<.96 else (0,1,0))).normalized()
        side=(side-side.dot(direction)*direction).normalized()
        up=direction.cross(side)
        for j in range(n):
            a=2*pi*j/n
            pos=pt+float(row[3])*(1+flute*cos(5*a))*(cos(a)*side+flat*sin(a)*up)
            vs.append(pos);weights.append(group if isinstance(group,str) else group[i])
            if i:
                k=start+(i-1)*n+j;l=start+(i-1)*n+(j+1)%n
                fs.append((k,l,l+n,k+n));slots.append(material if isinstance(material,int) else material[i-1])
    fs.extend([tuple(range(start+n-1,start-1,-1)),tuple(range(len(vs)-n,len(vs)))])
    slots.extend([slots[-1]]*2)
rootbone=bone('Mantle',(0,.4,.75),(0,-.44,.81))
head=bone('Crown',(0,-.44,.81),(0,-.97,.67),rootbone)
tail=bone('Keel',(0,.4,.75),(0,1.17,.52),rootbone)
loft([(0,y,z,r) for y,z,r in [(-1.04,.58,.028),(-.97,.61,.14),(-.9,.66,.23),(-.8,.74,.32),(-.67,.79,.37),(-.55,.81,.35),(-.41,.8,.294),(-.3,.8,.345),(-.15,.8,.379),(0,.79,.31),(.18,.78,.29),(.35,.75,.326),(.47,.72,.36),(.64,.7,.378),(.78,.67,.34),(.9,.61,.23),(1.07,.55,.112),(1.27,.42,.03),(1.43,.41,.003)]] ,24,0,[head]*5+[{head:.6,rootbone:.4}]+[rootbone]*6+[{rootbone:.36,tail:.64}]+[tail]*6,.85,.06)
for s in (-1,1):
    # Swept front shell, exposed crest spines and sensory barbels.
    loft([(s*x,y,z,r) for x,y,z,r in [(.03,-1.09,.61,.006),(.119,-1.01,.71,.077),(.177,-.911,.819,.146),(.211,-.786,.932,.19),(.199,-.594,1.016,.182),(.211,-.454,1.066,.125),(.265,-.244,1.16,.065),(.323,-.1,1.284,.003)]],18,1,head,.66,.07)
    for j in range(4):
        x=s*(.076+j*.038);y=-1.065+j*.033;z=.656+j*.021
        loft([(x,y-.034,z-.044,.004),(x,y,z,.031-j*.003),(x,y+.045,z+.03,.005)],10,3,head)
    for j in range(7):
        y=-.37+j*.169;z=.8-.17*max(0,y);r=.33+.039*cos(7*y)
        part=rootbone if j<5 else tail
        loft([(s*x,y+d,z+v,w) for x,d,v,w in [(.028,0,.24,.042),(.179,.032,.274,.09),(r,.02,.163,.097),(r+.019,-.015,.016,.073),(r-.048,-.041,-.103,.049),(.16,-.104,-.267,.004)]],12,1,part,.59,.055)
        loft([(s*.07,y,z+.193,.066),(s*.075,y+.042,z+.323,.064),(s*.097,y+.16,z+.39+.06*sin(j),.006)],10,2,part)
        loft([(s*r,y+.056,z+.039,.025),(s*(r+.021),y+.09,z+.045,.035),(s*r,y+.131,z+.066,.007)],8,3,part)
    for j in range(3):
        a=bone('Limb_%d_%d'%(s,j),(s*.225,-.39+j*.41,.79),(s*(.838+.109*(j==1)),-.765+j*.769,1.143-.116*j),rootbone)
        h,k,_=bones[a];foot=Vector((s*(.998+.18*(j==1)),-1.143+j*1.106,.109))
        b=bone('Shin_%d_%d'%(s,j),k,foot,a)
        def limb(start,end,profile,slot,group):
            loft([(*(start.lerp(end,t)),r) for t,r in profile],12,slot,group,.8,.095)
        limb(h,k,[(0,.069),(.138,.119),(.312,.096),(.59,.063),(.74,.079),(.96,.118),(1.058,.043)],[0,0,2,2,1,1],a)
        limb(k,foot,[(-.025,.032),(.048,.085),(.125,.101),(.252,.091),(.44,.039),(.61,.03),(.821,.039),(.977,.042),(1,.025)],[2,1,1,1,2,2,0,2],b)
        loft([(*k,.073),(k.x+s*.092,k.y+.074,k.z+.11,.044),(k.x+s*.136,k.y+.15,k.z+.231,.002)],12,1,a)
        for toe in (-1,1):
            loft([(*foot,.03),(foot.x+s*.05,foot.y+toe*.032,.052,.04),(foot.x+s*.153,foot.y+toe*.102,.018,.014),(foot.x+s*.21,foot.y+toe*.128,.012,.002)],9,2,b)
    for j in range(3):
        t=bone('Whisker_%d_%d'%(s,j),(s*.167,-.891,.59),(s*.4,-1.35,.38),head)
        loft([(s*(.165+.11*sin(u*4+j)+u*(.35+j*.093)),-.893-u*(.36+.16*j),.588-.246*u+.094*sin(u*6+j),.049*(1.04-u)) for u in np.linspace(0,1,12)],8,[0]*6+[2]*3+[3]*2,t)
    loft([(s*.222,.7,.689,.086),(s*.286,.916,.738,.091),(s*.365,1.124,.802,.073),(s*.402,1.38,.973,.047),(s*.38,1.663,1.07,.005)],14,1,tail)
mesh=bpy.data.meshes.new('Suture');mesh.from_pydata(vs,[],fs);mesh.update()
for m in materials:mesh.materials.append(m)
for face,slot in zip(mesh.polygons,slots):face.material_index=slot;face.use_smooth=True
ob=bpy.data.objects.new('Suture',mesh);bpy.context.collection.objects.link(ob)
uv(ob)
arm=bpy.data.armatures.new('Suture');rig=bpy.data.objects.new('Locomotor',arm)
bpy.context.collection.objects.link(rig);select(rig);bpy.ops.object.mode_set(mode='EDIT')
for name,(h,k,parent) in bones.items():
    b=arm.edit_bones.new(name);b.head=h;b.tail=k
    if parent:b.parent=arm.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
for name in bones:ob.vertex_groups.new(name=name)
for i,w in enumerate(weights):
    for key,v in ({w:1} if isinstance(w,str) else w).items():ob.vertex_groups[key].add([i],v,'REPLACE')
ob.parent=rig;ob.modifiers.new('Skin','ARMATURE').object=rig
data=rig.animation_data_create()
for clip,duration in [('Idle',72),('Scuttle',20),('Assimilate',36),('Lunge',14),('Emerge',34),('Settle',20)]:
    action=bpy.data.actions.new(clip);data.action=action
    for frame in range(0,duration+1,2):
        phase=frame/duration*2*pi; amount=.5-.5*cos(phase)
        for name,pose in rig.pose.bones.items():
            axis=Vector((1,0,0));angle=0
            if name.startswith(('Limb','Shin')):
                _,side,index=name.split('_');s=int(side);j=int(index)
                a=phase+(j+(s==1))*pi
                if clip=='Scuttle':
                    lift=max(0,sin(a));sweep=cos(a)
                    if name.startswith('Limb'):
                        axis=Vector((0,-s*.215*lift,s*.269*sweep));angle=axis.length
                    else:angle=.196*s*lift;axis=Vector((0,1,0))
                else:angle=s*amount*({'Assimilate':.32,'Lunge':.39,'Emerge':.54,'Settle':.17}.get(clip,.032));axis=Vector((0,1,0))
            elif name.startswith('Whisker'):angle=.29*sin(phase+int(name[-1])*1.7)
            elif name=='Mantle':
                bob=.038*amount if clip=='Idle' else .026*sin(phase*2) if clip=='Scuttle' else {'Lunge':-.12,'Emerge':.43,'Settle':-.07}.get(clip,.192)*amount
                pose.location=pose.bone.matrix_local.to_3x3().inverted()@Vector((0,0,bob))
                pose.keyframe_insert('location',frame=frame)
            elif name=='Crown':
                angle={'Assimilate':-.55,'Lunge':.73,'Emerge':-.75,'Settle':.28}.get(clip,.12)*amount
                if clip in ('Lunge','Emerge'):axis=Vector((1,.15,0))
            else:angle=.14*sin(phase+.9)
            pose.rotation_quaternion=Quaternion(pose.bone.matrix_local.to_3x3().inverted()@axis,angle)
            pose.keyframe_insert('rotation_quaternion',frame=frame)
    data.action=None;track=data.nla_tracks.new();track.name=clip;track.strips.new(clip,0,action)
bpy.context.scene.frame_set(0)
save('organism',rig)
