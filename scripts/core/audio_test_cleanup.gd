extends RefCounted

# Accelerated tests can quit before the mixer releases the final Ogg playbacks.
static func drain(home: Node) -> void:
	home.set_process(false)
	if home.has_node("HouseAudio"):
		home.get_node("HouseAudio").set_process(false)
	for type in ["AudioStreamPlayer3D", "AudioStreamPlayer"]:
		for player in home.find_children("*", type, true, false):
			player.call("stop")
	var deadline := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < deadline:
		await home.get_tree().process_frame
