extends RefCounted
# After the relay is decoded, Dispatch asks for two live signatures.
# The two roles can answer the call in incompatible ways.
const ROSTER=[
	["Ivo",Vector3(-74,0,-72),"freight ramp","Night loader. Knows the serial on the returning bus."],
	["Lin",Vector3(67,0,-111),"clinic yard","Medic. Carries the hand crank for the shelter beacon."],
	["Edda",Vector3(72,0,-184),"east spillway","Intake engineer. Heard the first voice under the water."]
]
const DROP=Vector3(0,0,-192)
var d
var roster=[]
var pads=[]
var lit=false

func setup(expedition):
	d=expedition
	var w=d.world
	for row in ROSTER:
		var p=row[1]
		var n=Node3D.new()
		w.add_child(n)
		n.position=p
		var avatar=w.model("researcher",Vector3.ZERO,0,n)
		var ap=avatar.find_child("AnimationPlayer",true,false)
		ap.play("Idle")
		var lamp=w.light(p+Vector3.UP*2,"f75430",2.7,7)
		roster.append([n,lamp,ap])
		for x in [-3,3]:
			w.box(p+Vector3(x,1.7,0),Vector3(.16,3.4,.22),"iron",true)
			w.box(p+Vector3(x,1.8,.12),Vector3(.1,1,.04),"tube")
		w.box(p+Vector3(0,3.4,0),Vector3(6.35,.24,3.4),"rust")
		w.sign3(row[2].to_upper(),p+Vector3(0,3.02,1.55),.27)
		w.box(p+Vector3(0,3.02,1.45),Vector3(5,.58,.15),"dark")
		w.model("industrial_storage_cart",p+Vector3(2,0,-.75))
		pads.append(w.box(p+Vector3(0,.031,1.8),Vector3(5,.014,.14),"paint"))
		for x in [-3,3]:
			w.grid.set_point_solid(Vector2i(p.x+x,p.z))
	for x in [-3,3]:w.box(DROP+Vector3(x,.04,0),Vector3(.18,.04,9),"yellow")
	w.sign3("TRIAGE    /    STOP",DROP+Vector3(0,3.5,-4),.42)
	update()

func rescued():
	var count=0
	for i in ROSTER.size():
		if d.flags.has("signed"+str(i)):count+=1
	return count

func active():
	return d.flags.has("lab") and not d.flags.has("muster")

func update():
	for i in roster.size():
		var visible=active() and not d.flags.has("signed"+str(i))
		roster[i][0].visible=visible
		roster[i][1].visible=visible
		roster[i][2].active=visible
		pads[i].material_override=d.world.mats.signal if visible else d.world.mats.teal
	if d.flags.has("lab") and not lit:
		lit=true
		d.app.site.environment.ambient_light_energy=.34
		d.world.sun.light_energy=.23
		d.app.site.environment.fog_density=.021
		for lamp in d.world.lamps:
			if lamp.position.y>5:lamp.light_color=Color("ff6530")
	if d.flags.has("muster"):
		d.world.sun.light_energy=.64
		d.app.site.environment.fog_density=.014

func waiting():
	if rescued()>=2:return -1
	for i in ROSTER.size():
		if not d.flags.has("signed"+str(i)):return i
	return -1

func needs_van():
	return not d.app.alien and not d.app.driving and d.app.player.position.distance_to(d.app.van.position)>7

func target():
	if needs_van():return d.app.van.position+Vector3.UP
	if waiting()<0:return DROP+Vector3.UP
	return ROSTER[waiting()][1]+Vector3(0,1,3)

func objective():
	if needs_van():return "Night watch   /   Recover transport"
	if waiting()<0:return "Report to the triage lane"
	return ("Copy" if d.app.alien else "Collect")+" any two   /   "+str(rescued())+" of 2"

func near():
	if not active():return -2
	var p=d.app.player.position
	if waiting()<0:return -1 if p.distance_to(DROP)<6 else -2
	for i in ROSTER.size():
		if not d.flags.has("signed"+str(i)) and p.distance_to(ROSTER[i][1])<6:return i
	return -2

func hint():
	var i=near()
	if i==-2:return ""
	var key=OS.get_keycode_string(d.app.keys.interact)
	if i==-1:return key+"    /    Confirm the roll at triage"
	if d.app.alien:
		return key+"   /   Borrow "+ROSTER[i][0]+"'s voice" if d.form==1 else "2    /    Approach in concealment"
	return key+"   /   Board "+ROSTER[i][0]+"   •   Stop first" if d.app.driving else "Bring the transport within 6 m"

func use():
	var i=near()
	if i==-2:return false
	if d.app.driving and d.app.van.linear_velocity.length()>1.4:
		d.tell("Brake to a stop first")
		return true
	if i==-1:
		d.flags.muster=true
		d.tell("ROLL ACCEPTED   /   Report inside Muster")
		d.app.mix.effect("door",DROP)
	else:
		if d.app.alien:
			if d.form!=1:d.tell("Take human form to join the roll");return true
			d.grow(ROSTER[i][1],2)
			d.app.mass+=1
			d.app.mix.effect("infection_recovery",d.app.player.position)
		else:
			if not d.app.driving:d.tell("Bring the transport to the shelter");return true
			d.app.mix.effect("door",d.app.player.position)
		d.flags["signed"+str(i)]=true
		d.tell(ROSTER[i][0].to_upper()+"    /    "+ROSTER[i][3])
	update()
	return true
