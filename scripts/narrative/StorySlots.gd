extends RefCounted
## Two independent checkpoints. Only plain JSON data crosses the disk boundary.
const MANUAL := "user://office_manual.json"
const AUTO := "user://office_auto.json"

static func save_slot(path: String, story: OfficeStory) -> bool:
	var state: SanityController = story.get_parent().get_node("SanityController")
	var data := {"version":1, "story":story.serialize(), "reality":state.serialize(),
		"suspicion":GameState.suspicion}
	if story.has_node("Arrival"): data.arrival=story.get_node("Arrival").snapshot()
	var temp := path + ".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	if not ok or read_slot(temp).is_empty(): return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK

static func _strings(value: Variant) -> bool:
	if not value is Array: return false
	for item: Variant in value:
		if not item is String: return false
	return true

static func read_slot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("version")!=1: return {}
	if not data.get("story") is Dictionary or not data.get("reality") is Dictionary: return {}
	for key in ["found","memories","notes","history"]:
		if not _strings(data.story.get(key)): return {}
	if not _strings(data.story.get("details",[])): return {}
	if not _strings(data.reality.get("changes")): return {}
	for key in ["sanity","patients","blood"]:
		if typeof(data.reality.get(key))!=TYPE_FLOAT: return {}
	if typeof(data.get("suspicion"))!=TYPE_FLOAT: return {}
	return data

static func load_slot(path: String, story: OfficeStory) -> bool:
	if story.modal: return false
	var data := read_slot(path)
	if data.is_empty(): return false
	var state: SanityController = story.get_parent().get_node("SanityController")
	state.deserialize(data.reality)
	story.deserialize(data.story)
	GameState.suspicion=data.suspicion
	if story.has_node("Arrival"): story.get_node("Arrival").restore(data.get("arrival",{}))
	return true
