extends RefCounted

# Rotate patch leads until a continuous circuit reaches the required receivers.
# Each nibble describes north, east, south and west connectors respectively.
const LAYOUTS=[
	[6,10,14,12, 5,6,9,5, 3,9,6,9, 2,10,11,8],
	[6,10,12,4, 5,4,3,13, 7,11,12,5, 1,2,11,9],
	[6,14,10,8, 5,3,10,12, 3,12,4,5, 2,11,11,9]
]
var app
var leads=[]
var board=0
var tiles=[]
var reached={}
var caption
var title
var rng=RandomNumberGenerator.new()

func start(game):
	app=game
	rng.seed=1761 if app.alien else 1718
	app.stage="routing"
	app.get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var ui=app.ui
	ui.clear()
	ui.mode="routing"
	ui.rect(Vector2.ZERO,Vector2(1280,720),"051418fa",ui.screen)
	ui.label("B    /    SIGNAL LAB",95,69,20,ui.AMBER)
	title=ui.label("",94,111,54)
	ui.label("MIRA    /    ANALOGUE BYPASS",96,224,19,ui.GREEN)
	ui.label("The roll call is travelling on three lines.\nRotate the leads to trace each one.\n\nStart in the upper left. Connect every tile\nto the live circuit. Teal means connected.",96,268,26)
	caption=ui.label("",96,492,24,ui.AMBER)
	ui.y=565
	ui.button("ESC     /     DISCONNECT",app.resume).position.x=96
	for i in 16:
		var b=Button.new()
		b.size=Vector2(120,120)
		b.position=Vector2(642+124*(i%4),109+124*(i/4))
		b.add_theme_font_size_override("font_size",78)
		b.add_theme_stylebox_override("normal",ui.style("122a31","28464c"))
		b.add_theme_stylebox_override("hover",ui.style("234047","ffad58"))
		b.pressed.connect(rotate.bind(i))
		ui.screen.add_child(b)
		for offset in [Vector2(0,-30),Vector2(30,0),Vector2(0,30),Vector2(-30,0)]:
			var size=offset.abs()*2+Vector2(10,10)
			ui.rect(Vector2(60,60)+offset-size*.5,size,"ffffff",b)
		ui.rect(Vector2(50,50),Vector2(20,20),"ffffff",b)
		tiles.append(b)
	load_line()

func turn(x):return ((x<<1)&15)|(x>>3)

func load_line():
	board=int(app.district.flags.get("lines",0))
	leads=LAYOUTS[board].duplicate()
	for i in leads.size():
		for j in rng.randi_range(0,3):leads[i]=turn(leads[i])
	title.text=["01   /   CARRIER","02   /   REPLY","03   /   MEMORY"][board]
	refresh()

func rotate(i):
	if app.stage!="routing":return
	leads[i]=turn(leads[i])
	refresh()
	if reached.size()==16:
		app.district.flags.lines=board+1
		if board==2:
			app.resume()
			app.district.decode()
		else:load_line()

func refresh():
	reached={0:true}
	var queue=[0]
	while not queue.is_empty():
		var i=queue.pop_front()
		for k in 4:
			var j=i+[-4,1,4,-1][k]
			if j<0 or j>=16 or abs(i%4-j%4)>1 or reached.has(j):continue
			if (leads[i] & (1<<k)) and (leads[j] & (1<<((k+2)%4))):
				reached[j]=true
				queue.append(j)
	for i in 16:
		var color=Color(app.ui.GREEN if reached.has(i) else "788a90")
		for k in 4:
			var segment=tiles[i].get_child(k)
			segment.visible=bool(leads[i] & (1<<k))
			segment.color=color
		tiles[i].get_child(4).color=Color(app.ui.AMBER) if i==0 else color
	caption.text="%02d   /   16     LIVE"%reached.size()
