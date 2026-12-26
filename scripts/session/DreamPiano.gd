extends Node3D
## Floor contact is resolved once, in local space. The rigid deck carries the
## capsule, while the lever pivots beneath it without imparting vertical velocity.
const BANK := {
	36: [preload("res://assets/audio/session/piano/36_5.ogg"),preload("res://assets/audio/session/piano/36_13.ogg")],
	39: [preload("res://assets/audio/session/piano/39_5.ogg"),preload("res://assets/audio/session/piano/39_13.ogg")],
	42: [preload("res://assets/audio/session/piano/42_5.ogg"),preload("res://assets/audio/session/piano/42_13.ogg")],
	45: [preload("res://assets/audio/session/piano/45_5.ogg"),preload("res://assets/audio/session/piano/45_13.ogg")],
	48: [preload("res://assets/audio/session/piano/48_5.ogg"),preload("res://assets/audio/session/piano/48_13.ogg")],
	51: [preload("res://assets/audio/session/piano/51_5.ogg"),preload("res://assets/audio/session/piano/51_13.ogg")],
	54: [preload("res://assets/audio/session/piano/54_5.ogg"),preload("res://assets/audio/session/piano/54_13.ogg")],
	57: [preload("res://assets/audio/session/piano/57_5.ogg"),preload("res://assets/audio/session/piano/57_13.ogg")],
	60: [preload("res://assets/audio/session/piano/60_5.ogg"),preload("res://assets/audio/session/piano/60_13.ogg")],
	63: [preload("res://assets/audio/session/piano/63_5.ogg"),preload("res://assets/audio/session/piano/63_13.ogg")],
	66: [preload("res://assets/audio/session/piano/66_5.ogg"),preload("res://assets/audio/session/piano/66_13.ogg")],
	69: [preload("res://assets/audio/session/piano/69_5.ogg"),preload("res://assets/audio/session/piano/69_13.ogg")],
	72: [preload("res://assets/audio/session/piano/72_5.ogg"),preload("res://assets/audio/session/piano/72_13.ogg")],
	75: [preload("res://assets/audio/session/piano/75_5.ogg"),preload("res://assets/audio/session/piano/75_13.ogg")],
	78: [preload("res://assets/audio/session/piano/78_5.ogg"),preload("res://assets/audio/session/piano/78_13.ogg")],
}
const NATURALS := [0,2,4,5,7,9,11]
const FIRST := 36
const WIDTH := 2.0/3.0
var levers: Array[Node3D] = []
var black: Array[bool] = []
var held := -1
var struck := 0
var action: Array[float] = []
var last: Array[float] = []
var voices: Array[AudioStreamPlayer3D] = []
var cursor := 0
var age := 0.
var pulse := 0.
var demo := -1
var demo_end := 0
var demo_time := 0.
var player: FirstPersonPlayer
var deck: StaticBody3D

static func key_mesh(sharp: bool) -> ArrayMesh:
	var half := Vector3(1.13,.074,.167) if sharp else Vector3(3.19,.103,.326)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Rounded corners and rolled front lip.
	var previous: Array[Vector3] = []
	for bevel: Vector2 in [Vector2(.026,-1),Vector2(0,-.82),Vector2(0,.78),Vector2(.008,.93),Vector2(.027,1)]:
		var ring: Array[Vector3] = []
		for i in 20:
			var a := PI*.5*(floori(i/5.)+float(i%5)/4.)
			var x := 1 if i<5 or i>=15 else -1
			var z := 1 if i<10 else -1
			var r := .054-bevel.x
			ring.append(Vector3(x*(half.x-.054)+r*cos(a),half.y*bevel.y,z*(half.z-.054)+r*sin(a)))
		for j in ring.size():
			var tri: Array[Vector3] = []
			if previous:
				tri = [previous[j-1],ring[j],ring[j-1],previous[j-1],previous[j],ring[j]]
			if bevel.y==1.:
				tri.append_array([Vector3.UP*half.y,ring[j-1],ring[j]])
			if bevel.y==-1.:
				tri.append_array([Vector3.DOWN*half.y,ring[j],ring[j-1]])
			for v in tri: tool.add_vertex(v)
		previous = ring
	tool.generate_normals()
	tool.index()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/dream_ivory.gdshader")
	mat.set_shader_parameter("ebony",sharp)
	tool.set_material(mat)
	return tool.commit()

func _ready() -> void:
	var meshes := [key_mesh(false),key_mesh(true)]
	for i in 24:
		for sharp in [false,true]:
			if sharp and (i%7 in [2,6] or i==23): continue
			var lever := Node3D.new()
			lever.name = "Midi%d" % (FIRST+levers.size())
			add_child(lever)
			lever.position = Vector3(3.19 if sharp else 7.4,.077 if sharp else -.103,4.-WIDTH*(i+(1. if sharp else .5)))
			var top := MeshInstance3D.new()
			top.mesh = meshes[int(sharp)]
			lever.add_child(top)
			top.position.x = -1.13 if sharp else -7.4
			levers.append(lever)
			black.append(sharp)
			action.append(0.)
			last.append(-1.)
	for i in 24:
		var source := AudioStreamPlayer3D.new()
		source.bus = "DreamPiano"
		source.unit_size = 4.
		source.max_distance = 39.
		add_child(source)
		voices.append(source)

func contact() -> int:
	if not player or not player.is_on_floor(): return -1
	var pos := to_local(player.global_position)
	if absf(pos.y)>.035 or absf(pos.x)>3.19 or pos.z<=-12. or pos.z>=4.: return -1
	var query := PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*.06,player.global_position-Vector3.UP*.08,1,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.get("collider")!=deck: return -1
	var f := (4.-pos.z)/WIDTH
	var i := clampi(floori(f),0,23)
	var note: int = floori(i/7.)*12+NATURALS[i%7]
	if pos.x>=.93:
		if f-i>.7495 and i%7 not in [2,6] and i!=23: return note+1
		if f-i<.2505 and i%7 not in [0,3]: return note-1
	return note

func voice(clip: AudioStream, where: Vector3, gain: float, pitch: float) -> void:
	var source := voices[cursor]
	cursor = (cursor+1)%voices.size()
	source.stream = clip
	source.position = where
	source.pitch_scale = pitch
	source.volume_db = gain
	source.play()

func strike(index: int, hard: bool, gain: float=0.) -> void:
	var midi := FIRST+index
	var sample := roundi(midi/3.)*3
	var pitch := pow(2.,(midi-sample+sin(midi*4.13)*.025)/12.)
	var pos := levers[index].position
	pos.x = 1.5 if black[index] else -.2
	voice(BANK[sample][int(hard)],pos,(-6. if hard else -12.)+gain,pitch)
	voice(preload("res://assets/audio/session/piano/action.ogg"),pos,-27.+gain,.94+.12*sin(index))
	if index%3==0: voice(preload("res://assets/audio/session/piano/body.ogg"),pos,-26.+gain,pow(2.,(midi%12-3)/12.))
	struck+=1
	pulse=1.

func update(delta: float, grounded: int, hard: bool) -> void:
	age+=delta
	pulse=move_toward(pulse,0.,delta*1.7)
	if demo>=0:
		demo_time-=delta
		if demo_time<=0.:
			demo+=1
			demo_time=.26
			if demo>=demo_end: demo=-1
		if demo>=0: grounded=demo
	if grounded!=held:
		held=grounded
		if held>=0 and age-last[held]>.15:
			strike(held,hard)
			last[held]=age
	for i in levers.size():
		if i!=held and action[i]==0.: continue
		var duration := (.105 if held==i else .29)*(1.+sin(i*5.)*.11)
		action[i]=move_toward(action[i],float(i==held),delta/duration)
		var weight := smoothstep(0.,1.,action[i])
		levers[i].rotation.z=weight*(.022 if black[i] else .00655)

func audition(start:int=0, end:int=41) -> void:
	demo=start
	demo_end=mini(end,levers.size())
	demo_time=.26
	held=-1
	last.fill(-1.)
