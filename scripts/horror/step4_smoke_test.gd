extends "res://scripts/core/apartment_atmosphere.gd"
## Run this separate test scene with F6 or --headless. No preferences or saves are written.
var failures: int = 0


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)


func _ready() -> void:
	super._ready()
	var logic: SanityController = $SanityController
	var events: RealityEventManager = logic.manager
	logic.gradual = false
	events.automatic = false
	$Player.set_physics_process(false)
	$Player.set_process_unhandled_input(false)
	await get_tree().physics_frame
	var clean: Environment = $Twilight.environment
	var seat: Transform3D = $Armchair849.transform
	var drawer: HouseholdControl = $Desk846/EastDrawer
	var closed: Transform3D = drawer.transform
	var cam: Camera3D = logic.state.camera
	for n: int in 101:
		GameState.sanity = n
		var expected: int = 5 - n / 20
		_check(GameState.apartment_stage == expected, "Boundary at %d" % n)
	for cycle: int in 3:
		for stage: int in 6:
			logic.select_stage(stage)
		logic.restore()
		_check($Twilight.environment == clean and $Slab3.material_overlay == null, "Clean materials")
	logic.select_stage(5)
	var chair: RealityEvent = events.events[0]
	cam.look_at($Armchair849.global_position + Vector3.UP * .7)
	_check(not events.trigger(chair), "Chair moved in sight")
	cam.look_at(Vector3(-3.,1.6,0.))
	_check(events.trigger(chair), "Chair did not move out of sight")
	events.end(chair.id)
	_check(not events.trigger(chair), "Cooldown ignored")
	$BedsideLamp.set_active(false, true)
	for event: RealityEvent in events.events:
		_check(events.trigger(event, true), "Failed event " + event.id)
		_check(not events.trigger(event, true), "Repeated event " + event.id)
	await get_tree().create_timer(.75).timeout
	var data: Dictionary = JSON.parse_string(JSON.stringify(logic.serialize()))
	events.reset_temporary()
	_check(drawer.active and not $GrandfatherClock862.stopped and $Edge1376.visible, "Temporary reset")
	logic.restore()
	_check($Armchair849.transform == seat and drawer.transform.is_equal_approx(closed), "Transform drift")
	logic.deserialize(data)
	_check(drawer.active and events.active.size() == 5, "Story round trip")
	logic.restore()
	events.automatic = true
	events.tick(400.)
	_check(GameState.sanity == 100. and events.active.is_empty(), "Unexpected event in normal reality")
	print("STEP 4 PASS" if failures == 0 else "STEP 4 FAIL")
	get_tree().quit(failures)
