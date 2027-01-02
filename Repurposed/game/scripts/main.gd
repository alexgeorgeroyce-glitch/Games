extends Node3D

const Expedition=preload("res://scripts/expedition.gd")
var district
var duration=1.0
const UI=preload("res://scripts/interface.gd")
const Site=preload("res://scripts/facility.gd")
const Infection=preload("res://scripts/infection.gd")
const Crew=preload("res://scripts/crew.gd")
const Transport=preload("res://scripts/transport.gd")
const Mix=preload("res://scripts/mix.gd")
const MODELS=["researcher","organism","transport","industrial_microscope","metal_office_desk","chemistry_set","classic_laptop","metal_stool_01","industrial_storage_cart","power_box_01","portable_generator","security_camera_01","colony","fir"]
const SAVE="user://field-session.json"
var keys={"forward":KEY_W,"left":KEY_A,"back":KEY_S,"right":KEY_D,"interact":KEY_E,"ability":KEY_Q}
var high=false
var fps=false
var volume=.64
var bank={}
var ui=UI.new()
var scene:Node3D
var camera:Camera3D
var site
var mix
var van
var crew=[]
var player:CharacterBody3D
var suit
var lamp
var aim=0.0
var pitch=0.0
var air=180.0
var mass=0
var infection: Infection
var recovery=0.0
var cooldown=0.0
var scan=0.0
var driving=false
var alien=false
var power=false
var stage="loading"
var result=""
var time=0.0
var stride=0.0
var cinematic
var light_on=true
var save_path=SAVE

func _ready():
	get_tree().auto_accept_quit=false
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	ui.app=self
	ui.clear()
	ui.label("A — 17     /     PREPARING FACILITY",68,585,29,"9ce4d8")
	var config=ConfigFile.new()
	if config.load("user://systems.cfg")==OK:
		duration=config.get_value("settings","duration",duration)
		volume=config.get_value("settings","volume",volume)
		fps=config.get_value("settings","fps",fps)
		high=config.get_value("settings","high",high)
		keys=config.get_value("settings","keys",keys)
	apply_settings()
	for id in MODELS:ResourceLoader.load_threaded_request("res://models/"+id+".glb")
	for id in MODELS:
		var path="res://models/"+id+".glb"
		while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:await get_tree().process_frame
		bank[id]=ResourceLoader.load_threaded_get(path)
		if not bank[id]:
			ui.label("Missing model   /   "+id,68,628,24)
			return
	title()

func apply_settings():
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.00001,volume)))
	get_viewport().scaling_3d_scale=1.0 if high else .7
	get_viewport().msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED

func back():
	var config=ConfigFile.new()
	for key in ["duration","volume","keys","high","fps"]:config.set_value("settings",key,get(key))
	config.save("user://systems.cfg")
	ui.menu("pause" if stage=="paused" else "title")

func stop_sound():
	if scene:
		for node in scene.find_children("*","",true,false):
			if node is AudioStreamPlayer or node is AudioStreamPlayer3D:node.stop()

func quit():
	stop_sound()
	await get_tree().create_timer(.21,true).timeout
	get_tree().quit()
func reset_scene():
	district=null
	infection=null
	get_tree().paused=false
	if scene:
		stop_sound()
		remove_child(scene)
		scene.queue_free()
	crew.clear()
	scene=Node3D.new()
	scene.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(scene)
	camera=Camera3D.new()
	scene.add_child(camera)
	camera.current=true
	camera.near=.055
	camera.far=95
	mix=Mix.new()
	scene.add_child(mix)
	mix.start()
	site=Site.new()
	scene.add_child(site)
	site.build(bank)

func title():
	reset_scene()
	stage="menu"
	cinematic=site.model("organism",Vector3(0,.028,2),-.38)
	var ap=cinematic.find_child("AnimationPlayer",true,false)
	ap.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
	ap.play("Idle")
	site.light(Vector3(-1,1.3,1.3),"64ffef",3.7,4)
	site.light(Vector3(1.7,1.4,3.3),"ff8044",2.2,4)
	camera.fov=39
	ui.menu("title")

func begin(as_organism):
	reset_scene()
	alien=as_organism
	air=180
	mass=0
	cooldown=0
	scan=0
	recovery=0
	aim=0
	pitch=-.12 if alien else 0.0
	driving=false
	light_on=true
	power=false
	time=0
	stride=0
	van=Transport.new()
	scene.add_child(van)
	van.build(site)
	van.visible=false
	player=CharacterBody3D.new()
	player.position=Vector3(0,.1,6.4)
	player.floor_snap_length=.24
	scene.add_child(player)
	var capsule=CollisionShape3D.new()
	capsule.shape=CapsuleShape3D.new()
	capsule.shape.radius=.38 if alien else .31
	capsule.shape.height=.84 if alien else 1.78
	capsule.position.y=capsule.shape.height*.5
	player.add_child(capsule)
	if alien:
		suit=site.model("organism",Vector3.ZERO,PI,player)
		suit.scale=Vector3.ONE*.53
		var anim=suit.find_child("AnimationPlayer",true,false)
		for clip in ["Scuttle","Idle"]:anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
		anim.play("Idle")
	else:
		suit=site.model("researcher",Vector3.ZERO,PI,player)
		suit.visible=false
	lamp=SpotLight3D.new()
	lamp.spot_range=14
	lamp.spot_angle=33
	lamp.spot_attenuation=1.52
	lamp.light_energy=1.75
	lamp.light_color=Color("bcfff1" if alien else "fff4d5")
	camera.add_child(lamp)
	for p in [Vector3(-2,.03,3.4),Vector3(2,.03,-2),Vector3(6,.03,5),Vector3(-6,.03,-5)]:
		var npc=Crew.new()
		scene.add_child(npc)
		npc.setup(site,p,crew.size())
		crew.append(npc)
	stage="play"
	ui.hud()
	ui.message(OS.get_keycode_string(keys.ability)+"    /    ECHO      •      Hold "+OS.get_keycode_string(keys.interact)+" in reach" if alien else "AIR RESERVE    /    180 SECONDS     •     Follow the amber marker")
	camera_update(0.0)
	mix.effect("evacuate",Vector3(0,3,3),-3)

func resume():
	get_tree().paused=false
	stage="play"
	ui.hud()

func beyond():
	district=Expedition.new()
	scene.add_child(district)
	site.barrier.visible=false
	site.barrier.collision_layer=0
	district.setup(self)

func end(won):
	result=("The Suture reached the surface." if alien else "Transport clear. Exposure contained.") if won else "Your reserve ran out inside the facility."
	stage="ended"
	get_tree().paused=true
	ui.menu("won" if won else "lost")

func _process(dt):
	if stage=="menu":
		time+=dt
		camera.position=Vector3(1.07+.23*sin(time*.19),1.29+.094*sin(time*.47),5.19)
		camera.look_at(Vector3(-.82,.73,2.42))
	elif stage=="play":
		camera_update(dt)
		site.visibility_at(player.position.z)
		ui.update(dt)
		mix.intensity(clampf((180-air)/160+float(scan>0)*.4+float(driving)*.4+float(infection != null)*.56,0,1),dt)

func _unhandled_input(event):
	if stage=="play" and event is InputEventMouseMotion and not driving:
		aim-=event.relative.x*.0027
		pitch=clampf(pitch-event.relative.y*.0027,-1.19,1.12)
	if not event is InputEventKey or not event.pressed or event.echo:return
	var k=event.physical_keycode
	if ui.binding!="":
		if k!=KEY_ESCAPE and not k in keys.values() and not k in [KEY_M,KEY_B,KEY_C,KEY_R,KEY_T,KEY_1,KEY_2,KEY_3,KEY_4,KEY_F,KEY_CTRL,KEY_SHIFT,KEY_SPACE,KEY_F3,KEY_F5,KEY_F9]:
			keys[ui.binding]=k
		ui.menu("settings")
		return
	if k in [KEY_M,KEY_ESCAPE] and stage in ["map","routing"]:
		resume()
		return
	if k==KEY_ESCAPE:
		if ui.mode in ["roles","settings"]:back()
		elif stage=="play":
			stage="paused"
			get_tree().paused=true
			ui.menu("pause")
		elif stage=="paused":resume()
		return
	if stage!="play":return
	if district:
		if k==KEY_M:
			stage="map"
			get_tree().paused=true
			ui.district_map()
			return
		district.action(k)
	if k==KEY_F:light_on=not light_on
	if k==KEY_F3:fps=not fps
	if k==KEY_F5:save_game()
	if k==KEY_F9 and has_save():load_save()
	if k==keys.interact:interact()
	if k==keys.ability and alien and cooldown<=0:
		scan=4
		cooldown=9
		mix.effect("voice",player.position,-8,1.32)
		ui.message("ECHO    /    "+str(alive())+" STAFF SIGNALS")
	if k==KEY_SPACE and player.is_on_floor() and not driving:player.velocity.y=5.5
func down(action):return Input.is_physical_key_pressed(KEY_SPACE if action=="brake" else keys[action])

func _physics_process(dt):
	if stage!="play":return
	time+=dt
	if district:
		district.tick(dt)
		if district.ride:return
	else:air=maxf(0,air-dt)
	if air<=0:
		end(false)
		return
	recovery=maxf(0,recovery-dt)
	cooldown=maxf(0,cooldown-dt)
	scan=maxf(0,scan-dt)
	var drive=float(down("forward"))-float(down("back"))
	var turn=float(down("left"))-float(down("right"))
	if driving:
		van.drive(drive,turn,down("brake"),dt)
		player.position=van.position
	else:
		var crouch=Input.is_key_pressed(KEY_CTRL) and not alien
		if not alien:
			var hit=player.get_child(0)
			hit.shape.height=1.2 if crouch else 1.78
			hit.position.y=hit.shape.height*.5
		var move=Vector3(-turn,0,-drive).normalized().rotated(Vector3.UP,aim)
		var speed=2 if crouch else (6 if Input.is_key_pressed(KEY_SHIFT) else 3.85)
		if alien:
			speed*=1.27 if scan>0 else 1.1
			if district:
				speed*=[1.24,.68,.91,.74][district.form]
				if district.form==1:speed=2.48
		if district and position_in_basin():speed*=.55
		player.velocity.x=move.x*speed
		player.velocity.z=move.z*speed
		player.velocity.y-=15*dt
		player.move_and_slide()
		if player.is_on_floor() and move.length()>.1:
			stride+=dt*speed
			if stride>1.73:
				stride=0
				mix.effect("skitter" if alien else ("step" if player.position.z> -25 else "grit"),player.position,-13,randf_range(.89,1.13))
		if alien:
			if move.length()>.1:suit.rotation.y=lerp_angle(suit.rotation.y,atan2(move.x,move.z),minf(1,dt*12))
			var ap=suit.find_child("AnimationPlayer",true,false)
			infection_step(dt)
			var clip := "Scuttle" if move.length()>.1 else "Idle"
			var distortion := Vector3.ONE
			if infection:
				clip = "Assimilate" if infection.committed else "Lunge"
				var tension := sin(infection.elapsed * 9.1) * .085
				distortion = Vector3(1.08 - tension, 1.11 + tension, .94 + tension)
			elif recovery > 0.0:
				clip = "Settle"
			if ap.current_animation != clip:
				ap.play(clip, .09)
			var target_scale: Vector3 = distortion * (district.scale_for_form() if district else Vector3.ONE * (.53 + .115 * float(mass)))
			suit.scale = suit.scale.lerp(target_scale, minf(1.0, dt*6))
	for npc in crew:
		if infection and npc == infection.host:
			continue
		if npc.gone:continue
		if district:
			npc.tick(dt,player,crew,alien and district.form!=1,district.flags.has("evac") or (district.flags.has("ward") and not alien))
			if npc.gone:district.evac_count+=1
		else:npc.tick(dt,player,crew,alien,site.opened)
		if not npc.gone:
			npc.avatar.visible=player.position.distance_to(npc.position)<39
			npc.anim.active=npc.avatar.visible
	if not district and player.position.z< -43 and (driving or (alien and site.opened)):beyond()

func position_in_basin():
	return Rect2(25,-165,34,34).has_point(Vector2(player.position.x,player.position.z)) and player.position.y<.22

func camera_update(_dt):
	lamp.visible=light_on and not driving
	if driving:
		camera.position=van.to_global(Vector3(0,2.62,-5.4))
		camera.look_at(van.to_global(Vector3(0,.52,2)))
		return
	camera.rotation=Vector3(pitch,aim,0)
	var base=player.position+Vector3.UP*(maxf(.84,player.get_child(0).shape.height-.12) if alien else player.get_child(0).shape.height-.17)
	if alien:
		var end_pos=base+camera.basis.z*3.18+Vector3.UP*.36
		var space=player.get_world_3d().direct_space_state
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(base,end_pos,1,[player.get_rid()]))
		camera.position=hit.position+hit.normal*.18 if hit else end_pos
	else:camera.position=base+Vector3.UP*.023*sin(stride*3.62)

func alive():return crew.filter(func(n):return not n.gone).size()
func closest():
	var best=null
	for npc in crew:
		if not npc.gone and (not best or npc.position.distance_to(player.position)<best.position.distance_to(player.position)):best=npc
	return best
func target():
	if district:
		if infection:return infection.host.position+Vector3.UP
		if alien and scan>0 and closest():return closest().position+Vector3.UP
		return district.target()
	if site.opened:
		if alien or driving:return Vector3(0,1.1,-45)
		return van.position+Vector3.UP
	if alien:
		if infection:
			return infection.host.position + Vector3.UP
		var nearby = closest()
		return nearby.position + Vector3.UP if mass < 2 and nearby else Vector3(0,1.45,-8.4)
	return site.console+Vector3.UP if power else site.panel+Vector3.UP*.38
func near():return player.position.distance_to(target())<2.76
func directive():
	if district:return district.objective()
	if site.opened:
		if driving or alien:return "Reach the end of the extraction road"
		return "Board transport     /     Loading bay 02"
	if alien:return "Absorb two hosts     /     %d of 2"%mass if mass<2 else "Break the loading bay seal"
	return "Release the shutter at the laptop" if power else "Restore power at the wall panel"
func status():
	if district:
		if driving:return "TRANSPORT    /    %02d KM/H    •    DISTRICT"%[van.linear_velocity.length()*3.6]
		if alien:return "%s   /   MASS  %d    •    STORED  %d    •    %s"%[district.FORMS[district.form].to_upper(),mass,district.stock,"ECHO" if cooldown<=0 else str(ceil(cooldown))+"s"]
		return "FIELD TEAM     /     %d SAFE    •    %d ON SITE"%[district.evac_count,alive()]
	if driving:return "TRANSPORT     /     %02d KM/H     •     AIR  %03ds"%[van.linear_velocity.length()*3.6,ceil(air)]
	if alien:return "%s     /     MASS  %d     •     %s  %s     •     %03ds"%["SUTURE",mass,OS.get_keycode_string(keys.ability),"READY" if cooldown<=0 else str(ceil(cooldown))+"s",ceil(air)]
	return "AIR   %03ds     /     INVENTORY    •    %s"%[ceil(air),"ACCESS TOKEN" if power else "SUIT LAMP"]
func prompt():
	var key=OS.get_keycode_string(keys.interact)
	if driving and district and district.watch.near()!=-2:return district.watch.hint()
	if driving:return OS.get_keycode_string(keys.forward)+" / "+OS.get_keycode_string(keys.back)+"    Drive     •     Space    Brake     •     "+key+"    Exit"
	if infection and infection.committed:
		return "INFECTION   /   " + str(infection.host.state).to_upper()
	if district:return district.hint()
	if not near():return ""
	if site.opened:return "" if alien else key+"    /    Board transport"
	if alien and mass<2:return "HOLD "+key+"    /    Absorb    "+str(int(100 * infection.contact / Infection.CONTACT_TIME) if infection else 0)+"%"
	return key+"    /    "+("Breach seal" if alien else ("Authorize release" if power else "Start backup grid"))

func infection_step(dt: float):
	if infection and infection.committed:
		if infection.advance(dt, site, mix):
			mass += 2 if district and district.form==2 else 1
			if district:
				district.grow(infection.host.position,1.25)
				if district.followers.size()<3:
					district.companion(infection.host.position,infection.shell)
			recovery = .71
			air = minf(180, air + 12)
			ui.message("CONVERSION COMPLETE    /    Seal breach unlocked" if not district and mass == 2 else "CONVERSION COMPLETE    /    Mass increased")
			infection = null
		return
	if not down("interact") or (not district and (site.opened or mass>=2)) or (district and (district.form==1 or district.nearby()!="")):
		cancel_infection()
		return
	var npc = infection.host if infection else closest()
	if not npc or player.position.distance_to(npc.position + Vector3.UP) >= (3.85 if district and district.form==2 else 2.76):
		cancel_infection()
		return
	var ray := PhysicsRayQueryParameters3D.create(
		player.position + Vector3.UP*.67, npc.position + Vector3.UP*.91, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.collider != npc:
		cancel_infection()
		return
	if not infection:
		infection = Infection.new()
		infection.rate=1.0/duration
		infection.mobile=district!=null and district.followers.size()<3
		infection.start(npc, site, mix)
		suit.rotation.y = atan2(npc.position.x - player.position.x, npc.position.z - player.position.z)
	infection.advance(dt, site, mix)

func cancel_infection():
	if infection:
		infection.cancel()
		infection = null

func board():
	driving=true
	player.collision_layer=0
	player.collision_mask=0

func interact():
	if driving and district and district.watch.use():return
	if driving:
		if van.linear_velocity.length()>1.4:
			ui.message("Brake before exiting")
			return
		for side in [-1,1]:
			var p=van.to_global(Vector3(2.12*side,.45,0))
			var q=PhysicsRayQueryParameters3D.create(van.position+Vector3.UP*.41,p,1,[van.get_rid()])
			if not van.get_world_3d().direct_space_state.intersect_ray(q):
				player.position=Vector3(p.x,.08,p.z)
				player.velocity=Vector3.ZERO
				player.collision_layer=1
				player.collision_mask=1
				van.park()
				driving=false
				return
		ui.message("Exit blocked")
	elif district:district.use()
	elif near():
		if site.opened and not alien:
			board()
		elif not site.opened and ((alien and mass>=2) or power):
			site.opened=true
			van.visible=true
			mix.effect("door",site.door.position,-3)
			ui.message("LOCK RELEASED    /    Bay 02")
		elif not alien and not power:
			power=true
			mix.effect("relay",site.panel)
			ui.message("GRID ONLINE    /    Access token acquired")

func has_save():return FileAccess.file_exists(save_path)
func vec(p):return [p.x,p.y,p.z]
func from_vec(v):return Vector3(v[0],v[1],v[2])
func save_game():
	if infection or (district and district.ride):
		if stage=="play":ui.message("Finish the current action before saving")
		return false
	var state={"version":1,"alien":alien,"mass":mass,"air":air,"power":power,"door":site.opened,
		"position":vec(player.position),"view":[aim,pitch],"van":vec(van.position),"angle":van.rotation.y,
		"driving":driving,"crew":[],"cooldown":cooldown,"lamp":light_on}
	if district:state.district=district.snapshot()
	for npc in crew:state.crew.append([vec(npc.position),npc.gone,npc.alert,npc.cursor])
	var f=FileAccess.open(save_path,FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify(state))
	f.close()
	if stage=="play":ui.message("SESSION SAVED")
	return true

func load_save():
	var data=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(data)!=TYPE_DICTIONARY or data.get("version")!=1:return
	begin(data.alien)
	player.position=from_vec(data.position)
	aim=data.view[0]
	pitch=data.view[1]
	air=data.air
	mass=int(data.mass)
	cooldown=data.cooldown
	light_on=data.lamp
	power=data.power
	site.opened=data.door
	van.visible=site.opened
	if site.opened:site.door.position.y=5.36
	van.position=from_vec(data.van)
	van.rotation.y=data.angle
	driving=data.driving
	if driving:
		player.collision_layer=0
		player.collision_mask=0
	if data.has("district"):
		beyond()
		district.restore(data.district)
	for i in crew.size():
		var v=data.crew[i]
		crew[i].position=from_vec(v[0])
		if v[1]:crew[i].disappear()
		crew[i].alert=v[2]
		crew[i].cursor=int(v[3])
	ui.message("SESSION RESTORED")


func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:quit()
