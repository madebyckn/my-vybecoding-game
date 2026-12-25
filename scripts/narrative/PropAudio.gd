extends RefCounted

const BASE = "res://assets/audio/house/"
const CLICK = preload(BASE+"click.ogg")
const WOOD = preload(BASE+"wood.ogg")
const BRASS = preload(BASE+"brass.ogg")
const CLOTH = preload(BASE+"cloth.ogg")
const PAGE = preload("res://assets/audio/story/page.ogg")
const HINGE = preload(BASE+"hinge.ogg")


static func contact(id: String) -> AudioStream:
	match id:
		"watch","clock","locket","spec","key","fork","knife","razor","seal","pen": return BRASS
		"ink","scent","wine","drug","mirror": return preload(BASE+"glass.ogg")
		"cup","soap","bird": return preload(BASE+"porcelain.ogg")
		"card","recipe","photo","portrait","letter": return PAGE
		"gloves","umbrella","ledger","book","notes": return CLOTH
		"matches": return preload(BASE+"tray.ogg")
		_: return WOOD


static func motion(id: String, part: String, opening: bool) -> AudioStream:
	match part:
		"page","leaf","fold": return PAGE
		"crown": return preload(BASE+"windup.ogg")
		"cover": return CLOTH
		"tray": return preload(BASE+"tray.ogg")
		"blade": return preload(BASE+"blade.ogg")
		"lid": return HINGE if id=="box" else CLICK
		"floor": return preload("res://assets/audio/flat/drawer.ogg")
		"ring": return BRASS
		"cap":
			if id=="pen": return CLICK
			return preload(BASE+"cork.ogg") if opening else contact(id)
	return CLICK


# Only material sounds may enter SFX. The story folder also contains dialogue.
static func is_effect(clip: AudioStream) -> bool:
	if clip == null: return false
	return clip == PAGE or clip.resource_path.begins_with(BASE) or clip.resource_path.begins_with("res://assets/audio/flat/")


static func play(parent: Node, clip: AudioStream, db: float, pitch: float = 1.) -> void:
	if not is_effect(clip): return
	var sound := AudioStreamPlayer.new()
	sound.bus = &"SFX"
	sound.stream = clip
	sound.volume_db = db
	sound.pitch_scale = pitch * randf_range(.97,1.03)
	parent.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
