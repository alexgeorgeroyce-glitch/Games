extends SceneTree
func _initialize():call_deferred("test")
func test():
	var a=load("res://main.tscn").instantiate()
	root.add_child(a)
	while a.stage=="loading":await process_frame
	print("Pack loaded: ",a.bank.size()," models, stage ",a.stage)
	if a.bank.size()!=14 or a.stage!="menu":quit(1);return
	for role in [false,true]:
		a.begin(role)
		for i in 25:await physics_frame
		print("Loaded role ",role," crew ",a.crew.size()," wheels ",a.van.tires.size()," door ",a.site.door.position)
		if a.crew.size()!=4 or a.van.tires.size()!=4:quit(1);return
	a.stop_sound()
	var finish=Time.get_ticks_msec()+420
	while Time.get_ticks_msec()<finish:await process_frame
	a.queue_free()
	for i in 6:await process_frame
	print("Pack smoke checks complete.")
	quit()
