extends SceneTree
func _initialize():call_deferred("run")
func snap(name):
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../reports/"+name+".png"))
	print("Frame: ",name," meshes: ",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)," calls: ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," memory: ",OS.get_static_memory_usage())
func run():
	var a=load("res://main.tscn").instantiate()
	root.add_child(a)
	while a.stage=="loading":await process_frame
	await snap("title")
	a.ui.menu("roles")
	await snap("select")
	a.begin(false)
	await snap("laboratory")
	a.player.position=Vector3(-6,.1,2)
	a.aim=PI/2
	await snap("power")
	a.begin(true)
	await snap("organism_play")
	a.begin(false)
	a.site.opened=true
	a.van.visible=true
	a.site.door.position.y=5.36
	a.player.position=Vector3(0,.1,-10)
	await snap("bay")
	a.driving=true
	a.player.collision_layer=0
	a.player.collision_mask=0
	await snap("driving")
	var start=Time.get_ticks_msec()
	for i in 30:await process_frame
	print("30 frames in ",Time.get_ticks_msec()-start,"ms")
	a.stop_sound()
	var finish=Time.get_ticks_msec()+460
	while Time.get_ticks_msec()<finish:await process_frame
	a.queue_free()
	for i in 5:await process_frame
	quit()
