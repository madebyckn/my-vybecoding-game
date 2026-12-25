class_name PaperUI
extends Control
const FONT:=preload("res://assets/fonts/Serif.ttf")
const IVORY:=Color("f4e7cc")
const GOLD:=Color("dfb976")
const INK:=Color("43291c")

func put(item: Control, rect: Rect2) -> void:
	add_child(item)
	item.position=rect.position
	item.size=rect.size
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE

func label_at(text: String, rect: Rect2, points: int=22, color: Color=IVORY, center: bool=false) -> Label:
	var l:=Label.new()
	l.text=text
	l.add_theme_font_override("font",FONT)
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if center: l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	put(l,rect)
	return l

func button_at(text: String, rect: Rect2, callback: Callable, paper: bool=false) -> Button:
	var b:=Button.new()
	b.text=text
	b.flat=true
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_color_override("font_color",INK if paper else IVORY)
	b.add_theme_color_override("font_hover_color",Color("922a18") if paper else GOLD)
	b.add_theme_color_override("font_pressed_color",GOLD)
	b.pressed.connect(callback)
	put(b,rect)
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	return b

func rule(x: float,y: float,w: float,color: Color=GOLD) -> void:
	draw_line(Vector2(x,y),Vector2(x+w,y),Color(color,.58),1.)
	var p:=Vector2(x+w*.5,y)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-6,0),p+Vector2(0,4),p+Vector2(6,0),p-Vector2(0,4)]),color)

func foley(clip: AudioStream) -> void:
	var sound := AudioStreamPlayer.new()
	sound.bus = &"SFX"
	sound.stream = clip
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
