extends RefCounted

const SKIN = preload("res://scripts/infection.gdshader")
const CONTACT_TIME := 1.0 / 1.74
const PROGRESSION_END := .72
const DISTRESS_END := 1.55
const EMERGENCE_START := 2.06
const CONVERSION_END := 2.77

var mobile := false
var rate := 1.0
var host
var elapsed := 0.0
var contact := 0.0
var committed := false
var phase := 0
var shell: Node3D
var shell_animation: AnimationPlayer
var focus_light: OmniLight3D
var materials: Array[ShaderMaterial] = []
var original_materials := {}

func start(subject, site, mix):
	host = subject
	host.state = "onset"
	host.anim.play("InfectionOnset", .06)
	for node in host.avatar.find_children("*", "MeshInstance3D", true, false):
		for index in node.mesh.get_surface_count():
			var base = node.mesh.surface_get_material(index) as StandardMaterial3D
			if base == null:
				continue
			var material := ShaderMaterial.new()
			material.shader = SKIN
			material.set_shader_parameter("suit_color", base.albedo_color)
			if base.albedo_texture:
				material.set_shader_parameter("fabric", base.albedo_texture)
				material.set_shader_parameter("has_fabric", true)
			if base.normal_texture:
				material.set_shader_parameter("fabric_normal", base.normal_texture)
				material.set_shader_parameter("has_normal", true)
			if not original_materials.has(node):
				original_materials[node] = {}
			original_materials[node][index] = node.get_surface_override_material(index)
			node.set_surface_override_material(index, material)
			materials.append(material)
	focus_light = site.light(host.position + Vector3.UP * 1.16, "eb4c26", .36, 2.55)
	mix.effect("infection_onset", host.position + Vector3.UP * .8, -5)

func cancel():
	for mesh in original_materials:
		for index in original_materials[mesh]:
			mesh.set_surface_override_material(index, original_materials[mesh][index])
	focus_light.queue_free()
	host.state = "patrol"
	host.timer = 0
	host.anim.play("Idle", .18)

func advance(dt, site, mix) -> bool:
	if not committed:
		contact += dt
		paint(.28 * clampf(contact / CONTACT_TIME, 0, 1), 0.0)
		if contact >= CONTACT_TIME:
			committed = true
			phase = 1
			react("progression", "InfectionProgression", "infection_distress", mix)
		return false
	elapsed += dt * rate
	if elapsed >= PROGRESSION_END and phase == 1:
		phase = 2
		react("distress", "InfectionDistress", "", mix)
	if elapsed >= DISTRESS_END and phase == 2:
		phase = 3
		react("conversion", "InfectionConversion", "infection_conversion", mix)
	if elapsed >= EMERGENCE_START and phase == 3:
		phase = 4
		host.state = "emergence"
		shell = site.model("organism", host.position, host.avatar.rotation.y)
		shell_animation = shell.find_child("AnimationPlayer", true, false)
		shell_animation.play("Emerge", .08, rate)
		shell.scale = Vector3.ONE * .06
		mix.effect("infection_impact", host.position, -4)
	var reveal := smoothstep(EMERGENCE_START, CONVERSION_END, elapsed)
	if shell:
		var unfold := sin(reveal * PI)
		shell.scale = Vector3(.64 + .18*unfold, .72 - .22*unfold, .65 + .11*unfold) * maxf(.08, reveal)
		shell.rotation.z = unfold * .32 * cos(PI*reveal)
		host.avatar.scale = Vector3(1.0 + .12*unfold, 1.0 - .53*reveal, 1.0 + .18*unfold)
		shell.position.y = host.position.y + lerpf(.48, .025, reveal)
	paint(lerpf(.28, 1.0, smoothstep(0.0, DISTRESS_END + .6, elapsed)), reveal)
	if elapsed < CONVERSION_END:
		return false
	host.state = "repurposed"
	host.disappear()
	shell_animation.play("Settle", .13)
	mix.effect("infection_recovery", host.position, -9)
	focus_light.queue_free()
	if mobile:return true
	# Leave a spent patch of tissue once the emerging form has settled.
	var tween := shell.create_tween()
	tween.tween_interval(.65)
	tween.tween_property(shell, "scale", Vector3(.62, .09, .66), .72).set_trans(Tween.TRANS_SINE)
	return true

func react(state: String, clip: String, sound: String, mix):
	host.state = state
	host.anim.play(clip, .14, rate)
	if sound != "":
		mix.effect(sound, host.position + Vector3.UP * .72, -5)

func paint(amount: float, removal: float):
	for material in materials:
		material.set_shader_parameter("infection", amount)
		material.set_shader_parameter("collapse", removal)
	focus_light.light_energy = .34 + amount * .9
