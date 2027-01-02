extends "res://scripts/facility.gd"

# All district coordinates share the extraction road's origin.
var points = {}
var lifts = []
var shutters = {}
var beacons = {}
var sun
var trees = []
var rng = RandomNumberGenerator.new()

# Roads and the service corridor overlap. Only obstacles intersecting
# a pedestrian at street level belong to the surface navigation grid.
func solid(pos,dim,block=true):
	return super.solid(pos,dim,block and pos.y-dim.y*.5<1.9 and pos.y+dim.y*.5>.15)

const SITES = {
	"grid": [-34,-92,"01   /   TURBINE HALL"],
	"depot": [-72,-92,"02   /   FREIGHT"],
	"home": [35,-92,"03   /   ROWAN HOUSE"],
	"ward": [72,-92,"04   /   INFIRMARY"],
	"lab": [-34,-159,"05   /   FIELD LAB B"],
	"evac": [0,-211,"06   /   MUSTER"]
}

func terrain(x1,x2,z1,z2,y=0.0):
	var p=Vector3((x1+x2)*.5,y-.15,(z1+z2)*.5)
	var size=Vector3(x2-x1,.3,z2-z1)
	box(p,size,"dirty" if y==0 else "floor")
	solid(p,size,false)

func road(x,z,length,east):
	var along=Vector3.RIGHT if east else Vector3.BACK
	var across=Vector3.BACK if east else Vector3.RIGHT
	var p=Vector3(x,.008,z)
	box(p,along*length+across*11+Vector3.UP*.013,"asphalt")
	for i in range(-length/2+3,length/2,7):
		box(p+along*i+Vector3.UP*.017,along*2.8+across*.13+Vector3.UP*.008,"paint")
	for side in [-1,1]:
		box(p+across*side*5+Vector3.UP*.014,along*length+across*.09+Vector3.UP*.01,"wood")
	for i in range(-length/2+10,length/2,33):
		var post=p+along*i+across*6.25
		pipe(post,post+Vector3.UP*6,.075,"iron")
		pipe(post+Vector3.UP*6,post+Vector3.UP*6-across*2,.07,"iron")
		box(post+Vector3.UP*5.9-across*2,Vector3(.53,.12,.53),"yellow")
		light(post+Vector3.UP*5.3-across*2,"ffaf6d",2.3,10)

func terminal(id,p,caption,device="classic_laptop"):
	points[id]=p+Vector3.UP*1.15
	if device=="classic_laptop":
		model("metal_office_desk",p)
		solid(p+Vector3.UP*.4,Vector3(2,.8,.9))
		model(device,p+Vector3.UP*.81)
	else:
		model(device,p)
		solid(p+Vector3.UP*.36,Vector3(1.2,.72,.82))
	beacons[id]=box(p+Vector3(0,1.68,-.38),Vector3(1.6,.048,.06),"yellow")
	sign3(caption,p+Vector3(0,1.96,-.38),.19,0,"ffd197")
	light(p+Vector3(0,2,.72),"ffb375",1.7,4)

func building(id):
	var data=SITES[id]
	var p=Vector3(data[0],0,data[1])
	var factory=id in ["depot","grid"]
	var home=id in ["home","ward"]
	var h=7.2 if factory else 4.6
	var skin="rust" if factory else ("wood" if home else "concrete")
	box(p,Vector3(22,.075,19),"wood" if home else "floor")
	box(p+Vector3(0,h,0),Vector3(23,.36,20),"iron",true)
	box(p+Vector3(0,h/2,-9),Vector3(22,h,.38),skin,true)
	for side in [-1,1]:
		box(p+Vector3(10.75*side,h/2,0),Vector3(.4,h,18),skin,true)
		box(p+Vector3(6.62*side,h/2,9),Vector3(8.65,h,.42),skin,true)
		box(p+Vector3(2.36*side,1.64,9.27),Vector3(.12,3.28,.1),"paint")
		for z in [-8,-3,3,8]:
			box(p+Vector3(10.45*side,h/2,z),Vector3(.4,h,.38),"dark")
			box(p+Vector3(10.44*side,2.6,z),Vector3(.44,.64,.1),"tube")
		for y in ([2,5,8] if home else [2]):
			box(p+Vector3(6.7*side,y,9.25),Vector3(6,1.36,.12),"dark")
			for j in [-2,0,2]:
				box(p+Vector3(6.7*side+j,y,9.33),Vector3(1.78,1.1,.08),"teal" if j or factory else "yellow")
		for z in [-4,4]:
			box(p+Vector3(4*side,h-.34,z),Vector3(4.3,.1,.23),"tube")
			light(p+Vector3(4*side,3.78,z),"edb883" if home else "a0d8e8",2.25,8.4)
	if home:
		box(p+Vector3(0,7,0),Vector3(21.9,5,18.4),"concrete",true)
		for y in [4.9,7.7]:
			box(p+Vector3(0,y-1.1,9.48),Vector3(22,.13,1.1),"iron")
	box(p+Vector3(0,(h+3.35)/2,9),Vector3(4.65,h-3.35,.44),skin,true)
	box(p+Vector3(0,3.98,9.33),Vector3(8.1,1.08,.19),"dark")
	sign3(data[2],p+Vector3(0,3.99,9.45),.44)
	box(p+Vector3(0,3.33,10.6),Vector3(7,.12,3.3),"iron")
	light(p+Vector3(0,3,10),"8cffeb",2.5,6)
	if id=="lab":
		var gate=solid(p+Vector3(0,1.67,9),Vector3(4.6,3.36,.36),false)
		box(Vector3.ZERO,Vector3(4.6,3.36,.36),"iron",false,gate)
		sign3("COLD LOCK",Vector3(0,0,.2),.28,0,"ff8855",gate)
		shutters[id]=gate
		for x in [-6,6]:
			for z in [-5,2]:bench(p.x+x,p.z+z)
		model("colony",p+Vector3(-3,0,-8.76))
		terminal("scope",p+Vector3(5,0,5),"SLIDE   /   17","industrial_microscope")
	elif factory:
		for s in [-1,1]:
			for z in [-5,0,5]:
				var corner=p+Vector3(s*7,.06,z)
				model("industrial_storage_cart" if id=="depot" else "portable_generator",corner)
				solid(corner+Vector3.UP*.65,Vector3(2,1.3,1.45))
				for y in [2.3,4.6]:
					box(corner+Vector3.UP*y,Vector3(4,.14,3.1),"iron")
					if id=="depot":box(corner+Vector3.UP*(y+.85),Vector3(3.4,1.52,2.7),"wood")
				for x in [-1.85,1.85]:
					box(corner+Vector3(x,2.4,0),Vector3(.13,4.8,.13),"paint")
			for y in [4,4.6,5.2]:
				pipe(p+Vector3(s*4,y,-9),p+Vector3(s*4,y,9),.18,"rust")
		if id=="grid":
			for j in 3:terminal("bus"+str(j),p+Vector3(-4+j*4,.05,3),"BUS  "+["I","II","III"][j],"portable_generator")
		else:
			for x in [-3,3]:
				var crate=RigidBody3D.new()
				add_child(crate)
				crate.position=p+Vector3(x,.65,4)
				crate.mass=2.4
				box(Vector3.ZERO,Vector3.ONE,"wood",false,crate)
				var hit=CollisionShape3D.new()
				hit.shape=BoxShape3D.new()
				crate.add_child(hit)
	else:
		for s in [-1,1]:
			box(p+Vector3(s*7,1.7,-1),Vector3(7,3.4,.2),"teal",true)
			for z in [-6,2,5]:
				var q=p+Vector3(s*7,.06,z)
				box(q+Vector3.UP*.24,Vector3(3.2,.46,1.5),"dark",true)
				box(q+Vector3.UP*.56,Vector3(3.1,.23,1.49),"wood" if id=="home" else "teal")
				box(q+Vector3(s*1.18,.74,0),Vector3(.56,.18,1.32),"concrete")
				model("metal_stool_01",q-Vector3(s*2,0,0))
				if id=="ward":model("chemistry_set",q+Vector3(0,.69,0))
		if id=="evac":
			terminal("send",p+Vector3(-4,.05,4),"UPLINK   /   SEA")
			terminal("seal",p+Vector3(4,.05,4),"ISOLATE   /   LAND")
		if id=="home":model("colony",p+Vector3(-6,.1,-1.13),PI)
	terminal(id,p+Vector3(0,.05,-5),data[2],"industrial_storage_cart" if id=="depot" else "classic_laptop")

func underpass():
	# Two open shafts in a continuous deck. A platform and its passenger
	# travel together. The transport stays above the service level.
	terrain(14,20,-180,-102,-5)
	terrain(14,20,-174,-108)
	for x in [14,20]:
		box(Vector3(x,-2.5,-141),Vector3(.26,5,78),"concrete",true)
		for y in [-2,-1.4]:
			pipe(Vector3(x+(.42 if x==14 else -.42),y,-179),Vector3(x+(.42 if x==14 else -.42),y,-103),.23,"rust")
	for z in [-180,-102]:box(Vector3(17,-2.5,z),Vector3(6,5,.3),"iron",true)
	for z in range(-171,-109,10):
		box(Vector3(17,-.52,z),Vector3(2,.18,.3),"signal")
		light(Vector3(17,-1,z),"ff7341",2.8,8)
	for z in [-105,-177]:
		var lift=solid(Vector3(17,-.16,z),Vector3(5.6,.32,5.6),false)
		box(Vector3.ZERO,Vector3(5.6,.32,5.6),"iron",false,lift)
		for offset in [-2.5,2.5]:
			box(Vector3(offset,.17,0),Vector3(.12,.02,5.3),"yellow",false,lift)
		lifts.append(lift)
		for x in [14,20]:box(Vector3(x,.6,z),Vector3(.27,1.2,6),"paint",true)
		sign3("LIFT   /   SERVICE",Vector3(17,2.75,z-2.8),.33)
		box(Vector3(17,2.75,z-2.95),Vector3(6,.82,.2),"dark")
		light(Vector3(17,2,z),"96dfff",2.1,7)
	terminal("duct",Vector3(16,-5,-142),"BYPASS   /   9")
	model("colony",Vector3(19.78,-5,-139),-PI/2)

func catchment():
	var water=box(Vector3(42,.08,-148),Vector3(34,.1,35),"teal")
	var shader=Shader.new()
	shader.code="""shader_type spatial;
	varying vec3 p;
	void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
	void fragment(){
	float a=sin(p.x*4.0+p.z*2.1+TIME*1.7+sin(p.z*2.0-TIME));
	float b=sin(p.z*6.2+TIME*2.3);
	NORMAL=normalize(NORMAL+vec3(a*.17,b*.07,b*.16));
	ALBEDO=mix(vec3(.012,.07,.072),vec3(.11,.29,.26),pow(abs(a*b),5.0));
	ROUGHNESS=.19;METALLIC=.42;}"""
	var m=ShaderMaterial.new()
	m.shader=shader
	water.material_override=m
	for x in [25,59]:box(Vector3(x,.25,-148),Vector3(.52,.52,35),"concrete",true)
	for z in [-165.5,-130.5]:box(Vector3(42,.25,z),Vector3(34,.52,.55),"concrete",true)
	for x in [40,44]:pipe(Vector3(x,.52,-165),Vector3(x,.52,-151),.41,"rust")
	box(Vector3(42,.25,-159),Vector3(3.8,.28,16),"iron")
	terminal("water",Vector3(42,.41,-154),"INTAKE  /  17","portable_generator")
	for i in 115:
		var x=rng.randf_range(-96,-51)
		var z=rng.randf_range(-180,-128)
		if absf(x+74)<3.5 or absf(z+151)<3:continue
		var tree=model("fir",Vector3(x,0,z),rng.randf_range(0,TAU))
		tree.scale=Vector3.ONE*rng.randf_range(.77,1.64)
		trees.append(tree)
		solid(Vector3(x,2,z),Vector3(.49,4,.49))
	for x in [-78,-70]:
		pipe(Vector3(x,0,-152),Vector3(-74,16,-152),.22,"iron")
	for y in [8,13,16]:
		box(Vector3(-74,y,-152),Vector3(4,.16,.25),"signal")
	light(Vector3(-74,3,-151),"ff8031",3,9)
	terminal("radio",Vector3(-74,0,-151),"REPEATER   /   61")

func make(bank):
	resources=bank
	rng.seed=1713
	material("asphalt","53616a","concrete_floor_worn_02")
	mats.asphalt.roughness=.58
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("112838")
	sky.sky_horizon_color=Color("a98169")
	sky.ground_horizon_color=sky.sky_horizon_color
	sky.ground_bottom_color=Color("15212a")
	sky.sun_angle_max=12
	environment.sky=Sky.new()
	environment.sky.sky_material=sky
	environment.background_mode=Environment.BG_SKY
	environment.background_energy_multiplier=.67
	terrain(-100,14,-232,-56)
	terrain(20,100,-232,-56)
	terrain(14,20,-102,-56)
	terrain(14,20,-232,-180)
	for x in [-100,100]:box(Vector3(x,3,-144),Vector3(.65,6,176),"concrete",true)
	for x in [-53.5,53.5]:box(Vector3(x,3,-56),Vector3(93,6,.8),"concrete",true)
	box(Vector3(0,3,-232),Vector3(200,6,.8),"concrete",true)
	for z in [-69,-119,-189]:road(0,z,182,true)
	road(0,-127,142,false)
	for x in [-54,79]:road(x,-96,56,false)
	for id in SITES:building(id)
	for x in [-89,-58,12,86]:
		for z in [-78,-104]:
			model("industrial_storage_cart",Vector3(x,0,z),rng.randf_range(-.35,.35))
			solid(Vector3(x,.65,z),Vector3(1.9,1.3,1.6))
	for side in [-1,1]:
		for j in 4:
			var p=Vector3(42+side*10,0,-174+j*2.1)
			pipe(p,p+Vector3.UP*3,.65,"rust")
			pipe(p+Vector3.UP*3,Vector3(p.x,3,-164),.45,"iron")
			solid(p+Vector3.UP*1.5,Vector3(1.3,3,1.3))
	for z in [-85,-135,-185]:
		for x in [-93,93]:
			pipe(Vector3(x,0,z),Vector3(x,14,z),.26,"dark")
			box(Vector3(x,13,z),Vector3(6,.34,.36),"iron")
			for dx in [-2,2]:
				pipe(Vector3(x+dx,13,z),Vector3(x+dx,11,z-25),.053,"dark")
				pipe(Vector3(x+dx,11,z-25),Vector3(x+dx,13,z-50),.053,"dark")
	underpass()
	catchment()
	for x in [-93,-87,-81,-23,-17]:
		var h=rng.randf_range(16,29)
		pipe(Vector3(x,0,-216),Vector3(x,h,-216),3.4,"rust")
		for y in [h-6,h-3,h]:pipe(Vector3(x,y-.44,-216),Vector3(x,y,-216),3.5,"paint")
	sign3("WEST     /     POWER                        EAST     /     HOUSING",Vector3(0,5,-64),.51)
	box(Vector3(0,5,-64.2),Vector3(16,1.4,.28),"dark")
	for x in [-7,7]:pipe(Vector3(x,0,-64),Vector3(x,5,-64),.17,"iron")
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-21,-47,0)
	sun.light_color=Color("ffd3ae")
	sun.light_energy=.82
	# Meter cells, static obstacles rasterised once.
	grid.region=Rect2i(-99,-231,199,175)
	grid.cell_size=Vector2.ONE
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for r in obstacles:
		for x in range(ceili(r.position.x),floori(r.end.x)+1):
			for z in range(ceili(r.position.y),floori(r.end.y)+1):
				if grid.is_in_bounds(x,z):grid.set_point_solid(Vector2i(x,z))
	for z in [-105,-177]:grid.fill_solid_region(Rect2i(14,z-3,7,7))
	grid.fill_solid_region(Rect2i(25,-166,35,37))
	grid.fill_solid_region(Rect2i(-36,-150,5,1))
	for mesh in find_children("*","GeometryInstance3D",true,false):
		if mesh is MeshInstance3D and mesh.mesh is BoxMesh and mesh.mesh.size.length()>30:continue
		mesh.visibility_range_end=82 if mesh.get_parent()==self else 53
		mesh.visibility_range_end_margin=4
		mesh.lod_bias=.62
	for l in lamps:l.distance_fade_enabled=true;l.distance_fade_begin=32;l.distance_fade_length=11

func unlock(instant=false):
	grid.fill_solid_region(Rect2i(-36,-150,5,1),false)
	if instant:shutters.lab.position.y=5.1
	else:create_tween().tween_property(shutters.lab,"position:y",5.1,1.65)
