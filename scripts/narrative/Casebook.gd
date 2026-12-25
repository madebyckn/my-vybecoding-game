class_name Casebook
extends PaperUI
var entries: Array[MemoryData]=[]
var tab:=0
var selected:=0
var headings: Array[String]=[]
var bodies: Array[String]=[]
var paper:=Control.new()
var bookmark: Tween
var leaf := Control.new()
var turn := 1.0

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	put(paper,Rect2(0,0,1280,720))
	paper.pivot_offset=Vector2(640,360)
	paper.draw.connect(_illustrate)
	put(leaf,Rect2(0,0,1280,720))
	leaf.draw.connect(_draw_leaf)
	section(0)
	label_at("S51_KEYS",Rect2(100,679,1080,36),18,IVORY,true)

func section(index: int) -> void:
	tab=index
	selected=0
	headings.clear()
	bodies.clear()
	if tab==0:
		headings.append("s5_note")
		bodies.append("s5_routine")
		for key: String in GameState.get_flag("office/notes",[]):
			headings.append("s5_intro")
			bodies.append(key)
	for m: MemoryData in entries:
		if not GameState.has_clue(m.clue.id): continue
		if tab==1 or (tab==2 and m.discovered()):
			headings.append(m.clue.title)
			bodies.append(m.text_key if tab==2 else m.clue.surface_description)
	_page(0)

func _page(index: int) -> void:
	selected=index
	for n: Node in paper.get_children():
		paper.remove_child(n)
		n.queue_free()
	for i: int in 4:
		var b:=button_at("s5_sections"+str(i),Rect2(133+255*i,89,245,42),section.bind(i),true)
		paper_take(b)
		if i==tab: b.add_theme_color_override("font_color",Color("922a18"))
	paper_take(label_at("s5_journal",Rect2(208,166,366,48),24,INK))
	for i: int in headings.size():
		var b:=button_at(("◆   " if selected==i else "◇   ")+tr(headings[i]),Rect2(196,240+i*53,372,47),_page.bind(i),true)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		paper_take(b)
	if headings.is_empty():
		paper_take(label_at("s5_empty",Rect2(700,235,366,100),23,INK,true))
	else:
		paper_take(label_at(headings[index],Rect2(680,165,425,75),26,INK,true))
		paper_take(label_at(bodies[index],Rect2(712,242,366,283),22,INK))
	paper_take(label_at("s5_index",Rect2(212,567,366,40),18,INK))
	paper_take(label_at("—   %02d   —"%(tab*2+2),Rect2(711,572,366,35),17,INK,true))
	paper.queue_redraw()
	if bookmark: bookmark.kill()
	const PageAudio = preload("res://scripts/narrative/PropAudio.gd")
	PageAudio.play(self, PageAudio.PAGE, 0.)
	_turn(1.)
	if not GameState.reduce_distortion:
		bookmark=create_tween().set_trans(Tween.TRANS_SINE)
		bookmark.tween_method(_turn,0.,1.,.42)

func _turn(t: float) -> void:
	turn=t
	leaf.queue_redraw()

func _draw_leaf() -> void:
	if turn>=1.: return
	var lift:=sin(PI*turn)
	var width:=509.*cos(PI*turn)
	var opacity:=1.-smoothstep(.69,1.,turn)
	for i in 24:
		var u:=i/24.
		var v:=(i+1)/24.
		var points:=PackedVector2Array()
		for f: float in [u,v,v,u]:
			var bend:=lift*sin(f*PI)
			var bottom:=points.size()>=2
			points.append(Vector2(640.+width*f+32.*bend,(643. if bottom else 74.)+(1. if bottom else -1.)*lift*(18.*f+9.*bend)))
		var color:=Color("edd7ac").darkened(.24*lift*(1.-u))
		color.a=opacity
		leaf.draw_colored_polygon(points,color)

func paper_take(c: Control) -> void:
	c.reparent(paper,false)

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("090808a9"))
	draw_texture_rect(preload("res://assets/textures/atelier/hide.png"),Rect2(92,39,1096,642),false,Color("743d31"))
	for inset: float in [0.,5.]:
		draw_rect(Rect2(104,51,1072,618).grow(-inset),Color("bd905c"),false,1.4)

func _illustrate() -> void:
	for x: float in [128.,641.]:
		var page:=Rect2(x,73,511,571)
		for i: int in range(4,0,-1):
			paper.draw_rect(Rect2(page.position+Vector2(0,i*2),page.size),Color("99734c") if i%2 else Color("d0ae74"))
		paper.draw_rect(page,Color("edd7ac"))
		paper.draw_texture_rect(preload("res://assets/textures/atelier/plaster.png"),page,false,Color(1,.89,.63,.39))
		for inset: float in [11.,15.]:
			paper.draw_rect(page.grow(-inset),Color(INK,.56),false,1.)
		paper.draw_line(Vector2(x+35,139),Vector2(x+476,139),Color(INK,.55))
		for corner: Vector2 in [page.position+Vector2(30,539),page.end-Vector2(30,32)]:
			for r: int in 3: paper.draw_arc(corner,5.+r*3.,0.,TAU,28,Color(INK,.5),1.,true)
	for i: int in 32:
		paper.draw_rect(Rect2(640-i,73,2*i+1,571),Color(.13,.06,.01,.026))
	paper.draw_rect(Rect2(157,72,14,587),Color("79332b"))
	paper.draw_line(Vector2(164,82),Vector2(164,646),GOLD)
	if tab!=3:
		# Pen study of a linden sprig, drawn into the flyleaf.
		for i: int in 53:
			var p:=Vector2(822+i*2.6,547-26.*sin(i*.037))
			paper.draw_circle(p,.98,INK)
			if i%7==0:
				var side:=1. if i%2 else -1.
				for j: int in 4:
					var d:=Vector2(18.,side*(14+j*2))
					paper.draw_polyline(PackedVector2Array([p,p+d*.44+Vector2(-3,side*j),p+d,p+d*.44+Vector2(4,-side*j),p]),Color(INK,.44),.85,true)
