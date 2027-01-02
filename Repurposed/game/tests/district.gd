extends SceneTree
class Game extends "res://scripts/main.gd":
	var pressing=false
	func down(action):return action=="interact" and pressing
var a
var d
var errors=0
func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok:errors+=1
func ticks(n):
	for i in n:await physics_frame
func use(id):
	var p=d.world.points[id]
	a.player.position=p+Vector3(0,-1.05,1.55)
	a.player.velocity=Vector3.ZERO
	check(d.nearby()==id,"proximity "+id)
	a.interact()
func _initialize():call_deferred("run")
func run():
	a=Game.new()
	root.add_child(a)
	a.save_path="user://phase3-testing.json"
	while a.stage=="loading":await process_frame
	for alien in [false,true]:
		a.begin(alien)
		a.site.opened=true
		a.mass=2 if alien else 0
		a.player.position=Vector3(0,.1,-64)
		a.beyond()
		d=a.district
		a.ui.district_map()
		a.resume()
		var before=a.crew[4].position
		await ticks(375)
		check(a.crew[4].position.distance_to(before)>1,"district patrol")
		if not alien:
			use("grid")
			check(not d.flags.has("grid"),"missing fuse")
			for id in ["depot","grid","bus0","bus2","home","ward"]:use(id)
			check(d.flags.has("online"),"grid puzzle")
		else:
			check(d.morphs.size()>0,"morph targets imported")
			d.change(1)
			check(not a.suit.visible and d.mask.visible,"human concealment")
			d.change(2)
			await ticks(50)
			if d.morphs.size():check(d.morphs[0].get_blend_shape_value(0)>.95,"feeding morph")
			a.duration=2.0
			a.player.position=Vector3(0,.1,-80)
			a.crew[5].position=Vector3(1,.1,-80)
			a.pressing=true
			await ticks(50)
			a.pressing=false
			await ticks(165)
			check(a.infection!=null and a.mass==2,"extended conversion")
			await ticks(210)
			check(a.mass==4 and d.followers.size()==1,"mobile conversion and double yield")
		use("water")
		check(d.flags.has("water"),"basin")
		a.player.position=Vector3(17,.1,-105)
		a.interact()
		await ticks(170)
		check(a.player.position.y< -4.8,"service lift down")
		use("duct")
		await ticks(110)
		check(d.world.shutters.lab.position.y>5,"lab access")
		a.player.position=Vector3(17,-4.9,-177)
		await ticks(6)
		a.interact()
		await ticks(170)
		check(abs(a.player.position.y)<.2,"service lift up")
		if alien:
			use("lab")
			d.action(KEY_R)
			d.action(KEY_C)
			check(d.followers.size()==2 and d.form==3,"chamber and companion")
			a.player.position=Vector3(-32,.13,-151)
			await ticks(35)
			var n=d.patches.size()
			d.action(KEY_B)
			check(d.patches.size()==n+1,"construct colony")
		else:use("scope")
		use("radio")
		for beat in 3:
			await ticks(6)
			for i in 120:
				if absf(d.pulse-.5)<.105:break
				await physics_frame
			a.interact()
			await ticks(30)
		check(d.flags.has("radio"),"relay")
		use("lab")
		check(a.stage=="routing","lab switchboard")
		for line in 3:
			var panel=d.panel
			for i in 16:
				for j in 4:
					if a.stage!="routing" or panel.board!=line or panel.leads[i]==panel.LAYOUTS[line][i]:break
					panel.rotate(i)
			check(d.flags.get("lines",0)>line,"signal "+str(line))
		check(d.watch.active(),"night watch")
		if alien:d.change(1)
		else:a.board()
		for p in [Vector3(-74,.5,-69),Vector3(72,.5,-181),Vector3(0,.5,-191)]:
			a.player.position=p
			a.interact()
		if not alien:a.interact()
		check(d.flags.has("muster"),"triage count")
		use("evac")
		var size=d.patches.size()
		check(a.save_game(),"save")
		use("send")
		check(d.ending!="" and a.stage=="play","sea ending and free roam")
		a.load_save()
		d=a.district
		await ticks(5)
		check(d.patches.size()==size and d.flags.has("evac") and d.ending=="","world restore")
		if alien:check(d.form==1 and d.followers.size()==2,"form and followers restore")
		use("seal")
		check(d.ending!="" and a.stage=="play","land ending and free roam")
	a.stop_sound()
	var finish=Time.get_ticks_msec()+500
	while Time.get_ticks_msec()<finish:await process_frame
	a.queue_free()
	for i in 5:await process_frame
	print("District failures: ",errors)
	quit(int(errors>0))
