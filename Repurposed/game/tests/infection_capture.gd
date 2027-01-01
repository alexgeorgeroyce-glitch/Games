extends SceneTree

class CaptureGame extends "res://scripts/main.gd":
	var hold := false
	func down(action):
		return hold and action == "interact"

var game: CaptureGame

func _initialize():
	call_deferred("capture")

func capture():
	game = CaptureGame.new()
	root.add_child(game)
	while game.stage == "loading":
		await process_frame
	game.begin(true)
	var host = game.crew[0]
	game.player.position = host.position + Vector3(0, 0, 1.42)
	game.aim = 0.0
	game.pitch = -.16
	game.hold = true
	var frames := {"onset": 13, "progression": 50, "distress": 99, "conversion": 142, "emergence": 185}
	for frame in range(1, 190):
		await physics_frame
		for stage in frames:
			if frame == frames[stage]:
				await RenderingServer.frame_post_draw
				var path := ProjectSettings.globalize_path("res://../reports/infection-" + stage + ".png")
				if root.get_texture().get_image().save_png(path) != OK:
					push_error("Could not save " + path)
				print("Captured ", stage, " at ", frame)
	game.stop_sound()
	await create_timer(.48).timeout
	game.queue_free()
	await process_frame
	quit()
