extends Node
const District=preload("res://scripts/district.gd")
const Crew=preload("res://scripts/crew.gd")
const FORMS=["Vagrant","Concealment","Assimilator","Architect"]
const PLACES={"grid":"Turbine hall","depot":"Freight","home":"Rowan House","ward":"Infirmary","water":"Basin","radio":"Forest relay","duct":"Service tunnel","lab":"Field lab B","evac":"Muster hall","scope":"Microscope","send":"Sea uplink","seal":"Land cutoff"}
const NOTES={
	"grid":"VALE   /   Bus II feeds the loop back into itself. Start the outside pair. Leave the middle dark.",
	"depot":"MANIFEST   /   One ceramic link. Six empty seats. The bus came back on its own.",
	"home":"MIRA   /   The tenants signed out this morning. Vale sealed every door last night.\nA second sheet carries every signature in the same hand.",
	"ward":"TRIAGE   /   Three beds are still warm. The night shift left a hand crank for the shelter beacon.",
	"water":"INTAKE   /   Under the surface every ripple comes back twice. A second pulse answers from B.",
	"radio":"VALE   /   Empty bus. Everyone is talking through the radio. Mira wants the carrier cut.",
	"duct":"WORK ORDER   /   Field lab B is listening to the intake. The bypass opens the maintenance shutter.",
	"scope":"SLIDE 17   /   Every fibre contracts in time with the muster call. A name is enough to wake it.",
	"lab":"MIRA   /   No second specimen. The voices on the line are still part of the Suture.\nThe muster request gives it a route through the sea gate.",
	"evac":"DISPATCH   /   Transmit the roll to open the sea gate, or isolate the land circuit.\nOnce the line is cut we cannot call the bus back."
}
var app
var world
var flags={}
var residue=[]
var patches=[]
var followers=[]
var form=0
var mask
var stock=0
var ending=""
var tracking=""
var recent=""
var ride=null
var lift_time=0.0
var from_y=0.0
var npc_start=0
var evac_count=0
var watch=preload("res://scripts/night_watch.gd").new()
var panel
var morphs=[]
var radio_player
var cycle=0.0
var station=""
var drift=0.0
var pulse=0.0


func setup(game):
	app=game
	world=District.new()
	add_child(world)
	world.environment=app.site.environment
	world.mats=app.site.mats
	world.make(app.bank)
	app.site.environment.fog_density=.014
	app.site.environment.fog_light_color=Color("658893")
	app.site.environment.ambient_light_energy=.56
	app.camera.far=114
	watch.setup(self)
	radio_player=AudioStreamPlayer.new()
	add_child(radio_player)
	radio_player.volume_db=-5
	npc_start=app.crew.size()
	for i in npc_start:app.crew[i].disappear()
	for pair in [["grid","depot"],["depot","grid"],["ward","home"],["home","ward"],["evac","radio"],["radio","evac"],["grid","home"],["ward","evac"]]:
		var route=[]
		for id in pair:
			var p=world.points[id]
			route.append(Vector2(p.x,p.z+2))
			route.append(Vector2(p.x,p.z+16 if id!="evac" else p.z+19))
		var npc=Crew.new()
		app.scene.add_child(npc)
		var offset=1 if app.crew.size()>=npc_start+6 else 0
		npc.setup(world,Vector3(route[offset].x,.1,route[offset].y),0)
		npc.route=route
		npc.cursor=offset
		npc.outside=true
		npc.timer=.6+app.crew.size()*.21
		app.crew.append(npc)
	if app.alien:
		mask=world.model("researcher",Vector3.ZERO,PI,app.player)
		mask.visible=false
		for mesh in app.suit.find_children("*","MeshInstance3D",true,false):
			if mesh.get_blend_shape_count()>=2:morphs.append(mesh)
		for clip in ["Walk","Idle","Run"]:
			mask.find_child("AnimationPlayer",true,false).get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	else:
		grow(Vector3(32,.07,-95),1)
		grow(Vector3(-38,.07,-165),2)
	app.ui.hud()
	tell("A–17 CLEAR    /    Free air     •     M   District map and field notes")

func tell(line):
	app.ui.message(line)
	app.ui.logtime=5.6

func record(id):
	flags[id]=true
	if tracking==id:tracking=""
	recent=id
	if world.beacons.has(id):world.beacons[id].material_override=world.mats.tube
	if id in ["home","radio","lab","evac","send","seal"]:
		radio_player.stream=load("res://sound/call_"+id+".wav")
		radio_player.play()
	app.mix.effect("relay",app.player.position)
	tell(NOTES.get(id,"Circuit closed").split("\n")[0])

func next():
	if tracking!="":return tracking
	if ending!="":return ""
	if app.alien:
		if not flags.has("water"):return "water"
		if not flags.has("chamber"):return "lab" if flags.has("duct") else "duct"
		if not flags.has("radio"):return "radio"
	else:
		if not flags.has("depot"):return "depot"
		if not flags.has("grid"):return "grid"
		if not flags.has("online"):
			for j in ["bus0","bus1","bus2"]:
				if flags.has(j)!=(j!="bus1"):return j
		if not flags.has("water"):return "water"
		if not flags.has("duct"):return "duct"
		if not flags.has("scope"):return "scope"
		if not flags.has("radio"):return "radio"
	if not flags.has("lab"):return "lab"
	if watch.active():return "night"
	if not flags.has("evac"):return "evac"
	return "send"

func target():
	var id=next()
	if id=="night":return watch.target()
	if id=="":return app.player.position
	if id=="duct" and app.player.position.y> -2:
		return nearest_lift().position+Vector3.UP
	if id!="duct" and app.player.position.y< -2:return nearest_lift().position+Vector3.UP
	return world.points[id]

func objective():
	var id=next()
	if id=="night":return watch.objective()
	if tracking!="":return "Explore   /   "+PLACES[id]
	if id=="":return "Free roam    /    "+ending
	if id=="duct" and app.player.position.y> -2:return "Ride the service lift below"
	if id!="duct" and app.player.position.y< -2:return "Return to street level"
	if id.begins_with("bus"):return "Power I + III    /    Leave II dark"
	if id=="send":return "Choose sea (left) or land (right)"
	if id=="lab" and app.alien and not flags.has("chamber"):return "Build chamber at lab    /    3 mass"
	return {"depot":"Recover a link   /   Freight","grid":"Install link   /   Turbine hall","water":"Read the pulse   /   Basin","duct":"Release lab B   /   Bypass","scope":"Examine slide 17","radio":"Tune the forest relay","lab":"Decode the recording   /   Lab B","evac":"Answer dispatch   /   Muster"}.get(id,id)

func nearest_lift():
	var a=world.lifts[0]
	var b=world.lifts[1]
	return a if app.player.position.distance_to(a.position)<app.player.position.distance_to(b.position) else b

func nearby():
	var p=app.player.position
	if ride:return "lift"
	var delta=p-nearest_lift().position
	if absf(delta.x)<2.5 and absf(delta.z)<2.5 and absf(delta.y)<5.6:return "lift"
	var best=2.6
	var key=""
	for id in world.points:
		var d=p.distance_to(world.points[id])
		if d<best:
			best=d
			key=id
	if not app.alien and app.van.position.distance_to(p)<2.76 and app.van.position.distance_to(p)<best:return "van"
	return key

func hint():
	if watch.near()!=-2:return watch.hint()
	if ride:return "SERVICE LIFT    /    In transit"
	var key=OS.get_keycode_string(app.keys.interact)
	if station!="":
		return key+"   Lock pulse   /   "+meter()+"    "+str(int(flags.get("beats",0)))+" of 3"
	var id=nearby()
	if id=="lift":return key+"   /   Ride service lift"
	if id=="van":return key+"   /   Board transport"
	if id.begins_with("bus"):return key+"   /   Switch bus "+str(int(id.right(1))+1)+"    "+("ON" if flags.has(id) else "OFF")
	if id!="":return key+"   /   "+PLACES[id]+("    •    Replay" if flags.has(id) else "")
	if app.alien:
		if form==1:return "Disguised    /    1 to reveal"
		var n=app.closest()
		if n and n.position.distance_to(app.player.position)<2.6:return "Hold "+key+"   /   Assimilate"
		if near_chamber():return "R   Store    /    T   Withdraw    /    C   Call companion"
		if form==3:return "B   Seed colony   /   1 mass"
	elif patch_near()>=0:return key+"   /   Clear residue"
	return ""

func meter():
	var index=roundi(16*pulse)
	var text=""
	for i in 17:text+="◆" if i==index else ("|" if i in [6,10] else "–")
	return text

func use():
	var id=nearby()
	if ride or app.infection:return
	if watch.use():return
	if id=="van":
		app.board()
		return
	if id=="lift":
		ride=nearest_lift()
		from_y=0.0 if app.player.position.y> -2 else -5.0
		lift_time=0.0
		app.mix.effect("door",app.player.position)
		return
	if id==tracking:tracking=""
	if id=="":
		if not app.alien and patch_near()>=0:
			var i=patch_near()
			patches[i].queue_free()
			patches.remove_at(i)
			residue.remove_at(i)
			app.mix.effect("infection_impact",app.player.position)
			tell("Surface cleared   /   Local route safe")
		return
	if id.begins_with("bus"):
		if not flags.has("grid"):tell("Install a ceramic link at the rear terminal");return
		if flags.has("online"):tell("Load balanced   /   Breakers locked");return
		if flags.has(id):flags.erase(id)
		else:flags[id]=true
		world.beacons[id].material_override=world.mats.tube if flags.has(id) else world.mats.yellow
		app.mix.effect("relay",app.player.position)
		if flags.has("bus0") and flags.has("bus2") and not flags.has("bus1"):
			flags.online=true
			tell("Grid synchronised   /   Intake online")
		return
	if flags.has(id) and NOTES.has(id):record(id);return
	match id:
		"grid":
			if not flags.has("depot"):tell("Link missing   /   Check freight");return
		"water":
			if not app.alien and not flags.has("online"):tell("No current   /   Restore the grid");return
			if app.alien:
				app.mass+=2
				grow(world.points.water-Vector3.UP,2)
				tell("Two mass recovered")
		"duct":
			if not flags.has("water"):tell("Intake reading required");return
			world.unlock()
			app.mix.effect("door",app.player.position)
		"radio":
			if app.alien and not flags.has("chamber"):tell("Build a chamber in lab B first");return
			if station=="":
				station=id
				flags.beats=0
				tell("Press interact when the diamond is between the bars")
				return
			if absf(pulse-.5)>.135:
				tell("Signal missed   /   Try the next pass")
				return
			flags.beats+=1
			app.mix.effect("relay",app.player.position)
			if flags.beats<3:return
			station=""
		"lab":
			if app.alien and not flags.has("chamber"):
				if app.mass<3:tell("Chamber needs 3 mass   /   Assimilate a host");return
				app.mass-=3
				flags.chamber=true
				chamber()
				change(3)
				tell("Architect unlocked   /   R store   •   T withdraw   •   B grow   •   C companion")
				return
			if not flags.has("radio") or (not app.alien and not flags.has("scope")):
				tell("Recover the forest signal"+("" if app.alien else " and examine slide 17"))
				return
			panel=preload("res://scripts/switchboard.gd").new()
			panel.start(app)
			return
		"evac":
			if not flags.has("muster"):tell("Two live signatures required   /   Check lab B");return
		"seal","send":
			if ending!="":tell(ending+"   /   Circuit locked");return
			if not flags.has("evac"):tell("Answer dispatch first");return
			ending=("Open water" if id=="send" else "Root network") if app.alien else ("Last crossing" if id=="send" else "Radio silence")
			record(id)
			resolve()
			return
		"depot","home","ward":
			if app.alien:
				app.mass+=1
				grow(app.player.position,1)
	record(id)

func decode():
	record("lab")
	watch.update()
	tell("NIGHT WATCH   /   "+("Use concealment to copy two voices" if app.alien else "Stop at two shelters in the van")+"    •    M   Map")

func resolve():
	var sea=flags.has("send")
	var text=""
	if app.alien:
		if sea:
			text="The roll leaves on the tide. Every deck answers with your voice."
			for j in 3:grow(Vector3(39+j*3,.2,-146),3)
		else:
			text="The circuit dies. Below the district your chamber begins to sing."
			stock+=3
			for j in 3:grow(Vector3(17,-4.95,-150+j*5),3)
	elif sea:
		text="The bus takes the last road to the sea. An extra voice boards with it."
		if flags.has("home"):text="Mira strikes the duplicate names. This time the count holds."
	else:
		text="The bus turns back. In the silence someone knocks from below."
		if flags.has("ward"):text="The shelter beacon answers. The night shift opens a second refuge."
	flags.epilogue=text
	tell(ending.to_upper()+"    /    "+text+"\nFree roam continues   •   M   Field notes")
	app.ui.logtime=11

func chamber():
	var p=world.points.lab-Vector3.UP*1.15
	for i in [-1,1]:
		var flesh=world.model("colony",p+Vector3(i*1.76,0,-.4),-i*.91)
		flesh.scale=Vector3.ONE*1.4
	world.light(p+Vector3.UP*2,"ff4b22",3,6)

func near_chamber():
	return flags.has("chamber") and app.player.position.distance_to(world.points.lab)<5

func change(index):
	if not app.alien or app.infection or ride:return
	if index==3 and not flags.has("chamber"):tell("Grow a chamber in lab B first");return
	for mesh in morphs:
		for i in 2:
			var key=mesh.mesh.get_blend_shape_name(i)
			var wanted=(index==2 and key=="Assimilator") or (index==3 and key=="Architect")
			create_tween().tween_method(_shape.bind(mesh,i),mesh.get_blend_shape_value(i),float(wanted),.52)
	var gait=app.suit.find_child("AnimationPlayer",true,false)
	gait.speed_scale=[1.25,1.0,.94,.71][index]
	form=index
	app.suit.visible=form!=1
	mask.visible=form==1
	var hit=app.player.get_child(0)
	hit.shape.height=[.84,1.78,1.14,1.3][form]
	hit.position.y=hit.shape.height*.5
	app.mix.effect("voice",app.player.position,-11,.78+form*.14)
	tell(["VAGRANT   /   Fast scout","CONCEALMENT   /   Walk among staff   •   Reveal to feed","ASSIMILATOR   /   Longer reach   •   Double yield","ARCHITECT   /   B   Seed a colony   •   C   Call at chamber"][form])

func action(k):
	if not app.alien or app.infection or ride:return
	if k>=KEY_1 and k<=KEY_4:change(k-KEY_1)
	if k==KEY_B:
		if form!=3:tell("Select Architect with 4");return
		if app.mass<1 or patch_near()>=0 or not app.player.is_on_floor():tell("Need open ground and one mass");return
		app.mass-=1
		grow(app.player.position,1)
		app.mix.effect("infection_conversion",app.player.position)
	if k in [KEY_C,KEY_R,KEY_T]:
		if not near_chamber():tell("Return to the lab chamber");return
		if k==KEY_R and app.mass>0:stock+=1;app.mass-=1
		if k==KEY_T and stock>0:stock-=1;app.mass+=1
		if k==KEY_C:
			if stock<1 or followers.size()>=3:tell("Store one mass with R   /   Three companions maximum");return
			stock-=1
			companion(app.player.position)
		tell("Chamber reserve   /   %d    •    Companions   /   %d"%[stock,followers.size()])

func _shape(value,mesh,index):
	mesh.set_blend_shape_value(index,value)

func scale_for_form():
	return [Vector3(.68,.59,.77),Vector3.ONE,Vector3(1.13,.92,1.09),Vector3(1.26,1.38,.94)][form]

func patch_near():
	for i in patches.size():
		if patches[i].position.distance_to(app.player.position)<2.8:return i
	return -1

func grow(p,level):
	if patches.size()>=48:return
	var patch=world.model("colony",p+Vector3.UP*.055)
	patch.rotation=Vector3(-PI/2,randf()*TAU,0)
	residue.append([app.vec(p),level])
	patches.append(patch)
	size_patch(patches.size()-1)

func size_patch(i):
	var size=.29+.26*residue[i][1]
	patches[i].scale=Vector3(size,size,.35*size)

func companion(p,shell=null):
	var pet=CharacterBody3D.new()
	world.add_child(pet)
	pet.position=p
	pet.collision_layer=0
	var hit=CollisionShape3D.new()
	hit.shape=SphereShape3D.new()
	hit.shape.radius=.21
	hit.position.y=.24
	pet.add_child(hit)
	var model=shell if shell else world.model("organism",Vector3.ZERO,0,pet)
	if shell:
		model.reparent(pet)
		model.position=Vector3.ZERO
		model.create_tween().tween_property(model,"scale",Vector3.ONE*.38,.65)
	else:model.scale=Vector3.ONE*.38
	var anim=model.find_child("AnimationPlayer",true,false)
	if not shell:anim.play("Idle")
	followers.append([pet,model,anim])

func tick(dt):
	cycle+=dt
	pulse=.5+.5*sin(cycle*2.4)
	if station!="" and nearby()!=station:station=""
	if ride:
		lift_time+=dt
		var y=lerpf(from_y,-5-from_y,smoothstep(0,2.4,lift_time))
		ride.position.y=y-.16
		app.player.position=Vector3(17,y+.05,ride.position.z)
		app.player.velocity=Vector3.ZERO
		if lift_time>=2.4:ride=null
	for lift in world.lifts:
		if lift!=ride:
			var dist=app.player.position-lift.position
			if Vector2(dist.x,dist.z).length()<7 and absf(dist.y)>3:
				lift.position.y=-.16 if app.player.position.y> -2.5 else -5.16
	if form==1:
		var anim=mask.find_child("AnimationPlayer",true,false)
		var clip="Walk" if app.player.velocity.length()>.5 else "Idle"
		if anim.current_animation!=clip:anim.play(clip,.18)
		mask.rotation.y=app.aim+PI
	drift-=dt
	if drift<=0:
		drift=1
		for i in patches.size():
			residue[i][1]=minf(3,residue[i][1]+.045)
			size_patch(i)
		for n in app.crew:
			if n.gone or (app.infection and n==app.infection.host):continue
			for patch in patches:
				if n.position.distance_to(patch.position)<3.5:
					n.hazard=patch.position
					n.alert=4.5
					break
			if app.scan>0 and form!=1 and n.position.distance_to(app.player.position)<24 and n.alert<=0:
				n.investigate=app.player.position
				n.timer=0
	for i in followers.size():
		var f=followers[i]
		var delta=app.player.position-f[0].position
		if delta.length()>19:f[0].position=app.player.position
		var wish=delta.slide(Vector3.UP)
		var moving=wish.length()>1.6+i*.6
		f[0].velocity=wish.normalized()*6 if moving else Vector3.ZERO
		f[0].velocity.y=-4
		f[0].move_and_slide()
		if moving:f[1].rotation.y=atan2(wish.x,wish.z)
		var clip="Scuttle" if moving else "Idle"
		if f[2].current_animation!="Settle" and f[2].current_animation!=clip:f[2].play(clip,.16)
		if moving and drift==1:
			for npc in app.crew:
				if not npc.gone and npc.position.distance_to(f[0].position)<4:npc.alert=4.8

func snapshot():
	return {"flags":flags,"stock":stock,"form":form,"ending":ending,"residue":residue,"followers":followers.size(),"evacuated":evac_count}

func restore(data):
	flags=data.flags
	watch.update()
	stock=int(data.stock)
	ending=data.ending
	evac_count=int(data.evacuated)
	for id in flags:
		if world.beacons.has(id):world.beacons[id].material_override=world.mats.tube
	if flags.has("duct"):world.unlock(true)
	if flags.has("chamber"):chamber()
	for p in patches:p.queue_free()
	patches.clear()
	residue.clear()
	for entry in data.residue:grow(app.from_vec(entry[0]),entry[1])
	for i in int(data.followers):companion(app.player.position)
	change(int(data.form))
