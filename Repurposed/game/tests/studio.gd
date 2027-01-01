extends SceneTree
func _initialize(): call_deferred("render")
func render():
	root.msaa_3d=Viewport.MSAA_4X
	var world = Node3D.new()
	root.add_child(world)
	var cam=Camera3D.new()
	world.add_child(cam)
	cam.fov=32
	var we=WorldEnvironment.new()
	var env=Environment.new()
	we.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("162128")
	env.sky=Sky.new()
	var pano=PanoramaSkyMaterial.new()
	pano.panorama=load("res://surfaces/warehouse.hdr")
	env.sky.sky_material=pano
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b9e2eb")
	env.ambient_light_energy=.38
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	world.add_child(we)
	var floor_node=MeshInstance3D.new()
	floor_node.mesh=PlaneMesh.new()
	floor_node.mesh.size=Vector2(100,100)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("273441")
	floor_node.material_override=mat
	world.add_child(floor_node)
	for a in [[Vector3(3,5,4),Color("fff2d7"),2.0],[Vector3(-3,2,-4),Color("71e6ff"),3.4],[Vector3(2,2,-4),Color("ff9066"),2.3]]:
		var light=DirectionalLight3D.new()
		world.add_child(light)
		light.position=a[0]
		light.look_at(Vector3.ZERO)
		light.light_color=a[1]
		light.light_energy=a[2]*.23
		light.shadow_enabled=a[2]==2.0
		light.directional_shadow_max_distance=14
	var files=["researcher","organism","transport","industrial_microscope","metal_office_desk","chemistry_set","classic_laptop","metal_stool_01","industrial_storage_cart","power_box_01","portable_generator","security_camera_01","colony"]
	for i in files.size():
		var item=load("res://models/"+files[i]+".glb").instantiate()
		world.add_child(item)
		var player=item.find_child("AnimationPlayer",true,false)
		if player:
			player.play("Idle")
			player.advance(.22)
			player.pause()
		var target=Vector3.UP*[.91,.64,.84,.23,.4,.15,.25,.44,.68,.25,.3,.14,1.75][i]
		var dist=[3.89,6.2,6.3,1.13,2.9,1.11,1.3,1.91,3.4,1.2,1.78,.87,6.92][i]
		cam.position=target+Vector3(.46,.24 if i!=1 else .45,1).normalized()*dist
		cam.look_at(target)
		await process_frame
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.save_png(ProjectSettings.globalize_path("res://../reports/"+files[i]+".png"))
		item.free()
	quit()
