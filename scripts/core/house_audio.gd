extends Node
## One instance per apartment. Effects follow their source, music stays in stereo.
const Flat = preload("res://scripts/core/flat_audio.gd")
const BASE = "res://assets/audio/house/"
const FLOORS = {
	"oak": [preload(BASE+"oak0.ogg"), preload(BASE+"oak1.ogg"), preload(BASE+"oak2.ogg"), preload(BASE+"oak3.ogg")],
	"felt": [preload(BASE+"felt0.ogg"), preload(BASE+"felt1.ogg"), preload(BASE+"felt2.ogg"), preload(BASE+"felt3.ogg")],
	"tile": [preload(BASE+"tile0.ogg"), preload(BASE+"tile1.ogg"), preload(BASE+"tile2.ogg"), preload(BASE+"tile3.ogg")],
}
const EVENTS = [preload(BASE+"draft.ogg"), preload(BASE+"carriage.ogg"),
	preload(BASE+"neighbours.ogg"), preload(BASE+"thunder.ogg")]
var rng := RandomNumberGenerator.new()
var rugs: Array[MeshInstance3D] = []
var panes: Array[Node3D] = []
var music := AudioStreamPlayer.new()
var distant := AudioStreamPlayer3D.new()
var player: FirstPersonPlayer
var previous := -1
var steps := 0
var next_event := 10.0
var last_event := -1
var next_breath := 6.0
var board_delay := 0.0
var effort := 0.0


func _ready() -> void:
	name = "HouseAudio"
	var home := get_parent()
	player = home.get_node("Player")
	player.footstep_triggered.connect(_step)
	for child in home.get_children():
		if child.name.begins_with("TiledStove"):
			var fire := Flat.source(child, preload(BASE+"embers.ogg"), -11., 5.5)
			fire.position.y = .65
			fire.bus = &"Ambience"
			fire.play(rng.randf_range(0., fire.stream.get_length()))
		elif child.name.begins_with("Rain") and child is MeshInstance3D:
			panes.append(child)
	for mesh in home.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh is PlaneMesh and mesh.mesh.material == preload("res://scenes/apartment/materials/07_rug_vintage.tres"):
			rugs.append(mesh)
	add_child(distant)
	distant.bus = &"Ambience"
	distant.unit_size = 4.
	distant.max_distance = 24.
	add_child(music)
	music.bus = &"Music"
	music.stream = preload(BASE+"nocturne.ogg")
	music.volume_db = -55.
	music.play()


func surface(at: Vector3) -> String:
	for rug in rugs:
		if not rug.is_visible_in_tree(): continue
		var p := rug.to_local(at)
		var half: Vector2 = rug.mesh.size * .5
		if absf(p.x) <= half.x and absf(p.z) <= half.y: return "felt"
	var tile: CSGBox3D = get_parent().get_node("Slab7")
	var q := tile.to_local(at)
	return "tile" if absf(q.x) <= tile.size.x*.5 and absf(q.z) <= tile.size.z*.5 else "oak"


func _step() -> void:
	var floor_type := surface(player.global_position)
	previous = (previous + rng.randi_range(1, 3)) % 4
	var fast := player.velocity.length() > player.walk_speed + .25
	steps += 1
	Flat.play(player, FLOORS[floor_type][previous], (-13. if floor_type=="felt" else -9.) + (2. if fast else 0.), rng.randf_range(.94,1.06))
	if steps % 2 == 0:
		Flat.play(player, preload(BASE+"cloth.ogg"), -23., 1.12 if fast else .94)
	if floor_type == "oak" and board_delay <= 0. and rng.randf() < .2:
		board_delay = 5.
		var board := Flat.source(get_parent(), preload(BASE+"board.ogg"), -15., 6.)
		board.global_position = player.global_position
		board.finished.connect(board.queue_free)
		board.play()


func _outside(index: int) -> void:
	last_event = index
	var window := panes[rng.randi_range(0, panes.size()-1)]
	distant.global_position = get_parent().get_node("FrontDoor").global_position + Vector3.UP if index==2 else window.global_position
	distant.stream = EVENTS[index]
	distant.volume_db = [-18.,-15.,-14.,-15.][index]
	distant.max_db = distant.volume_db + 1.
	distant.pitch_scale = rng.randf_range(.92,1.04)
	distant.play()
	if index == 1:
		var travel := Vector3.RIGHT * (6. if rng.randf() < .5 else -6.)
		distant.global_position -= travel*.5
		create_tween().tween_property(distant,"global_position",distant.global_position+travel,distant.stream.get_length()/distant.pitch_scale)


func _process(delta: float) -> void:
	music.volume_db = move_toward(music.volume_db, -33. if GameState.is_in_dialogue else -24., delta*10.)
	board_delay -= delta
	if GameState.is_player_input_locked or GameState.is_in_dialogue: return
	effort = move_toward(effort, 1. if player.velocity.length()>player.walk_speed+.25 else 0., delta*.29)
	next_breath -= delta
	if next_breath <= 0.:
		Flat.play(player, preload(BASE+"breath.ogg"), -24.+effort*7., .87+effort*.26)
		next_breath = rng.randf_range(6.,9.)-effort*3.
	next_event -= delta
	if next_event <= 0. and not distant.playing:
		_outside((last_event+rng.randi_range(1,EVENTS.size()-1))%EVENTS.size())
		next_event = rng.randf_range(22.,43.)
