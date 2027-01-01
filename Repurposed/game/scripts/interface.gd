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
	label("FACILITY BUILD     0.2",973,657,18,PALE,239,2)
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
		label("SELECT A CONTROL, THEN PRESS A KEY",69,322,17,GREEN)
		y=354
		for k in ["forward","back","left","right","interact","ability"]:
			var b=button(k.to_upper()+"     /     "+OS.get_keycode_string(app.keys[k]),func():pass,29)
			b.pressed.connect(func():binding=k;b.text="PRESS A KEY   /   ESC TO CANCEL")
		button("BACK",app.back,39)
		return
	if which=="title":
		label("REPURPOSED",63,142,103)
		label("A containment breach. Two ways out.",70,275,26,GREEN)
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
		button("SAVE SESSION",func():if app.save_game():menu("saved"))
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
	label("A — 17      /      ACTIVE DIRECTIVE",55,41,16,GREEN)
	goal=label("",54,65,24)
	rect(Vector2(34,629),Vector2(512,57),"05141bd9",screen)
	stats=label("",52,643,22)
	debug=label("",839,36,18,GREEN,407,2)
	notice=label("",315,147,23,AMBER,650,1)
	prompt=label("",287,552,26,PALE,706,1)
	marker=label("",0,0,19,AMBER,170,1)
	label("+",628,342,24,PALE,24,1)
	label("F   LIGHT     /     F5   SAVE     /     ESC   MENU",824,652,17,GREEN,420,2)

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
	var back=cam.is_position_behind(point)
	var p=cam.unproject_position(point)
	var scale=Vector2(1280,720)/get_viewport().get_visible_rect().size
	p*=scale
	if back:p=Vector2(1240 if cam.to_local(point).x>0 else 40,360)
	marker.position=Vector2(clampf(p.x,106,1174)-85,clampf(p.y,128,514))
	marker.text=("%s  %d m"%["◀" if p.x<100 else ("▶" if p.x>1180 else "◇"),ceil(dist)]) if dist>2.4 else ""

