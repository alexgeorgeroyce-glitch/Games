# Kenney Car Kit van refitted as a sample transport. Retain its four wheel origins.
reset()
bpy.ops.import_scene.gltf(filepath=str(src/'originals/van.glb'))
body=bpy.data.objects['body'];wheels=[o for o in meshes() if o!=body]
steel=mat('Enamel',(.425,.534,.49),.24,.42,'concrete_slab_wall')
trim=mat('Bumper',(.023,.043,.055),.35,.42)
glass=mat('Glazing',(.06,.15,.19),.23,.16)
p=glass.node_tree.nodes.get('Principled BSDF');p.inputs['Alpha'].default_value=.36
glass.surface_render_method='BLENDED'
seat=mat('Seats',(.06,.1,.12),texture='cotton_jersey')
orange=mat('Warning',(.95,.21,.018),.15)
tail=mat('Brake light',(1,.03,.01),glow=1)
lamp=mat('Lamp',(1,.76,.34),glow=1.7)
pixels=bpy.data.images['colormap'].pixels[:]
for m in (trim,steel,glass,lamp,tail):body.data.materials.append(m)
for poly in body.data.polygons:
    u,v=body.data.uv_layers.active.data[poly.loop_start].uv
    i=(int(v*512)*512+int(u*512))*4
    r,g,b=pixels[i:i+3]
    poly.material_index=3 if b>.98 and poly.center.z>.6 else 2 if b>.69 and r<.6 else 4 if r>.9 and g>.6 and b<.45 else 5 if r>.75 and g<.55 else 1
weld(body);uv(body)
for s in (-1,1):
    x=s*.289
    block((x,-.38,.724),(.431,.375,.103),seat,.044,segments=3)
    block((x,-.19,.894),(.42,.115,.39),seat,.048,(-.11,0,0),3)
    block((x,-.165,1.136),(.245,.105,.148),trim,.04)
    block((s*.636,-.757,.93),(.186,.079,.145),trim,.03)
    block((s*.659,-.71,.93),(.129,.019,.104),glass,.009)
    block((s*.57,.46,.703),(.014,1.59,.078),orange,.006)
    block((s*.565,-.347,.754),(.022,.154,.031),trim)
    block((s*.369,1.36,.829),(.141,.04,.265),tail,.016)
    block((s*.47,.31,1.359),(.036,1.77,.039),trim)
    for y in (.09,.27,.45,.63,.81):
        block((s*.565,y,1.016),(.019,.121,.29),trim,.008,(.21,0,0),1)
    for y in (-.73,.754):
        block((s*.658,y,.597),(.049,.684,.059),trim,.021)
block((0,-.716,.774),(.965,.153,.159),trim,.03)
block((0,-.65,.814),(.25,.077,.111),lamp)
ring((-.266,-.569,.858),.116,.016,trim,(1.09,0,0),28)
block((-.266,-.569,.858),(.211,.036,.036),trim)
block((-.266,-.628,.803),(.047,.18,.046),trim,.009,(.67,0,0))
block((0,-.218,1.371),(.899,.168,.047),trim)
for i in range(7):
    block(((i-3)*.119,-.218,1.422),(.102,.143,.07),lamp if i in (0,6) else orange,.018)
for i in range(7):
    block((0,-1.257,.423+i*.032),(.682,.032,.019),trim,.005,segments=1)
for y in (.14,.51,.9):block((0,y,1.385),(1.01,.052,.032),trim)
join([body]+[o for o in meshes() if o!=body and o not in wheels],'Chassis')
for o in meshes():
    o.scale*=1.32;o.location*=1.32
save('transport')
