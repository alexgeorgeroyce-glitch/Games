extends CharacterBody3D
var outside=false
var investigate=null
var hazard=null
var site
var avatar
var anim
var route=[]
var path=PackedVector2Array()
var cursor=0
var timer=0.0
var alert=0.0
var state="patrol"
var gone=false

func setup(facility,where,index):
	site=facility
	position=where
	var hit=CollisionShape3D.new()
	hit.shape=CapsuleShape3D.new()
	hit.shape.radius=.29
	hit.shape.height=1.8
	hit.position.y=.91
	add_child(hit)
	avatar=site.model("researcher",Vector3.ZERO,0,self)
	anim=avatar.find_child("AnimationPlayer",true,false)
	for clip in ["Walk","Run","Idle"]:anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	anim.play("Idle")
	route=[Vector2(-2,4),Vector2(-6,-3),Vector2(-1,-6),Vector2(5,-6),Vector2(6,3),Vector2(2,6)]
	cursor=index*2%route.size()
	timer=.33*index

func sense(target,others,dt):
	alert=maxf(0,alert-dt)
	var distance=position.distance_to(target.position)
	if distance<5.1:
		var query=PhysicsRayQueryParameters3D.create(position+Vector3.UP*1.51,target.position+Vector3.UP*.4,1,[get_rid()])
		var result=get_world_3d().direct_space_state.intersect_ray(query)
		if result.is_empty() or result.collider==target:
			alert=5
			for npc in others:
				if not npc.gone and position.distance_to(npc.position)<4.8:npc.alert=maxf(npc.alert,2.6)

func go(destination):
	var unit=1 if outside else 2
	var a=Vector2i(round(position.x*unit),round(position.z*unit))
	var b=Vector2i(destination*unit)
	if not site.grid.is_in_boundsv(a) or not site.grid.is_in_boundsv(b):return
	if site.grid.is_point_solid(a):
		for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			if site.grid.is_in_boundsv(a+d) and not site.grid.is_point_solid(a+d):
				a+=d
				break
	path=site.grid.get_point_path(a,b,true)
	if not path.is_empty():path.remove_at(0)

func tick(dt,player,crew,mode,evacuate):
	if gone:return
	var last=state
	if mode:sense(player,crew,dt)
	elif outside:alert=maxf(0,alert-dt)
	if alert<=0:hazard=null
	state="flee" if alert>3 else ("hide" if alert>0 else ("evacuate" if evacuate else "patrol"))
	if outside and state=="patrol" and investigate!=null:state="investigate"
	timer-=dt
	if last!=state or timer<=0:
		if state=="flee":
			var escape=route[0]
			var source=hazard if hazard!=null else player.position
			var danger=Vector2(source.x,source.z)
			for p in route:
				if p.distance_to(danger)>escape.distance_to(danger):escape=p
			go(escape)
			timer=.84
		elif state=="investigate":
			go(Vector2(investigate.x,investigate.z))
			timer=4
		elif outside and state=="evacuate":
			go(Vector2(0,-207))
			timer=9
		elif state=="evacuate":
			if position.z> -7.4:go(Vector2(0,-8))
			else:path=PackedVector2Array([Vector2(0,-11),Vector2(4,-14)])
			timer=3
		elif state=="hide":
			path.clear()
			timer=1
		else:
			cursor=(cursor+1)%route.size()
			go(route[cursor])
			timer=90 if outside else 6
	if outside and state=="investigate" and (path.is_empty() or timer<.1):investigate=null
	if (not outside and position.z< -10.6) or (outside and evacuate and position.distance_to(Vector3(0,0,-207))<2):
		disappear()
		return
	var wish=Vector3.ZERO
	if not path.is_empty():
		wish=Vector3(path[0].x-position.x,0,path[0].y-position.z)
		if wish.length()<.17:path.remove_at(0)
		else:wish=wish.normalized()
	var speed=3.04 if state in ["flee","evacuate"] else 1.21
	var walk=wish*speed
	for npc in crew:
		if npc==self or npc.gone:continue
		var gap=position-npc.position
		if gap.length()<.83:walk+=gap.normalized()*(.83-gap.length())*3
	velocity=Vector3(walk.x,-1,walk.z)
	if outside and path.is_empty() and state=="patrol":timer=minf(timer,3.4)
	move_and_slide()
	var clip="Idle" if wish.length()<.25 else ("Run" if speed>2 else "Walk")
	if clip!=anim.current_animation:anim.play(clip,.19)
	if wish.length()>.25:avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(wish.x,wish.z),minf(1,dt*8))

func disappear():
	gone=true
	visible=false
	collision_layer=0
	collision_mask=0
	anim.stop()

