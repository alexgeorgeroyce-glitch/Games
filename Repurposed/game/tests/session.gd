extends SceneTree
class TestGame extends "res://scripts/main.gd":
	var buttons={}
	func down(action):return buttons.has(action)
var a
var errors=0
func _initialize():call_deferred("run")
func verify(ok,message):
	if not ok:errors+=1
	print("PASS " if ok else "FAIL ",message)
func ticks(n):
	for i in n:await physics_frame
func run():
	a=TestGame.new()
	a.save_path="user://test-only-session.json"
	root.add_child(a)
	while a.stage=="loading":await process_frame
	verify(a.stage=="menu","launch")
	a.ui.menu("settings")
	a.ui.menu("roles")
	a.begin(false)
	await ticks(40)
	var initial=a.crew[0].position
	a.buttons.forward=true
	await ticks(60)
	verify(a.player.position.z<3,"walk")
	verify(initial.distance_to(a.crew[0].position)>.4,"NPC movement")
	await ticks(220)
	verify(a.player.position.z> -9 and a.player.position.z< -8,"closed shutter collision")
	a.buttons.clear()
	a.player.position=Vector3(-6.9,.03,2)
	a.interact()
	verify(a.power,"grid restored")
	a.player.position=Vector3(4,.03,-2.6)
	a.interact()
	await ticks(120)
	verify(a.site.door.position.y>5,"shutter opened")
	verify(a.save_game(),"save session")
	a.power=false
	a.load_save()
	await ticks(60)
	verify(a.power and a.site.opened and a.player.position.distance_to(Vector3(4,0,-2.6))<.2,"restore state")
	print("vehicle rest ",a.van.position," wheels ",a.van.tires.size()," contacts ",a.van.tires.filter(func(t):return t.is_in_contact()).size())
	verify(a.van.tires.size()==4 and a.van.tires.all(func(t):return t.is_in_contact()),"suspension")
	a.player.position=Vector3(1.52,.02,-16)
	a.interact()
	verify(a.driving,"board")
	a.buttons.forward=true
	a.buttons.left=true
	await ticks(8)
	verify(a.van.steering>.1,"steering response")
	a.buttons.erase("left")
	await ticks(113)
	print("Driving: ",a.van.position," velocity ",a.van.linear_velocity)
	verify(a.van.position.z< -18,"throttle")
	a.buttons.clear()
	a.buttons.brake=true
	await ticks(110)
	a.buttons.clear()
	print("Brake velocity ",a.van.linear_velocity)
	verify(a.van.linear_velocity.length()<1.4,"braking")
	a.interact()
	verify(not a.driving,"exit")
	a.interact()
	a.buttons.forward=true
	for i in 510:
		await physics_frame
		if a.stage=="ended":break
	verify(a.stage=="ended" and a.ui.mode=="won","human extraction")
	a.buttons.clear()
	a.begin(true)
	await ticks(16)
	a.player.position=a.crew[0].position+Vector3(.81,.02,0)
	a.buttons.interact=true
	await ticks(12)
	verify(a.crew[0].state=="onset" and a.mass==0,"infection onset without reward")
	a.buttons.clear()
	await ticks(4)
	verify(a.infection==null and a.alive()==4 and a.mass==0,"interrupted onset restores host")
	for i in 2:
		a.player.position=a.crew[i].position+Vector3(.81,.02,0)
		a.buttons.interact=true
		await ticks(41)
		a.buttons.clear()
		verify(a.crew[i].state=="progression" and a.mass==i,"stagger before conversion "+str(i+1))
		await ticks(50)
		verify(a.crew[i].state=="distress","distress "+str(i+1))
		await ticks(68)
		verify(a.crew[i].state=="emergence" and a.infection.shell.visible,"visible emergence "+str(i+1))
		await ticks(52)
		verify(a.mass==i+1 and a.crew[i].state=="repurposed","capture "+str(i+1))
	a.buttons.clear()
	verify(a.alive()==2,"crew removal")
	await ticks(92)
	verify(a.suit.scale.x>.73,"evolution")
	a.player.position=Vector3(0,.02,-7.7)
	a.interact()
	await ticks(130)
	verify(a.site.opened,"seal breach")
	a.player.position=Vector3(2.1,.05,-10)
	a.buttons.forward=true
	for i in 575:
		await physics_frame
		if a.stage=="ended":break
	verify(a.stage=="ended" and a.ui.mode=="won","organism extraction")
	a.buttons.clear()
	a.begin(false)
	a.air=.02
	await ticks(5)
	verify(a.stage=="ended" and a.ui.mode=="lost","reserve timeout")
	print("Session failures: ",errors)
	paused=false
	a.stop_sound()
	var finish=Time.get_ticks_msec()+460
	while Time.get_ticks_msec()<finish:await process_frame
	a.queue_free()
	for i in 5:await process_frame
	quit(int(errors>0))
