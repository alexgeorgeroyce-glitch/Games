extends Node3D
# Layout in metres. Static collision and navigation use the same footprints.
var resources:Dictionary
var mats={}
var barrier
var door:StaticBody3D
var lamps=[]
var colonies=[]
var zone_nodes=[[],[],[]]
var last_zone=-1

func visibility_at(z):
	var zone=0 if z> -7 else (1 if z> -22 else 2)
	var key=zone*2+int(opened)
	if last_zone==key:return
	last_zone=key
	for i in 3:
		var active=abs(zone-i)<=1 if opened else i==0
		for node in zone_nodes[i]:node.visible=active
var grid=AStarGrid2D.new()
var console=Vector3(4,0,-4)
var panel=Vector3(-8.72,1.18,2)
var opened=false
var obstacles=[]
var environment:Environment

func material(id, tint, surface="", emission=0.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	if surface!="":
		var path="res://surfaces/"+surface+"_"
		m.albedo_texture=load(path+"diff.jpg")
		m.normal_enabled=true
		m.normal_texture=load(path+"nor_gl.jpg")
		m.normal_scale=.48
		m.roughness_texture=load(path+"arm.jpg")
		m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture=m.roughness_texture
		m.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.metallic=.7
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*.3
	if emission>0:
		m.emission_enabled=true
		m.emission=m.albedo_color
		m.emission_energy_multiplier=emission
	mats[id]=m

func solid(pos,dim,block=true):
	var body=StaticBody3D.new()
	body.position=pos
	add_child(body)
	var collider=CollisionShape3D.new()
	collider.shape=BoxShape3D.new()
	collider.shape.size=dim
	body.add_child(collider)
	if block:obstacles.append(Rect2(Vector2(pos.x-dim.x*.5,pos.z-dim.z*.5),Vector2(dim.x,dim.z)).grow(.38))
	return body

func box(pos,dim,kind,collide=false,parent=null):
	var mesh=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.size=dim
	mesh.material_override=mats[kind]
	if parent==null:parent=self
	parent.add_child(mesh)
	mesh.position=pos
	if collide:solid(pos,dim)
	if dim.y<.085:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func sign3(text,pos,size,angle=0,color="e4f6ee",parent=null):
	var l=Label3D.new()
	l.font=preload("res://fonts/BarlowCondensed-SemiBold.ttf")
	l.text=text
	l.font_size=100
	l.pixel_size=size/100
	l.outline_size=0
	l.modulate=Color(color)
	l.double_sided=false
	l.position=pos
	l.rotation.y=angle
	if parent==null:parent=self
	parent.add_child(l)
	return l

func model(id,pos,angle=0,parent=null):
	var obj=resources[id].instantiate()
	if parent==null:parent=self
	parent.add_child(obj)
	obj.position=pos
	obj.rotation.y=angle
	return obj

func light(pos,color,energy,radius):
	var l=OmniLight3D.new()
	l.omni_range=radius
	l.light_color=Color(color)
	l.position=pos
	l.light_energy=energy
	add_child(l)
	lamps.append(l)
	return l

func pipe(a,b,r,kind):
	var o=MeshInstance3D.new()
	o.mesh=CylinderMesh.new()
	o.mesh.radial_segments=12
	o.mesh.top_radius=r
	o.mesh.bottom_radius=r
	o.mesh.height=a.distance_to(b)
	o.material_override=mats[kind]
	add_child(o)
	o.position=(a+b)/2
	var axis=(b-a).normalized()
	o.quaternion=Quaternion(Vector3.UP,axis)

func bench(x,z):
	var pos=Vector3(x,0,z)
	model("metal_office_desk",pos)
	solid(pos+Vector3.UP*.4,Vector3(2,.8,.97))
	model("industrial_microscope",pos+Vector3(.59,.8,.01),-.31)
	model("chemistry_set",pos+Vector3(-.45,.8,0))
	model("metal_stool_01",pos+Vector3(-.02,0,1.04))
	solid(pos+Vector3(-.02,.41,1.04),Vector3(.39,.82,.39))
	box(pos+Vector3(0,3.52,0),Vector3(2.35,.14,.5),"dark")
	box(pos+Vector3(0,3.44,0),Vector3(2.14,.035,.39),"tube")
	for s in [-1,1]:pipe(pos+Vector3(.9*s,3.53,0),pos+Vector3(.9*s,4.31,0),.018,"dark")
	light(pos+Vector3(0,3.14,0),"b4efed",2.35,6.6)

func build(bank):
	resources=bank
	material("concrete","9cabad","concrete_slab_wall")
	material("floor","a5b6bf","concrete_floor_worn_02")
	material("dirty","8d9494","brown_mud_leaves_01")
	material("iron","aaaaaa","metal_plate")
	material("rust","835655","rusty_painted_metal")
	material("wood","bfaf9f","coated_pine")
	material("dark","1d3137")
	material("teal","285255")
	material("paint","bc6a2d")
	material("tube","a3f7ed","",1.65)
	material("signal","ff5e24","",1.5)
	material("yellow","ffc955","",.75)
	var we=WorldEnvironment.new()
	environment=Environment.new()
	we.environment=environment
	add_child(we)
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("4d737c")
	environment.sky=Sky.new()
	var panorama=PanoramaSkyMaterial.new()
	panorama.panorama=load("res://surfaces/warehouse.hdr")
	environment.sky.sky_material=panorama
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("82a5ae")
	environment.ambient_light_energy=.28
	environment.tonemap_mode=Environment.TONE_MAPPER_ACES
	environment.fog_enabled=true
	environment.fog_density=.026
	environment.fog_light_color=Color("416271")
	environment.fog_light_energy=.51
	box(Vector3(0,-.15,-23),Vector3(30,.30,66),"floor")
	solid(Vector3(0,-.15,-23),Vector3(30,.3,66),false)
	box(Vector3(0,4.42,0),Vector3(18,.25,18),"dark")
	box(Vector3(0,2.2,9),Vector3(18.4,4.4,.32),"concrete",true)
	box(Vector3(0,5.69,-17),Vector3(24,.38,16),"iron")
	for s in [-1,1]:
		box(Vector3(s*9,2.2,0),Vector3(.32,4.4,18),"concrete",true)
		box(Vector3(s*8.81,.56,0),Vector3(.07,1.12,18),"teal")
		box(Vector3(s*8.76,1.14,0),Vector3(.07,.055,18),"paint")
		for z in [-8,-3,4,8]:
			box(Vector3(s*8.64,2.14,z),Vector3(.34,4.28,.43),"dark",true)
			box(Vector3(s*8.44,2.58,z),Vector3(.06,.76,.082),"tube")
		for d in [0,.29,.55]:
			pipe(Vector3(s*(1.68+d),3.96,8.9),Vector3(s*(1.68+d),3.96,-9),.088,"iron" if d else "paint")
		for z in [6,2,-2,-6]:
			box(Vector3(0,4.18,z),Vector3(17.7,.14,.2),"iron")
			box(Vector3(s*1.65,.009,z),Vector3(.048,.01,3.65),"paint")
		box(Vector3(s*6.98,2.77,-9),Vector3(10.04,5.54,.4),"concrete",true)
		box(Vector3(s*6.6,1,-8.76),Vector3(8.95,2,.1),"teal")
		box(Vector3(s*2.07,1.72,-8.7),Vector3(.3,3.44,.29),"dark")
		box(Vector3(s*2.07,2.12,-8.54),Vector3(.052,1.63,.03),"signal")
		box(Vector3(s*12,2.76,-17),Vector3(.38,5.52,16),"concrete",true)
		box(Vector3(s*7.7,2.76,-25),Vector3(8.6,5.52,.28),"concrete",true)
		for z in [-12,-17,-22]:
			box(Vector3(s*7,4.99,z),Vector3(9.5,.31,.28),"iron")
			box(Vector3(s*4,4.8,z),Vector3(2.4,.05,.19),"tube")
			light(Vector3(s*4,4.39,z),"a0d4ea",2.0,8)
			model("industrial_storage_cart",Vector3(s*8,0,z),s*.14)
			solid(Vector3(s*8,.66,z),Vector3(1.8,1.34,1.4))
			box(Vector3(s*2.7,.012,z),Vector3(.095,.015,4.84),"yellow")
		for z in [-31,-43,-53]:
			box(Vector3(s*10,6,z),Vector3(6,12,11.9),"concrete",true)
			box(Vector3(s*6,.005,z),Vector3(2,.01,11.8),"dirty")
			for y in [2.6,5.7,8.8]:
				box(Vector3(s*6.94,y,z),Vector3(.14,1.7,10),"dark")
				for j in [-3.6,-1.25,1.25,3.6]:
					box(Vector3(s*6.83,y,z+j),Vector3(.12,1.3,1.9),"yellow" if int(z+j+y)%5==0 else "teal")
			light(Vector3(s*4.8,4,z),"ffc28a",3.6,10)
		box(Vector3(s*4.85,.012,-40),Vector3(.08,.019,29),"paint")
		bench(s*4,1)
		bench(s*4,5.1)
		if s<0:bench(-4,-4)
		model("industrial_storage_cart",Vector3(s*7,0,-6.6),.25*s)
		solid(Vector3(s*7,.68,-6.6),Vector3(1.96,1.36,1.46))
		model("security_camera_01",Vector3(s*2.7,3.08,-8.47),s*.54)
		light(Vector3(s*2,2.69,-8.02),"ff5b2d",1.48,4)
		for y in [.44,.8,1.16,1.52]:
			box(Vector3(s*5.6,y,8.21),Vector3(4,.065,.72),"wood")
		for x in [3.65,7.56]:
			box(Vector3(s*x,1,8.21),Vector3(.068,2,.65),"dark")
		solid(Vector3(s*5.6,.82,8.21),Vector3(4,1.64,.72))
		model("chemistry_set",Vector3(s*5.6,1.559,8.2))
	for z in range(-27,-53,-3):box(Vector3(0,.01,z),Vector3(.15,.015,1.31),"yellow")
	barrier=solid(Vector3(0,4,-54),Vector3(16,8,.52))
	box(Vector3.ZERO,Vector3(16,8,.52),"teal",false,barrier)
	box(Vector3(0,4,-25),Vector3(6.8,.49,.46),"dark")
	sign3("02    /    EXTRACTION",Vector3(0,4,-24.74),.38)
	sign3("A  —  17",Vector3(-5,2.85,-8.76),.95,0,"e3dfc2")
	sign3("RESEARCH    /    04",Vector3(5,2.92,-8.76),.43)
	sign3("CONTAINMENT",Vector3(0,2.64,8.82),.63,PI)
	sign3("02    /    LOADING BAY",Vector3(0,3.68,-8.68),.32)
	sign3("01    /    RESTORE POWER",Vector3(-8.72,2.37,2),.23,PI/2,"ffb66b")
	sign3("02    /    RELEASE",Vector3(4,1.91,-4.54),.18,0,"84ffff")
	door=solid(Vector3(0,1.72,-9),Vector3(3.96,3.44,.34),false)
	box(Vector3.ZERO,Vector3(3.94,3.44,.34),"iron",false,door)
	for i in range(10):box(Vector3(0,-1.51+i*.327,.18),Vector3(3.92,.058,.037),"dark",false,door)
	box(Vector3(0,4.64,-9),Vector3(4,2.4,.4),"teal")
	box(Vector3(0,0,.22),Vector3(3.9,.22,.03),"paint",false,door)
	sign3("LOCK   /   02",Vector3(0,0,.242),.19,0,"ffeedb",door)
	model("power_box_01",panel,PI/2)
	model("portable_generator",Vector3(-8.17,0,2),PI/2)
	solid(Vector3(-8.15,.31,2),Vector3(.74,.62,1))
	light(panel+Vector3(.74,.8,0),"ff964d",1.72,4)
	model("metal_office_desk",console)
	model("classic_laptop",console+Vector3(0,.8,0))
	box(console+Vector3(.002,1.126,-.174),Vector3(.52,.326,.023),"teal")
	sign3("RS / 04\nACCESS",console+Vector3(0,1.13,-.159),.069)
	solid(console+Vector3.UP*.4,Vector3(2,.8,.99))
	light(console+Vector3(0,2.32,.67),"52ffff",1.54,5)
	# Wall lesions continue along the exit route. Smaller colonies stretch
	# across the floor and under benches to show older contamination.
	for d in [
		[Vector3(8.64,0,-.2),-PI/2,1.0],
		[Vector3(-8.62,.22,-5.43),PI/2,.86],
		[Vector3(-3.98,0,-8.59),0,.95],
		[Vector3(5.12,0,-24.76),0,1.05],
		[Vector3(-11.71,.24,-18.25),PI/2,.72],
	]:
		var patch=model("colony",d[0],d[1])
		patch.scale=Vector3.ONE*d[2]
		colonies.append([patch,patch.scale.z])
		light(d[0]+Vector3.UP*1.82+Vector3(0,0,.77).rotated(Vector3.UP,d[1]),"dc3f24",.78,3.2)
	for center in [Vector3(-3.55,.024,-4.83),Vector3(3.17,.024,1.72),Vector3(5.13,.024,-15.2)]:
		var patch=model("colony",center)
		patch.rotation=Vector3(-PI/2,.03,0)
		patch.scale=Vector3(.54,.16,.62)
		patch.position.z+=1.02
		patch.position.y=.02
		colonies.append([patch,patch.scale.z])
	sign3("CONTAMINATION   /   SURFACE CONTACT",Vector3(-5.36,2.23,-8.72),.19,0,"ffac68")
	for obj in get_children():
		if obj is StaticBody3D or obj is WorldEnvironment:continue
		var z=obj.position.z
		if obj is MeshInstance3D and obj.mesh is BoxMesh and obj.mesh.size.z>=29:continue
		zone_nodes[0 if z>= -9.4 else (1 if z> -25.4 else 2)].append(obj)
	visibility_at(0)
	grid.region=Rect2i(-18,-18,37,37)
	grid.cell_size=Vector2(.5,.5)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-18,19):
		for z in range(-18,19):
			for r in obstacles:
				if r.has_point(Vector2(x,z)*.5):
					grid.set_point_solid(Vector2i(x,z))
					break
func _physics_process(dt):
	for i in colonies.size():
		colonies[i][0].scale.z=colonies[i][1]*(1+.072*sin(Time.get_ticks_msec()*.0028+i))
	if door and opened:door.position.y=move_toward(door.position.y,5.36,dt*2.02)

