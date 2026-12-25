extends RefCounted
## Shared gameplay and F3 lamp modulation. Automatic pulses only dim lit lamps.
## The explicit F3 preview alone may temporarily borrow power from an unlit lamp.
## Each record is [light path, localized label, optional luminous mesh path].
const ROOMS := {
	"STUDY43": [
		["Pendant875","CHANDELIER43"],
		["Desk846/DeskGlow","DESK43","Desk846/EmeraldShade"]],
	"SALON43": [
		["Pendant882","CHANDELIER43"],
		["SalonGlow","TABLE43","SalonShade"],
		["FloorGlow","FLOOR43","FloorShade"]],
	"HALL43": [
		["Sconce974","LEFT43","Turned975"],
		["HallGlow","CENTRE43","HallBulb"],
		["Sconce977","RIGHT43","Turned978"]],
	"ENTRY43": [["ConsoleGlow","CONSOLE43","ConsoleShade"]],
	"BED43": [["Private1072","CEILING43"],["BedsideGlow","BEDSIDE43","BedsideShade"]],
	"BATH43": [["Pale1110","CEILING43"],["Light1528","LEFT43","Turned1527"],["Light1530","RIGHT43","Turned1529"]],
	"KITCHEN43": [["KitchenGlow","CEILING43","KitchenBulb"]]
}
const INTERVAL := .52
var frequency: float = 1.4
var intensity: float = .63
var duration: float = 1.5
var enabled: bool = false
var room: String = "STUDY43"
var lamp: int = 0
var sources: Dictionary[String,Light3D] = {}
var shades: Dictionary[String,MeshInstance3D] = {}
var originals: Dictionary[String,Material] = {}
var dimmed: Dictionary[String,StandardMaterial3D] = {}
var colors: Dictionary[String,Color] = {}
var nominal: Dictionary[String,float] = {}
var borrowed: Dictionary[String,bool] = {}
var dark: Dictionary[String,bool] = {}
var pulse: Array[String] = []
var cycle: float = 0.
var age: float = 0.
var sequence: float = -1.
var bulbs: ShaderMaterial
var rng:=RandomNumberGenerator.new()
var switches: Dictionary[String,HouseholdControl]={}
var auto_target: String
enum Pattern { CONTACT, DYING, OUTAGE, UNSTABLE }
const WAITS: Array[Vector2]=[Vector2.ZERO,Vector2(40,70),Vector2(25,40),Vector2(12,22),Vector2(7,15),Vector2(4,10)]
const DEPTHS: Array[Vector2]=[Vector2.ZERO,Vector2(.15,.25),Vector2(.25,.4),Vector2(.4,.65),Vector2(.6,.9),Vector2(.75,.98)]
var _contacts: Array[Vector2]=[]
var _delays: Dictionary[String,float]={}
var _preview: bool
var _sound:=AudioStreamPlayer3D.new()
var _test_steps: Array[Vector2]=[]
var player: CharacterBody3D
var current_room: String
var last_room: String
var last_lamp: String
var next_in: float=INF
var pattern: int
var _stage: int=-1
var _auto_lamps: Array[String]=[]
var _elapsed: float
var _length: float
var _energy: Dictionary[String,float]={}
var _applied: Dictionary[String,float]={}
var _revision: Dictionary[String,int]={}


func _init(home: Node3D) -> void:
	player=home.get_node("Player")
	_build_sound(home)
	for child: Node in home.find_children("*","",true,false):
		if child is HouseholdControl and child.kind==HouseholdControl.Kind.LIGHT:
			switches[String(home.get_path_to(child.get_node(child.lamp_path)))]=child
	bulbs=home.get_node("interior25").material_override
	for rows: Array in ROOMS.values():
		for row: Array in rows:
			var id: String=row[0]
			sources[id]=home.get_node(id)
			nominal[id]=sources[id].light_energy
			if row.size()==3:
				var shade: MeshInstance3D=home.get_node(row[2])
				shades[id]=shade
				originals[id]=shade.material_override
				dimmed[id]=shade.get_active_material(0).duplicate() as StandardMaterial3D


func selected() -> Array[String]:
	var ids: Array[String]=[]
	var rows: Array=ROOMS[room]
	for i: int in rows.size():
		if lamp==0 or lamp==i+1: ids.append(rows[i][0])
	return ids


func trigger(random_lamp: bool) -> void:
	pulse=selected()
	if random_lamp:
		var rows: Array=ROOMS[room]
		pulse=[rows[rng.randi_range(0,rows.size()-1)][0]]
	age=0.
	_test_steps.clear()
	tick(0.)


func blackout(all_rooms: bool) -> void:
	sequence=-1.
	pulse.clear()
	for key: String in ROOMS:
		if all_rooms or key==room:
			for row: Array in ROOMS[key]: dark[row[0]]=true
	tick(0.)


func corridor() -> void:
	pulse.clear()
	for row: Array in ROOMS.HALL43: dark.erase(row[0])
	sequence=0.
	tick(0.)


func restore() -> void:
	release_energy()
	_stop_auto()
	last_lamp=""
	_stage=-1
	enabled=false
	cycle=0.
	age=0.
	sequence=-1.
	dark.clear()
	pulse.clear()
	for id: String in borrowed.keys(): _release(id)
	for id: String in colors.keys(): _level(id,1.)


func _release(id: String) -> void:
	# Never overwrite an in-flight switch tween that took the light back.
	if is_equal_approx(sources[id].light_energy,nominal[id]):
		sources[id].light_energy=0.
	borrowed.erase(id)


func _eligible(id: String) -> bool:
	if dark.has(id) or borrowed.has(id) or sources[id].light_energy<=0.: return false
	if switches.has(id):
		var control:=switches[id]
		if not control.active or (control._tween and control._tween.is_running()): return false
	return sources[id].is_visible_in_tree()


# Apartment partitions in local metres. The locked pantry has no light of its own.
func _room_at(p: Vector3) -> String:
	if p.x < -7.4: return "BED43"
	if p.z < -1.2: return "STUDY43" if p.x<0. else "SALON43"
	if p.z < 1.2: return "HALL43"
	if p.x < -3.: return "ENTRY43"
	if p.x < 0.: return "BATH43"
	return "PANTRY43" if p.x<2.6 else "KITCHEN43"


func _schedule(stage: int) -> void:
	var span:=WAITS[stage]
	next_in=rng.randf_range(span.x,span.y) if stage>0 else INF


func _choose(camera: Camera3D) -> void:
	var best: float=-INF
	var lit: Array[String]=[]
	for row: Array in ROOMS.get(current_room,[]):
		var id: String=row[0]
		if not _eligible(id): continue
		lit.append(id)
		var point:=sources[id].global_position
		var distance:=point.distance_to(camera.global_position)
		var visible:=camera.is_position_in_frustum(point)
		if visible:
			var ray:=PhysicsRayQueryParameters3D.create(camera.global_position,point,3,[player.get_rid()])
			var hit:=camera.get_world_3d().direct_space_state.intersect_ray(ray)
			visible=hit.is_empty() or hit.position.distance_to(point)<.35
		# When looking down, prefer a strong light above the visible floor.
		var floor_point:=Vector3(point.x,.25,point.z)
		var score:=rng.randf()+minf(sources[id].light_energy,2.)/(1.+distance)
		if visible: score+=3.
		elif camera.is_position_in_frustum(floor_point): score+=1.4
		if score>best:
			best=score
			auto_target=id
			last_lamp=row[1]
	if lit.is_empty():
		next_in=1.
		return
	last_room=current_room
	_schedule(_stage)
	var cascade:=false
	if _stage>=4 and lit.size()>1 and rng.randf()<.32:
		cascade=current_room=="HALL43" and rng.randf()<.7
		if cascade and rng.randf()<.5: lit.reverse()
		_auto_lamps=lit
	else:
		_auto_lamps=[auto_target]
	_begin_fault(_stage,cascade)


func preview_fault() -> void:
	# Same contacts as gameplay, but independent of scheduler and sanity locks.
	enabled=false
	pulse.clear()
	_stop_auto()
	tick(0.)
	for id: String in selected():
		if _eligible(id): _auto_lamps.append(id)
	if _auto_lamps.is_empty(): return
	_preview=true
	auto_target=_auto_lamps[0]
	last_room=room
	last_lamp=ROOMS[room][lamp-1][1] if lamp>0 else "ALL_LAMPS43"
	_begin_fault(maxi(3,GameState.apartment_stage),false)
	tick(0.)


# Each entry holds an exclusive end time and a fixed energy fraction.
# Never interpolate between contacts. Limit bursts to three interruptions.
func _hold(seconds: float, gain: float) -> void:
	_length+=seconds
	_contacts.append(Vector2(_length,gain))


func _begin_fault(stage: int, cascade: bool) -> void:
	_elapsed=0.
	_length=0.
	_contacts.clear()
	_delays.clear()
	var bounds:=DEPTHS[stage]
	var low:=1.-rng.randf_range(bounds.x,bounds.y)
	pattern=rng.randi_range(Pattern.CONTACT,Pattern.UNSTABLE)
	if GameState.reduce_distortion:
		_hold(rng.randf_range(.6,1.2),1.-(1.-low)*.28)
		return
	if stage>=3 and (stage==5 or rng.randf()<(.35 if stage==3 else .7)):
		low=0.
	if cascade:
		for i: int in _auto_lamps.size(): _delays[_auto_lamps[i]]=i*.38
		pattern=Pattern.OUTAGE
	match pattern:
		Pattern.CONTACT:
			_hold(rng.randf_range(.13,.21),low)
			_hold(rng.randf_range(.4,.67),1.)
			_hold(rng.randf_range(.19,.32),low)
		Pattern.DYING:
			_hold(rng.randf_range(.17,.33),minf(1.,low+rng.randf_range(.06,.14)))
			_hold(rng.randf_range(.36,.64),lerpf(low,1.,rng.randf_range(.64,.83)))
			_hold(rng.randf_range(.61,1.02),low)
		Pattern.OUTAGE:
			_hold(rng.randf_range(1.,3. if low==0. else 1.55),low)
		Pattern.UNSTABLE:
			for i: int in (3 if stage>=3 else 2):
				if i>0: _hold(rng.randf_range(.4,.93),1.)
				_hold(rng.randf_range(.13,.41),low if i==0 else lerpf(low,1.,rng.randf_range(0.,.32)))
	if cascade: _length+=.38*(_auto_lamps.size()-1)
	_sound.global_position=sources[auto_target].global_position
	_sound.pitch_scale=rng.randf_range(.85,1.15)
	_sound.play()


func _fault_gain(id: String) -> float:
	var t:=_elapsed-float(_delays.get(id,0.))
	if t<0.: return 1.
	for contact: Vector2 in _contacts:
		if t<contact.x: return contact.y
	return 1.


func _stop_auto() -> void:
	_preview=false
	_auto_lamps.clear()
	auto_target=""
	_sound.stop()


func _automatic(delta: float, running: bool, camera: Camera3D) -> void:
	if camera:
		current_room=_room_at(player.get_parent_node_3d().to_local(camera.global_position))
	if _stage!=GameState.apartment_stage:
		_stage=GameState.apartment_stage
		if not _preview: _stop_auto()
		_schedule(_stage)
	if enabled or not pulse.is_empty() or sequence>=0. or (not _preview and (
			not running or not GameState.auto_flicker or _stage==0 or not dark.is_empty())):
		if not auto_target.is_empty(): _stop_auto()
		return
	if not _preview: next_in-=delta
	if not auto_target.is_empty():
		if GameState.reduce_distortion and (_contacts.size()>1 or _contacts[0].y<.72):
			_stop_auto()
			return
		_elapsed+=delta
		for id: String in _auto_lamps.duplicate():
			if not _eligible(id): _auto_lamps.erase(id)
		if _elapsed>=_length or _auto_lamps.is_empty(): _stop_auto()
	if next_in<=0. and auto_target.is_empty() and camera: _choose(camera)


# A short localized contact crack followed by a mains buzz. No audio asset required.
func _build_sound(home: Node3D) -> void:
	var sample:=AudioStreamWAV.new()
	sample.mix_rate=22050
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	var pcm:=PackedByteArray()
	pcm.resize(8820)
	var noise:=RandomNumberGenerator.new()
	for i: int in 4410:
		var t:=float(i)/sample.mix_rate
		var crack:=noise.randf_range(-1.,1.)*(exp(-t*170.)+.45*exp(-absf(t-.032)*260.))
		var buzz:=.19*sin(TAU*100.*t)+.09*sin(TAU*300.*t)
		pcm.encode_s16(i*2,int(22000.*(crack+buzz)*exp(-t*19.)))
	sample.data=pcm
	_sound.stream=sample
	_sound.bus=&"SFX"
	_sound.volume_db=-9.
	_sound.unit_size=2.
	_sound.max_distance=9.
	home.add_child(_sound)


# Remove the previous frame's gain before story events sample the light.
# A switch tween or immediate player action takes ownership immediately.
func release_energy() -> void:
	for id: String in _energy:
		var source:=sources[id]
		if switches.has(id):
			var control:=switches[id]
			# Off and blackout can both read zero. Respect the switch even
			# when set_active() bypassed the player interaction revision.
			if control.switch_revision!=_revision[id] or (not control.active and not borrowed.has(id)): continue
		if source.light_energy==_applied[id]: source.light_energy=_energy[id]
	_energy.clear()
	_applied.clear()
	_revision.clear()


func tick(delta: float, running: bool=false, camera: Camera3D=null) -> void:
	release_energy()
	_automatic(delta,running,camera)
	if sequence>=0.:
		sequence+=delta
		var count:=mini(int(sequence/INTERVAL),ROOMS.HALL43.size())
		for i: int in count: dark[ROOMS.HALL43[i][0]]=true
		if count==ROOMS.HALL43.size(): sequence=-1.
	if not pulse.is_empty():
		age+=delta
		if age>=duration: pulse.clear()
	if auto_target.is_empty() and not enabled and pulse.is_empty() and dark.is_empty() and colors.is_empty() and borrowed.is_empty(): return
	var targets: Array[String]=[]
	if enabled: targets=selected()
	cycle+=delta
	if cycle>=duration+1.:
		cycle=0.
		if pulse.is_empty(): _test_steps.clear()
	var wave:=_test_gain(cycle) if enabled else 1.
	for id: String in sources:
		var testing:=id in pulse or (id in targets and not dark.has(id))
		var source:=sources[id]
		if borrowed.has(id) and not is_equal_approx(source.light_energy,nominal[id]):
			borrowed.erase(id)
		if testing and source.light_energy==0.:
			borrowed[id]=true
			source.light_energy=nominal[id]
		if not testing and borrowed.has(id): _release(id)
		var value:=1.
		if id in _auto_lamps: value=_fault_gain(id)
		if id in targets: value=wave
		if dark.has(id): value=0.
		if id in pulse:
			value=_test_gain(age)
		# A switched-off lamp glows briefly instead of dimming further.
		if testing and (borrowed.has(id) or dark.has(id)): value=1.-value
		_level(id,value)


# Legacy F3 sliders control isolated, stepped test bursts.
func _test_gain(seconds: float) -> float:
	if seconds>=duration: return 1.
	if GameState.reduce_distortion: return 1.-intensity*.28
	if _test_steps.is_empty():
		var t:=0.
		for i: int in 3:
			t+=rng.randf_range(.64,.91)/frequency
			_test_steps.append(Vector2(t,rng.randf_range(.72,1.)))
			t+=maxf(.4,rng.randf_range(.58,1.16)/frequency)
			_test_steps.append(Vector2(t,0.))
	for step: Vector2 in _test_steps:
		if seconds<step.x: return 1.-step.y*intensity
	return 1.


func _level(id: String, value: float) -> void:
	var source:=sources[id]
	if value>=1.:
		if not colors.has(id): return
		source.light_color=colors[id]
		colors.erase(id)
		if shades.has(id): shades[id].material_override=originals[id]
	else:
		if not colors.has(id): colors[id]=source.light_color
		_energy[id]=source.light_energy
		if switches.has(id): _revision[id]=switches[id].switch_revision
		source.light_energy*=value
		_applied[id]=source.light_energy
		source.light_color=colors[id].lerp(Color(.78,.63,.48),.17*(1.-value)) if value>0. else Color.BLACK
		if shades.has(id):
			var original:=originals[id] as StandardMaterial3D
			if original==null: original=shades[id].mesh.surface_get_material(0) as StandardMaterial3D
			dimmed[id].emission_energy_multiplier=original.emission_energy_multiplier*value
			dimmed[id].albedo_color=original.albedo_color.darkened((1.-value)*.65)
			shades[id].material_override=dimmed[id]
	if id=="Pendant875" or id=="Pendant882":
		bulbs.set_shader_parameter("study_light" if id=="Pendant875" else "salon_light",value)
