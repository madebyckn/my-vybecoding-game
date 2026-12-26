extends "res://scripts/core/apartment_atmosphere.gd"
## F6 in a debug build. Never write to the actual visual preferences or save slots.
var failures := 0

func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		push_error(context)

func sample_patch() -> PackedByteArray:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	return image.get_region(Rect2i(24,24,64,64)).get_data()

func compare_pixels() -> void:
	# Constant patch behind the world pass isolates it from moving clocks and lights.
	var layer := CanvasLayer.new()
	layer.layer = -2
	add_child(layer)
	var patch := ColorRect.new()
	layer.add_child(patch)
	patch.size = Vector2(240,240)
	patch.color = Color("794f33")
	var raw := await sample_patch()
	GameState.art.choose(2)
	var styled := await sample_patch()
	check(raw != styled,"Visible baseline treatment")
	check(styled == await sample_patch(),"Stable grain and ordered pattern")
	GameState.art.compare(true)
	check(raw == await sample_patch(),"Exact original pixels")
	GameState.art.compare(false)
	check(styled == await sample_patch(),"Exact restored pixels")
	layer.queue_free()

func _ready() -> void:
	super()
	await get_tree().process_frame
	var panel: RealityDebugPanel = $OfficeStory.panel
	var art := GameState.art
	var editor := panel.art_editor
	var initial := art.baseline.duplicate()
	var flags := art.enabled.duplicate()
	var original := art.preset
	var reduced := GameState.reduce_distortion
	var stage := GameState.apartment_stage
	var logic: SanityController = $SanityController
	logic.gradual = false
	logic.manager.automatic = false
	logic.select_stage(0)
	GameState.reduce_distortion = false
	panel.open_panel()
	panel.category.select(panel.art_section)
	panel.category.item_selected.emit(panel.art_section)
	check(editor.is_visible_in_tree() and editor.knobs.size()==13,"F3 editor")
	check(panel.category.get_item_text(13)=="CAT13","Legacy clues category")
	for i in 5:
		editor.presets.item_selected.emit(i)
		check(art.preset == i and art.screen.visible == (i != 0),"Preset %d" % i)
	editor.find_child("RESET",true,false).pressed.emit()
	check(art.preset == 2 and art.baseline.levels == 40.,"Old Storybook")
	for key: String in editor.knobs:
		var knob: HSlider = editor.knobs[key]
		knob.value = knob.min_value
		check(is_equal_approx(art.baseline[key],knob.min_value),key+" min")
		knob.value = knob.max_value
		check(is_equal_approx(art.baseline[key],knob.max_value),key+" max")
		check(not editor.numbers[key].text.is_empty(),key+" number")
	for key: String in editor.toggles:
		editor.toggles[key].button_pressed = false
		check(not art.enabled[key],key+" off")
		editor.toggles[key].button_pressed = true
		check(art.enabled[key],key+" on")
	editor.toggles.grain.button_pressed = false
	editor.storage = "user://step613_%d.cfg" % Time.get_ticks_usec()
	editor.find_child("SAVE",true,false).pressed.emit()
	var saved := art.baseline.duplicate()
	editor.presets.item_selected.emit(0)
	editor.find_child("LOAD",true,false).pressed.emit()
	for key: String in saved:
		check(is_equal_approx(saved[key],art.baseline[key]),"Load "+key)
	check(not art.enabled.grain and art.preset == -1,"Custom profile")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(editor.storage))
	check(not art.load_settings(editor.storage),"Missing preferences")
	editor.find_child("RESET",true,false).pressed.emit()
	editor.compare_button.button_down.emit()
	check(not art.screen.visible and art.item.get_shader_parameter("art_gain")==0.,"Compare")
	editor.compare_button.button_up.emit()
	check(art.screen.visible and art.item.get_shader_parameter("art_gain")==1.,"Release")
	editor.compare_button.button_down.emit()
	panel.close_panel()
	check(not art.comparing,"Close during comparison")
	var manual := art.baseline.duplicate()
	var previous := 0.
	for level in range(1,6):
		logic.select_stage(level)
		art._process(.05)
		check(art.intensity > previous and art.intensity < art.STAGES[level],"Blend %d"%level)
		art._process(4.)
		previous = art.intensity
		check(art.baseline == manual and art.disturbed,"Separate baseline")
	art.compare(true)
	check(art.screen.visible and art.disturbed,"Keep perception during comparison")
	art.compare(false)
	editor.toggles.sanity.button_pressed = false
	art._process(4.)
	check(art.intensity == 0.,"Sanity off")
	editor.toggles.sanity.button_pressed = true
	art._process(4.)
	GameState.reduce_distortion = true
	art._process(4.)
	check(art.intensity == 0. and art.baseline == manual,"Accessibility")
	logic.select_stage(0)
	art.choose(0)
	check(not art.screen.visible,"Original restored")
	if DisplayServer.get_name() != "headless":
		await compare_pixels()
	if DisplayServer.get_name() != "headless" and get_window().mode == Window.MODE_WINDOWED:
		var start := get_window().size
		art.choose(2)
		for size: Vector2i in [Vector2i(960,540),Vector2i(1240,760),start]:
			get_window().size = size
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			check(art.screen.size.is_equal_approx(get_viewport().get_visible_rect().size),"Resize "+str(size))
	GameState.reduce_distortion = reduced
	logic.select_stage(stage)
	art.baseline = initial
	art.enabled = flags
	art.preset = original
	art.refresh()
	print("STEP 6.1.3 ", "PASS" if failures == 0 else "FAIL", " failures ", failures)
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)
