# Reuse the Suture tissue, loft sections and shell materials on a wall colony.
exec((root/'production/organism.py').read_text().split('rootbone=bone(')[0])
rng=np.random.default_rng(7)
for i in range(16):
    a=2*pi*i/16
    radius=rng.uniform(.81,1.79)
    def frond(t):
        theta=a+.24*sin(4*t+a)+.36*t
        return Vector((t*radius*cos(theta),-.011-.245*(1-t)**3-.038*sin(t*13+a),1.74+t*radius*sin(theta)))
    loft([(*frond(t),.095*(1.02-t)) for t in np.linspace(.02,1,15)],8,0,'wall',.7,.15)
    for side in [-1,1]:
        start=frond(.43);end=frond(.92)
        loft([(*(start.lerp(end,t)+Vector((sin(a),0,-cos(a)))*(.48*side*t)),.043*(1.04-t)) for t in np.linspace(0,1,6)],6,0,'wall')
for j in range(7):
    a=j*2*pi/7
    def offset(t):
        r=.31+.13*sin(pi*t)
        return (cos(a+t*.44)*r,-.08-.42*t,1.74+sin(a+t*.44)*r)
    loft([(*offset(t),.14*(1.03-t*t)) for t in np.linspace(0,1,7)],10,1,'wall',.78,.09)
for i in range(13):
    x,z=rng.uniform(-.28,.28,2);r=rng.uniform(.083,.158)
    loft([(x,-.266-t*.18,1.73+z+t*.09,r*sin(t*pi)) for t in [.04,.19,.36,.58,.75,.92,.99]],10,[0,0,4,4,3,3],'wall',1.1,.05)
mesh=bpy.data.meshes.new('Wall_Colony');mesh.from_pydata(vs,[],fs);mesh.update()
for m in materials:mesh.materials.append(m)
for face,slot in zip(mesh.polygons,slots):face.material_index=slot;face.use_smooth=True
ob=bpy.data.objects.new('Anchored colony',mesh);bpy.context.collection.objects.link(ob)
uv(ob)
save('colony')
