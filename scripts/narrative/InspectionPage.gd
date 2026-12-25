extends Control
## A page is drawn once per language, then mapped to the bent sheet.
const FONT=preload("res://assets/fonts/Serif.ttf")
const PAPER=preload("res://assets/textures/atelier/plaster.png")
const INK=Color("3b281e")
const RED=Color("893e31")
var kind:String
var key:String
var back:bool
var distress:=0
var beat:=0
func stain(level:int,phase:float=0.)->void:
	var frame:=int(phase*10.) if level>=4 else 0
	if distress==level and frame==beat: return
	beat=frame
	distress=level
	queue_redraw()
	(get_viewport() as SubViewport).render_target_update_mode=SubViewport.UPDATE_ONCE

func _notification(what:int)->void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
		queue_redraw()
		(get_viewport() as SubViewport).render_target_update_mode=SubViewport.UPDATE_ONCE

func line(text:String,y:float,points:int=37,color:Color=INK)->void:
	if distress>=2:
		if text=="17 / IX": text="31 / II"
		elif text=="19 / IX": text="17 / IX"
		elif text=="III     IV     VI": text="VI     IV     III"
		elif text.is_valid_int(): text="0" if kind=="book" else "17"
		if distress>=3:
			if kind=="book" and y in [279.,330.]: y=609.-y
			elif kind!="book" and y in [279.,618.]: y=897.-y
	if distress>=4: y+=9.*sin(beat*.21+y*.023)
	draw_set_transform_matrix(Transform2D(Vector2(1,-.025),Vector2(-.17,1),Vector2(0,y)))
	draw_string(FONT,Vector2(45,0),tr(text),HORIZONTAL_ALIGNMENT_CENTER,510,points,color)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw()->void:
	draw_rect(Rect2(0,0,600,840),Color("edd19e"))
	draw_texture_rect(PAPER,Rect2(0,0,600,840),false,Color(.83,.72,.51,.46))
	# A translucent ink bloom and a folded, shadowed outer corner.
	var edge:=0. if back else 600.
	var side:=1. if back else -1.
	for i in 22:
		var spot:=Vector2(edge+side*(72.+sin(i*1.51)*32.),701.+cos(i*2.4)*24.)
		draw_circle(spot,1.+i%5,Color(.24,.09,.02,.18))
	draw_circle(Vector2(edge+side*71.,701.),9.,Color(.18,.07,.03,.54))
	draw_colored_polygon(PackedVector2Array([Vector2(edge,0),Vector2(edge+side*79.,0),Vector2(edge,84.)]),Color("b2915e"))
	draw_colored_polygon(PackedVector2Array([Vector2(edge+side*73.,5),Vector2(edge+side*72.,76),Vector2(edge+side*5.,77)]),Color("f7dea3"))
	for i in 28:
		var x:=600-i if back else i
		draw_line(Vector2(x,0),Vector2(x,840),Color(.2,.09,.03,(28-i)*.016),2.)
	draw_rect(Rect2(29,37,542,765),Color("966942"),false,1.5)
	for i in 11:
		var y:=189+i*49
		draw_line(Vector2(56,y),Vector2(544,y),Color("9669428c"),1.3)
	var margin:=493 if back else 107
	draw_line(Vector2(margin,118),Vector2(margin,695),Color("983a3277"),2.)
	if distress>0:
		for i in 31:
			var p:=Vector2(edge+side*(62.+i*4.),685.+22.*sin(i*.61+beat*.11))
			draw_circle(p,(32-i)*distress*.43,Color(.09,.014,.021,.19))
		if distress>=3: line("D57_line_"+kind,506 if kind=="book" else 542,31,RED)
	if kind=="book":
		var stanza:=("poem_back" if back else "poem_front")+key
		line("•    •    •",126,34,RED)
		line(stanza+"_1",279,35)
		line(stanza+"_2",330,35)
		line("А. В." if back else "•",576,37,RED)
		line(str((43 if key=="page" else 45)+int(back)),766,32)
		return
	if kind=="notes":
		line("page_margin" if back else "page_notes_"+key,121,39)
		line("sleep_1" if back else "sleep_2",279,35)
		line("III     IV     VI",426,36)
		draw_line(Vector2(354,423),Vector2(401,412),RED,3.)
		line("V",475,34,RED)
		line("sleep_3" if key=="page" else "sleep_4",618,34)
		line(str((43 if key=="page" else 45)+int(back)),766,32)
		return
	line("page_margin" if back else "page_"+kind+"_"+key,121,39)
	line("А. В.    •    IX" if back else ("page_time" if key=="page" else "page_fix"),279)
	line("19 / IX" if back else "17 / IX",425,41)
	draw_line(Vector2(220,420),Vector2(370,397),RED,3.)
	line("17 / IX" if back else "19 / IX",479,36,RED)
	line("page_fix" if back else "page_margin",618,31)
	line(str((43 if key=="page" else 45)+int(back)),766,32)
