extends SceneTree

var errors := 0
func check(ok, message):
	if not ok:
		push_error(message)
		errors += 1

func _initialize():
	call_deferred("test")

func test():
	var models := DirAccess.get_files_at("res://models")
	var count := 0
	for file in models:
		if not file.ends_with(".glb"): continue
		var scene = load("res://models/" + file)
		check(scene != null, file)
		if scene == null: continue
		var item = scene.instantiate()
		root.add_child(item)
		var textured = 0
		var normals = 0
		var tris = 0
		var surfaces = 0
		var wheels = 0
		for node in item.find_children("*","MeshInstance3D",true,false):
			if "wheel" in node.name: wheels += 1
			for s in node.mesh.get_surface_count():
				var arrays = node.mesh.surface_get_arrays(s)
				var mat = node.mesh.surface_get_material(s)
				check(mat is StandardMaterial3D, file+" material")
				if mat.albedo_texture and mat.albedo_texture.get_width()>0: textured += 1
				if mat.normal_texture: normals += 1
				tris += (arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX].size())/3
				surfaces += 1
		check(textured > 0 and normals > 0 and tris > 0, file+" PBR")
		print(file," triangles=",tris," surfaces=",surfaces," textured=",textured," normals=",normals)
		if file=="transport.glb": check(wheels==4,"four wheel nodes")
		if file in ["researcher.glb","organism.glb"]:
			var skeleton = item.find_child("Skeleton3D",true,false)
			var player = item.find_child("AnimationPlayer",true,false)
			check(skeleton!=null and player!=null,file+" rig")
			if skeleton and player:
				print("bones=",skeleton.get_bone_count()," clips=",player.get_animation_list())
				check(skeleton.get_bone_count()>=20 and player.get_animation_list().size()>=3,file+" animation count")
				for clip in player.get_animation_list():
					if clip=="RESET":continue
					player.play(clip)
					player.advance(0)
					var old=[]
					for i in skeleton.get_bone_count():old.append(skeleton.get_bone_global_pose(i))
					player.seek(player.current_animation_length*.35,true)
					var moved=0
					for i in skeleton.get_bone_count():
						var pose=skeleton.get_bone_global_pose(i)
						check(pose.is_finite(),file+" nonfinite pose")
						if not pose.is_equal_approx(old[i]):moved+=1
					check(moved>=2,file+" static "+clip)
		item.free()
		count+=1
	check(count==14,"expected 14 assets")
	print("Godot asset checks: ",count," models, ",errors," failures")
	quit(int(errors>0))
