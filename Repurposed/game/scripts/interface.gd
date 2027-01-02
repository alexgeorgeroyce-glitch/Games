extends CanvasLayer
const TYPE=preload("res://fonts/BarlowCondensed-SemiBold.ttf")
const PALE="edf4e8"
const GREEN="94e3d9"
const AMBER="ffad58"
var app
var screen
var goal
var stats
var prompt
var notice
var marker
var debug
var logtime=0.0
var binding=""
var mode=""
var y=0
var frame
func layer():
	var c=Control.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return c

func rect(where,size,color,owner):
	var c=ColorRect.new()
	c.color=Color(color)
	c.position=where
	c.size=size
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	owner.add_child(c)
	return c

func label(t,x,yy,size,color=PALE,width=0,align=0):
	var l=Label.new()
	l.text=t
	l.position=Vector2(x,yy)
	l.add_theme_font_override("font",TYPE)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color(color))
	l.add_theme_color_override("font_shadow_color",Color("041114"))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.size.x=width
	l.horizontal_alignment=align
	screen.add_child(l)
	return l

func style(color,border):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(color)
	s.border_width_left=3
	s.border_color=Color(border)
	s.content_margin_left=18
	return s

func button(text,callable,h=52):
	var b=Button.new()
	b.text=text
	b.size=Vector2(369,h)
	b.position=Vector2(68,y)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font",TYPE)
	b.add_theme_font_size_override("font_size",23 if h>40 else 18)
	for key in ["normal","hover","pressed","focus"]:
		var hot=key!="normal"
		b.add_theme_stylebox_override(key,style("a4ecdd" if hot else "142d33d4","ffad58" if hot else "447078"))
		b.add_theme_color_override("font_"+key+"_color",Color("0c1e23" if hot else PALE))
	b.pressed.connect(callable)
	screen.add_child(b)
	y+=h+8
	return b

func clear():
	if screen:
		remove_child(screen)
		screen.queue_free()
	screen=layer()
	binding=""

func menu(which):
	clear()
	mode=which
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var fade=TextureRect.new()
	fade.texture=GradientTexture2D.new()
	fade.texture.width=1280
	fade.texture.height=720
	fade.texture.gradient=Gradient.new()
	fade.texture.gradient.offsets=PackedFloat32Array([0,.29,.6,1])
	fade.texture.gradient.colors=PackedColorArray([Color("040e14fe"),Color("061419ed"),Color("06141942"),Color("020b1234")])
	fade.size=Vector2(1280,720)
	fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.add_child(fade)
	rect(Vector2(68,54),Vector2(21,5),AMBER,screen)
	label("D E E P   F I E L D     /     B I O L O G I C A L   R E S E A R C H",103,45,16,GREEN)
	label("A — 17      /      04",1025,45,19,PALE,188,2)
	rect(Vector2(68,645),Vector2(1144,1),"69868988",screen)
	label("C O N T A I N M E N T      /      D E L T A",68,659,16,GREEN)
	label("BEYOND CONTAINMENT     0.3",973,657,18,PALE,239,2)
	if which=="settings":
		label("SYSTEMS",65,77,56)
		label("AUDIO     /     MASTER",69,153,18,GREEN)
		var slider=HSlider.new()
		slider.position=Vector2(70,186)
		slider.size=Vector2(364,20)
		slider.value=app.volume*100
		slider.value_changed.connect(func(v):app.volume=v/100.0;app.apply_settings())
		screen.add_child(slider)
		y=217
		button("RENDER SCALE     /     "+("100%" if app.high else "70%"),func():app.high=not app.high;app.apply_settings();menu("settings"),42)
		button("TELEMETRY     /     "+("ON" if app.fps else "OFF"),func():app.fps=not app.fps;menu("settings"),42)
		button("CONVERSION     /     %.1f s"%(2.77*app.duration),func():app.duration=1.5 if app.duration==1.0 else (2.0 if app.duration==1.5 else 1.0);menu("settings"),36)
		label("SELECT A CONTROL, THEN PRESS A KEY",69,359,17,GREEN)
		y=386
		for k in ["forward","back","left","right","interact","ability"]:
			var b=button(k.to_upper()+"     /     "+OS.get_keycode_string(app.keys[k]),func():pass,26)
			b.pressed.connect(func():binding=k;b.text="PRESS A KEY   /   ESC TO CANCEL")
		button("BACK",app.back,39)
		return
	if which=="title":
		label("REPURPOSED",63,142,103)
		label("Beyond Containment     /     The district is calling.",70,275,26,GREEN)
		y=355
		button("01     /     NEW GAME",func():menu("roles"))
		if app.has_save():button("02     /     CONTINUE",app.load_save)
		button("SYSTEMS",func():menu("settings"))
		button("QUIT",app.quit)
		label("SPECIMEN    /    SUTURE",908,584,24,AMBER,300,2)
		label("STATUS   •   UNCONTAINED",906,613,16,PALE,302,2)
	elif which=="roles":
		label("SELECT HOST",64,127,76)
		label("FIELD TEAM    /    First person",69,251,23,GREEN)
		label("Restore power and drive out before the air fails.",69,286,21)
		y=332
		button("DEPLOY     /     RESEARCHER",func():app.begin(false))
		label("SUTURE    /    Third person",69,419,23,AMBER)
		label("Absorb two hosts, evolve and breach the lock.",69,451,21)
		y=493
		button("EMERGE     /     ORGANISM",func():app.begin(true))
		button("BACK",app.back,39)
	elif which=="pause":
		label("SUSPENDED",64,150,80)
		y=298
		button("RESUME",app.resume)
		if app.infection or (app.district and app.district.ride):button("RESUME TO FINISH ACTION",app.resume)
		else:button("SAVE SESSION",func():if app.save_game():menu("saved"))
		button("SYSTEMS",func():menu("settings"))
		button("END SESSION",app.title)
		button("QUIT",app.quit)
	elif which=="saved":
		label("SESSION SAVED",63,152,72)
		y=345
		button("RESUME",app.resume)
		button("TITLE",app.title)
	else:
		label("EVACUATED" if which=="won" else "SIGNAL LOST",64,161,78)
		label(app.result,69,279,24,GREEN)
		y=390
		button("NEW SESSION",app.title)
		button("QUIT",app.quit)

func hud():
	clear()
	mode="hud"
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	rect(Vector2(34,33),Vector2(392,79),"05141bdf",screen)
	rect(Vector2(34,33),Vector2(4,79),AMBER,screen)
	label("NORTH BASIN     /     ACTIVE DIRECTIVE" if app.district else "A — 17      /      ACTIVE DIRECTIVE",55,41,16,GREEN)
	goal=label("",54,65,24)
	rect(Vector2(34,629),Vector2(512,57),"05141bd9",screen)
	stats=label("",52,643,22)
	debug=label("",839,36,18,GREEN,407,2)
	notice=label("",315,147,23,AMBER,650,1)
	prompt=label("",287,552,26,PALE,706,1)
	marker=label("",0,0,19,AMBER,170,1)
	label("+",628,342,24,PALE,24,1)
	label("M   MAP     /     F5   SAVE     /     ESC   MENU" if app.district else "F   LIGHT     /     F5   SAVE     /     ESC   MENU",824,652,17,GREEN,420,2)

func message(line):
	notice.text=line
	logtime=3.4

func update(dt):
	logtime-=dt
	if logtime<=0:notice.text=""
	goal.text=app.directive()
	stats.text=app.status()
	prompt.text=app.prompt()
	debug.text="%d FPS    /    %d MB    /    %d DRAWS"%[Engine.get_frames_per_second(),OS.get_static_memory_usage()/1048576,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)] if app.fps else ""
	var point=app.target()
	var cam=app.camera
	var dist=point.distance_to(app.player.position)
	var back=cam.to_local(point).z>=-.01
	var p=Vector2.ZERO if back else cam.unproject_position(point)
	var scale=Vector2(1280,720)/get_viewport().get_visible_rect().size
	p*=scale
	if back:p=Vector2(1240 if cam.to_local(point).x>0 else 40,360)
	marker.position=Vector2(clampf(p.x,106,1174)-85,clampf(p.y,128,514))
	marker.text=("%s  %d m"%["◀" if p.x<100 else ("▶" if p.x>1180 else "◇"),ceil(dist)]) if dist>2.4 else ""


func atlas(p):
	return Vector2(360+p.x*3.0,92+(-p.z-56)*3.0)

func district_map(page=""):
	clear()
	mode="map"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var d=app.district
	rect(Vector2.ZERO,Vector2(1280,720),"031218f8",screen)
	label("NORTH BASIN     /     FIELD ATLAS",55,26,33)
	label("A–17    ↓    SOUTH ROAD",238,66,15,GREEN)
	rect(Vector2(59,91),Vector2(602,530),"102a30",screen)
	for i in range(10):
		rect(Vector2(60+i*60,92),Vector2(1,528),"255059",screen)
		rect(Vector2(60,92+i*56),Vector2(600,1),"255059",screen)
	for z in [-69,-119,-189]:rect(atlas(Vector3(-91,0,z)),Vector2(546,8),"557177",screen)
	for x in [0,-54,79]:rect(atlas(Vector3(x,0,-69)),Vector2(8,368 if x==0 else 154),"557177",screen)
	rect(atlas(Vector3(25,0,-130)),Vector2(102,105),"295d70",screen)
	rect(atlas(Vector3(-96,0,-128)),Vector2(135,156),"1b423c",screen)
	rect(atlas(Vector3(17,0,-105)),Vector2(3,216),AMBER,screen)
	for lift in d.world.lifts:label("◆",atlas(lift.position).x-6,atlas(lift.position).y-11,16,AMBER)
	if d.watch.active():
		for i in d.watch.ROSTER.size():
			if not d.flags.has("signed"+str(i)):
				var stop=atlas(d.watch.ROSTER[i][1])
				label("◆ "+d.watch.ROSTER[i][0],stop.x-15,stop.y-10,18,AMBER)
	for patch in d.patches:
		rect(atlas(patch.position)-Vector2(7,7),Vector2(14,14),"f36a41",screen)
	for id in d.PLACES:
		if id in ["send","seal","scope"]:continue
		var point=atlas(d.world.points[id])
		var b=button(("✓ " if d.flags.has(id) else "")+d.PLACES[id],func():district_map(id),30)
		b.size=Vector2(104,30)
		b.position=point-Vector2(52,15)
		b.add_theme_font_size_override("font_size",16)
		if id==d.next() or id==page:b.add_theme_color_override("font_color",AMBER)
	var here=atlas(app.player.position)
	label("◆",here.x-9,here.y-16,25,"ffffff")
	label("◆   YOU          AMBER   /   LIFTS          RED   /   GROWTH          NORTH   ↓",59,642,17,GREEN)
	label("03     /     "+("THE SUTURE" if app.alien else "FIELD TEAM"),715,56,20,AMBER)
	label(d.objective(),715,95,34)
	var id=page if page!="" else d.recent
	label(d.PLACES.get(id,"Dispatch").to_upper()+"     /     ARCHIVE",716,174,19,GREEN)
	var copy=d.NOTES.get(id,"") if d.flags.has(id) else ""
	if page=="" and d.ending!="":copy=d.flags.epilogue
	if copy=="":copy="Select a location to track it. Follow the amber marker.
Read terminals to recover recordings and field reports."
	var note=label(copy,716,205,22,PALE,478)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var guide="1   Vagrant     2   Concealment     3   Assimilator
4   Architect     B   Grow     C   Companion
R   Store     T   Withdraw     /     Chamber only" if app.alien else "Rowan House and the infirmary offer alternate outcomes.
Clear growth on foot to give staff a safer route.
The two terminals at Muster decide the final call."
	if d.watch.active():
		guide="IVO   /   Freight ramp     •     LIN   /   Clinic yard\nEDDA   /   East spillway     •     Choose any two\n"+("Approach in concealment and press interact." if app.alien else "Stop within 6 m and press interact from the driver seat.")
	label(guide,716,348,19,GREEN)
	y=462
	if page!="":
		var pin=button("TRACK     /     "+d.PLACES[page],func():d.tracking=page;app.resume())
		pin.position.x=716
	var reset=button("FOLLOW CAMPAIGN",func():d.tracking="";app.resume())
	reset.position.x=716
	var close=button("M     /     RETURN",app.resume)
	close.position.x=716
