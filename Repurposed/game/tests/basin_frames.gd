extends SceneTree
func _initialize():call_deferred("run")
func run():
	var a=load("res://main.tscn").instantiate()
	root.add_child(a)
	while a.stage=="loading":await process_frame
	a.begin(false)
	a.site.opened=true
	a.beyond()
	for frame in [["turbine",-34,-65],["forest",-74,-133],["lake",42,-126],["lab",-34,-137],["map",0,-65]]:
		a.player.position=Vector3(frame[1],.12,frame[2])
		if frame[0]=="map":
			a.stage="map"
			a.ui.district_map()
		for i in 4:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/"+frame[0]+".png")
		print(frame[0]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	a.stop_sound()
	a.queue_free()
	for i in 4:await process_frame
	quit()
