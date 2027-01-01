extends VehicleBody3D
var tires=[]
var motor
func build(site):
	mass=920
	position=Vector3(0,.54,-16)
	rotation.y=PI
	var collision=CollisionShape3D.new()
	collision.shape=BoxShape3D.new()
	collision.shape.size=Vector3(1.71,1.39,3.45)
	collision.position.y=.62
	add_child(collision)
	var van=site.model("transport",Vector3(0,-.45,0),0,self)
	for part in van.get_children():
		if not "wheel-" in part.name:continue
		var wheel=VehicleWheel3D.new()
		wheel.position=Vector3(sign(part.position.x)*.57,.27,part.position.z)
		wheel.use_as_steering="front" in part.name
		wheel.use_as_traction=true
		wheel.wheel_radius=.395
		wheel.wheel_rest_length=.39
		wheel.suspension_travel=.24
		wheel.suspension_stiffness=45
		wheel.suspension_max_force=6900
		wheel.damping_compression=3.4
		wheel.damping_relaxation=4.8
		wheel.wheel_friction_slip=3.7
		add_child(wheel)
		part.reparent(wheel,false)
		part.position=Vector3(-sign(wheel.position.x)*.17,0,0)
		tires.append(wheel)
	motor=AudioStreamPlayer3D.new()
	motor.stream=load("res://sound/engine.wav")
	motor.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	motor.stream.loop_end=int(motor.stream.get_length()*motor.stream.mix_rate)
	motor.volume_db=-14
	add_child(motor)
	for x in [-.62,.62]:
		var head=SpotLight3D.new()
		head.position=Vector3(x,.4,1.89)
		head.rotation.y=PI
		head.spot_range=19
		head.spot_angle=31
		head.light_energy=4
		add_child(head)
	brake=28

func drive(thrust,turn,stop,dt):
	if not motor.playing:motor.play()
	motor.pitch_scale=.83+linear_velocity.length()*.088
	steering=move_toward(steering,turn*.47,dt*1.6)
	brake=26 if stop else (1.7 if not thrust else 0)
	engine_force=0 if stop or linear_velocity.length()>13 else thrust*480

func park():
	engine_force=0
	steering=0
	brake=36
	motor.stop()

