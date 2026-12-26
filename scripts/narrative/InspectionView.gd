class_name InspectionView
extends PaperUI
const Foley = preload("res://scripts/narrative/PropAudio.gd")
var viewport:=SubViewport.new()
var pivot:=Node3D.new()
var prop:=preload("res://scripts/narrative/InspectionMechanism.gd").new()
var pointer:=false
var pressed:=""
var start_point:=Vector2.ZERO
var dragging:=false
var hint:Label
var discovery:Label
var last_point:=Vector2.INF
var zoom:=1.
var progress:=0.
var caption: Label
var shade:=ColorRect.new()
var target: OfficeClue
var revealed:=false
var shift:=Color.WHITE
var entrance: Tween
var dial:=Control.new()
var surface:=TextureRect.new()
var controls: Label
var title: Label

func _outlined(label: Label) -> void:
	label.add_theme_color_override("font_outline_color",Color("140e0bd9"))
	label.add_theme_constant_override("outline_size",5)
	label.add_theme_color_override("font_shadow_color",Color("120d09cc"))
	label.add_theme_constant_override("shadow_offset_y",2)

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/inspection.gdshader")
	shade.material=mat
	# Refresh the screen texture after perception so blur keeps the styled world.
	var backdrop := BackBufferCopy.new()
	backdrop.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(backdrop)
	put(shade,Rect2(0,0,1280,720))
	viewport.size=Vector2i(1400,1180)
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.msaa_3d=Viewport.MSAA_4X
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var cam:=Camera3D.new()
	viewport.add_child(cam)
	cam.position.z=2.2
	cam.fov=32.
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("fef4dd")
	cam.environment.ambient_light_energy=.43
	viewport.add_child(pivot)
	for spec: Vector3 in [Vector3(-32,-32,1.03),Vector3(9,52,.42),Vector3(-21,144,1.21)]:
		var lamp:=DirectionalLight3D.new()
		viewport.add_child(lamp)
		lamp.rotation_degrees=Vector3(spec.x,spec.y,0)
		lamp.light_color=Color("ffd5a0") if spec.y>90 else (Color("ccdfff") if spec.y>0 else Color("fff0d9"))
		lamp.light_energy=spec.z
		lamp.light_angular_distance=5.
		lamp.light_specular=.65
	surface.texture=viewport.get_texture()
	surface.material=GameState.art.item
	surface.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	put(surface,Rect2(42,56,700,590))
	put(dial,Rect2(0,0,1280,720))
	dial.draw.connect(_draw_dial)
	controls=label_at("s5_rotate",Rect2(30,656,1220,46),18,IVORY,true)

func present(item: OfficeClue, known: bool) -> void:
	target=item
	Foley.play(self, Foley.contact(item.target_id), -13., 1.08)
	revealed=known
	progress=0.
	zoom=1.
	pivot.basis=Basis.IDENTITY
	prop.prepare(item.memory)
	pivot.add_child(prop)
	if item.supports_focus: prop.mark.visible=known
	else:
		dial.hide()
		controls.text="object_controls"
		pivot.rotation=Vector3(.16,-.21,0) if prop.upright else Vector3.ZERO
	var data:=item.memory.clue
	title=label_at(data.title,Rect2(782,215,450,102),34,GOLD)
	_outlined(title)
	caption=label_at(data.surface_description,Rect2(782,334,418,245),24)
	_outlined(caption)
	_outlined(controls)
	hint=label_at("",Rect2(42,608,700,48),19,GOLD,true)
	_outlined(hint)
	discovery=label_at("",Rect2(782,108,430,103),20,GOLD)
	_outlined(discovery)
	if not prop.joints.is_empty():
		controls.text="parts_focus" if item.supports_focus else "parts_controls"
		prop.operated.connect(_sound)
		prop.settled.connect(_settled_sound)
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	modulate.a=0.
	entrance=create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	entrance.tween_property(self,"modulate:a",1.,.25)
	if not GameState.reduce_distortion:
		entrance.tween_property(pivot,"position",Vector3.ZERO,.33).from(Vector3(0,-.25,-.85))
	update_focus(0.)

func turn(relative: Vector2) -> void:
	pivot.rotate(Vector3.UP,relative.x*.009)
	pivot.rotate(Vector3.RIGHT,relative.y*.009)
	pivot.orthonormalize()

func update_focus(amount: float) -> void:
	progress=amount
	shift=target.memory.tint
	var mat:=shade.material as ShaderMaterial
	mat.set_shader_parameter("tint",shift)
	mat.set_shader_parameter("focus",amount)
	mat.set_shader_parameter("echo_gain",0. if GameState.reduce_distortion else amount)
	if not target.supports_focus: return
	prop.mark.visible=revealed or progress>.24
	prop.mark.modulate.a=1. if revealed else smoothstep(.24,1.,progress)
	if revealed: caption.text=target.memory.text_key
	dial.queue_redraw()

func conversation(active: bool) -> void:
	if active: pointer_mode(false)
	hint.visible=not active
	discovery.visible=not active
	caption.visible=not active
	dial.visible=not active
	controls.visible=not active
	surface.pivot_offset=Vector2(350,295)
	title.visible=not active
	surface.scale=Vector2.ONE*(.82 if active else 1.)
	surface.position=Vector2(290,-30) if active else Vector2(42,56)

func _process(delta: float) -> void:
	if not target: return
	var fit:=minf(1.15, .99/prop.height)
	if target.target_id=="watch": fit=.78
	if not target.supports_focus: fit=minf(1.19/prop.bounds.size.length(),1.07/prop.bounds.size.y)
	if prop.kind=="razor": fit=prop.fit_limit
	fit=minf(fit,prop.fit_limit)
	prop.position=-prop.framing*prop.scale.x
	if pointer and pressed=="" and prop.moving=="":
		var point:=surface.get_local_mouse_position()
		if last_point!=point:
			last_point=point
			hover(point)
	var factor:=lerpf(prop.scale.x,fit*zoom,1.-exp(-15.*delta))
	prop.scale=Vector3.ONE*factor

func _draw_dial() -> void:
	dial.draw_line(Vector2(782,310),Vector2(1194,310),Color(GOLD,.55))
	var p:=Vector2(990,569)
	dial.draw_arc(p,14,0,TAU,48,Color(IVORY,.25),2.,true)
	dial.draw_arc(p,14,-PI/2.,TAU*progress-PI/2.,48,GOLD,3.,true)

func _sound(key:String,opening:bool)->void:
	Foley.play(self, Foley.motion(prop.kind,key,opening), -10., 1.04 if opening else .89)

func _settled_sound(key:String,opened:bool)->void:
	if key in ["lid","blade","floor","tray","cap","cover"]:
		var stop:=Foley.WOOD if key in ["floor","cover","tray"] or prop.kind=="box" else Foley.CLICK
		Foley.play(self, stop, -17. if opened else -12., .94 if opened else 1.12)

func pointer_mode(active:bool)->void:
	if prop.joints.is_empty() or active==pointer: return
	if dragging: prop.animate(pressed,prop.drag_start>.5)
	dragging=false
	pressed=""
	pointer=active
	prop.highlight("")
	last_point=Vector2.INF
	hint.text=_idle_hint() if active else ""
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if active else Input.MOUSE_MODE_CAPTURED
	if active: get_viewport().warp_mouse(surface.get_global_rect().get_center())

func _idle_hint()->String:
	if prop.kind in ["clock","watch"] and pivot.basis.z.z>0.: return "parts_reverse"
	if prop.kind=="box" and prop.amounts.lid==1.:
		if prop.amounts.floor>0.: return "parts_lower"
		if prop.amounts.ring==1.: return "parts_lining"
		return "parts_jewel"
	return "parts_pick"

func hover(point:Vector2)->String:
	var key:=""
	if Rect2(Vector2.ZERO,surface.size).has_point(point):
		key=prop.pick(viewport.get_camera_3d(),point*Vector2(viewport.size)/surface.size)
	prop.highlight(key)
	hint.text=_idle_hint() if key=="" else "part_"+key+("_back" if prop.amounts[key]>.5 else "")
	return key

func handle_parts(event:InputEvent)->bool:
	if event is InputEventKey and event.keycode==KEY_SHIFT:
		pointer_mode(event.pressed)
		return true
	if not pointer or not event is InputEventMouse: return false
	var point:Vector2=surface.get_global_transform().affine_inverse()*event.position
	if event is InputEventMouseMotion:
		if pressed!="" and pressed in ["tray","crown","cap"]:
			var delta:Vector2=point-start_point
			if delta.length()>6.: dragging=true
			if dragging:
				var axis:=Vector3.RIGHT if pressed=="crown" else Vector3.UP
				var screen_axis:=prop.global_basis*axis
				var direction:=Vector2(screen_axis.x,-screen_axis.y).normalized()
				if pressed=="tray": direction=-direction
				if pressed=="crown": direction=Vector2.RIGHT
				prop.pose(clampf(prop.drag_start+delta.dot(direction)/125.,0.,1.),pressed)
		return true
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			if pressed!="": return true
			pressed=hover(point)
			start_point=point
			if pressed!="": prop.drag_start=prop.amounts[pressed]
		else:
			if dragging: prop.animate(pressed,prop.amounts[pressed]>=.5)
			elif pressed!="" and point.distance_to(start_point)<7. and hover(point)==pressed:
				prop.activate(pressed)
			pressed=""
			dragging=false
			hint.text="parts_pick"
			last_point=Vector2.INF
		return true
	last_point=Vector2.INF
	return false
