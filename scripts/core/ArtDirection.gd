extends CanvasLayer
## One world pass shared with perception, and one material on the inspection quad.
## Values in the editor always describe the baseline, never the current stage.
const PATH := "user://storybook.cfg"
const RANGES := {
	"gain":[0.,1.,.01], "poster":[0.,1.,.01], "levels":[4.,96.,1.],
	"pixels":[0.,1.,.01], "block_size":[1.,10.,.1], "retro":[0.,1.,.01],
	"dither":[0.,1.,.01], "matrix_size":[4.,8.,4.], "grain":[0.,.6,.01],
	"contrast":[.6,1.4,.005], "saturation":[.4,1.6,.01],
	"warmth":[-1.,1.,.01], "sanity":[0.,1.,.01]
}
const EFFECTS := ["gain","poster","pixels","retro","dither","grain","contrast","saturation","warmth","sanity"]
const BOOK := [1.,.20,40.,.13,1.9,.25,.08,4.,.04,1.025,1.02,.025,1.]
const PRESETS := [
	BOOK,
	[.74,.12,48.,.08,1.6,.15,.05,8.,.03,1.,1.01,0.,.75],
	BOOK,
	[1.,.49,24.,.36,3.2,.42,.18,4.,.07,1.05,1.05,.06,1.],
	[1.,.78,13.,.62,5.5,.64,.36,8.,.15,1.10,.88,-.09,1.]
]
const STAGES := [0.,.025,.14,.34,.64,1.]
var baseline: Dictionary = {}
var enabled: Dictionary = {}
var preset := 2
var comparing := false
var intensity := 0.
var disturbed := false
var screen := ColorRect.new()
var world := ShaderMaterial.new()
var item := ShaderMaterial.new()
var state: Node

func _ready() -> void:
	state = get_parent()
	layer = -1
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world.shader = preload("res://shaders/perception.gdshader")
	item.shader = preload("res://shaders/inspection_surface.gdshader")
	screen.material = world
	if not load_settings():
		choose(2)

func choose(index: int) -> void:
	preset = index
	var keys := RANGES.keys()
	for i in keys.size():
		baseline[keys[i]] = PRESETS[index][i]
	for key: String in EFFECTS:
		enabled[key] = key != "gain" or index != 0
	refresh()

func _process(delta: float) -> void:
	var target: float = STAGES[state.apartment_stage] if enabled.sanity and not state.reduce_distortion else 0.
	if intensity != target:
		intensity = lerpf(intensity,target,1.-exp(-delta*3.4))
		if absf(target-intensity)<.0005:
			intensity = target
		refresh()

func set_disturbed(active: bool) -> void:
	if disturbed == active:
		return
	disturbed = active
	world.set_shader_parameter("disturbed",active)
	refresh()

func compare(held: bool) -> void:
	comparing = held
	refresh()

func refresh() -> void:
	var gain: float = baseline.gain if enabled.gain and not comparing else 0.
	screen.visible = disturbed or gain > 0.
	var loss: float = intensity * baseline.sanity
	var late := smoothstep(.14,1.,loss)
	var values := {
		"art_gain":gain,
		"poster":minf(1.,baseline.poster + .41*loss) if enabled.poster else 0.,
		"levels":round(maxf(4.,baseline.levels*(1.-.59*loss))),
		"pixels":minf(1.,baseline.pixels + .31*late) * gain if enabled.pixels else 0.,
		"block_size":baseline.block_size + 2.4*late,
		"retro":baseline.retro if enabled.retro else 0.,
		"dither":minf(1.,baseline.dither + .27*loss) if enabled.dither else 0.,
		"matrix_size":int(baseline.matrix_size),
		"grain":baseline.grain + .054*late if enabled.grain else 0.,
		"contrast":baseline.contrast if enabled.contrast else 1.,
		"saturation":baseline.saturation if enabled.saturation else 1.,
		"warmth":baseline.warmth if enabled.warmth else 0.
	}
	for key: String in values:
		world.set_shader_parameter(key,values[key])
		item.set_shader_parameter(key,values[key])

func save_settings(path: String = PATH) -> bool:
	var cfg := ConfigFile.new()
	for key: String in baseline:
		cfg.set_value("baseline",key,baseline[key])
	for key: String in enabled:
		cfg.set_value("enabled",key,enabled[key])
	cfg.set_value("style","preset",preset)
	return cfg.save(path) == OK

func load_settings(path: String = PATH) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	var data := {}
	var flags := {}
	for key: String in RANGES:
		var v: Variant = cfg.get_value("baseline",key,null)
		var bounds: Array = RANGES[key]
		if not (v is float or v is int) or not is_finite(v) or v < bounds[0] or v > bounds[1]:
			return false
		data[key] = snappedf(v,bounds[2])
	for key: String in EFFECTS:
		var flag: Variant = cfg.get_value("enabled",key,null)
		if not flag is bool:
			return false
		flags[key] = flag
	var index: Variant = cfg.get_value("style","preset",-1)
	if not index is int or index < -1 or index >= PRESETS.size():
		return false
	baseline = data
	enabled = flags
	preset = index
	refresh()
	return true
