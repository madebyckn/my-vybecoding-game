class_name OfficeClue
extends Interactable3D

var memory: MemoryData
var model: OfficeProp
var inspecting:=false

func install(data: MemoryData) -> void:
	memory=data
	target_id=data.clue.id
	name=target_id
	prompt_text="s5_inspect"
	focus_hold_duration=1.9
	supports_focus=not data.id.is_empty()
	collision_layer=2
	collision_mask=0
	model=OfficeProp.new()
	model.build(data)
	add_child(model)
	position=data.desk_position+Vector3.UP*model.depth*data.width*.5
	rotation.y=data.angle
	model.rotation.x=-PI*.5
	model.scale=Vector3.ONE*data.width
	var shape:=BoxShape3D.new()
	shape.size=Vector3(maxf(.12,data.width),.035+data.width*model.depth,maxf(.12,model.height*data.width))
	var hit:=CollisionShape3D.new()
	if not supports_focus:
		collision_layer=8
		var dims:=model.bounds.size*data.width
		if model.upright:
			model.rotation.x=0.
			position.y=data.desk_position.y+dims.y*.5
		else: dims=Vector3(dims.x,dims.z,dims.y)
		shape.size=dims.max(Vector3(.034,.019,.034))
	hit.shape=shape
	hit.position.y=.016 if supports_focus else 0.
	add_child(hit)

func set_focus_held(held: bool, delta: float, interactor: Node) -> void:
	if not inspecting: super(false,delta,interactor)

func concentrate(held: bool, delta: float, interactor: Node) -> float:
	if held: super.set_focus_held(true,delta,interactor)
	else:
		_progress=move_toward(_progress,0.,delta*2.8)
		focus_progress_changed.emit(_progress)
	return _progress
