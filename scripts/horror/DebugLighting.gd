extends RefCounted
## Temporary F3 layer. Events and physical switches still own light_energy.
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


func _init(home: Node3D) -> void:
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


func tick(delta: float) -> void:
	if sequence>=0.:
		sequence+=delta
		var count:=mini(int(sequence/INTERVAL),ROOMS.HALL43.size())
		for i: int in count: dark[ROOMS.HALL43[i][0]]=true
		if count==ROOMS.HALL43.size(): sequence=-1.
	if not pulse.is_empty():
		age+=delta
		if age>=duration: pulse.clear()
	if not enabled and pulse.is_empty() and dark.is_empty() and colors.is_empty() and borrowed.is_empty(): return
	var targets: Array[String]=[]
	if enabled: targets=selected()
	cycle=fmod(cycle+delta,duration+.45)
	var wave:=_wave(cycle)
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
		if id in targets: value=wave
		if dark.has(id): value=0.
		if id in pulse:
			value=_wave(age)
		# A switched-off lamp glows briefly instead of dimming further.
		if testing and (borrowed.has(id) or dark.has(id)): value=1.-value
		_level(id,value)


func _wave(seconds: float) -> float:
	var t:=clampf(seconds/duration,0.,1.)
	var envelope:=smoothstep(0.,.16,minf(t,1.-t))
	var ripple:=.65+.35*cos(seconds*TAU*frequency)
	return 1.-intensity*envelope*ripple


func _level(id: String, value: float) -> void:
	var source:=sources[id]
	if value>=1.:
		if not colors.has(id): return
		source.light_color=colors[id]
		colors.erase(id)
		if shades.has(id): shades[id].material_override=originals[id]
	else:
		if not colors.has(id): colors[id]=source.light_color
		source.light_color=colors[id].darkened(1.-sqrt(value))
		if shades.has(id):
			var original:=originals[id] as StandardMaterial3D
			if original==null: original=shades[id].mesh.surface_get_material(0) as StandardMaterial3D
			dimmed[id].emission_energy_multiplier=original.emission_energy_multiplier*value
			dimmed[id].albedo_color=original.albedo_color.darkened((1.-value)*.65)
			shades[id].material_override=dimmed[id]
	if id=="Pendant875" or id=="Pendant882":
		bulbs.set_shader_parameter("study_light" if id=="Pendant875" else "salon_light",value)
