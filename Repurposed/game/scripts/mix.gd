extends Node3D
var layers={}
func start():
	for id in ["air","undertow","pulse"]:
		var node=AudioStreamPlayer.new()
		node.stream=load("res://sound/"+id+".wav")
		node.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		node.stream.loop_end=int(node.stream.get_length()*node.stream.mix_rate)
		node.volume_db=-24 if id!="pulse" else -70
		add_child(node)
		node.play()
		layers[id]=node

func effect(id,where,volume=-9,pitch=1.0):
	var node=AudioStreamPlayer3D.new()
	node.stream=load("res://sound/"+id+".wav")
	add_child(node)
	node.global_position=where
	node.volume_db=volume
	node.pitch_scale=pitch
	node.max_distance=34
	node.finished.connect(node.queue_free)
	node.play()

func intensity(value,dt):
	layers.pulse.volume_db=move_toward(layers.pulse.volume_db,-45+value*31,dt*14)

