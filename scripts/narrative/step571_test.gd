extends "res://scripts/core/apartment_atmosphere.gd"
## Run with F6. Only write screenshots when SHOT57 points at a test directory.
var failures:=0
var cases:=0

func check(ok:bool,description:String)->void:
	if not ok:
		failures+=1
		push_error(description)

func capture(id:String)->void:
	var folder:=OS.get_environment("SHOT57")
	if folder=="" or DisplayServer.get_name()=="headless": return
	await get_tree().create_timer(.54).timeout
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(folder+"/"+id+".png")==OK,id)

func press(code:Key)->void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=true
	get_viewport().push_input(event,true)


## Exercises real non-preview inspections. Never invokes the apartment's save slots.
const Director=preload("res://scripts/horror/ObjectDistortions.gd")
var director:Director
var office:OfficeStory
var controller:SanityController
var mechanisms:=0
var triggers:=0

func _ready()->void:
	super._ready()
	await get_tree().physics_frame
	office=$OfficeStory
	director=office.distortions
	controller=$SanityController
	controller.manager.automatic=false
	controller.gradual=false
	director.rng.seed=571
	var old_low:=GameState.reduce_distortion
	GameState.reduce_distortion=false
	var original:=office.serialize()
	var sanity:=GameState.sanity
	var skip:CheckBox=director.panel.find_child("D571_delay",true,false)
	var always:CheckBox=director.panel.find_child("D571_force",true,false)
	director.panel.open_panel()
	for i in director.panel.category.item_count:
		if director.panel.category.get_item_text(i)=="D57_title": director.panel.category.select(i)
	director.panel.category.item_selected.emit(director.panel.category.selected)
	skip.button_pressed=true
	always.button_pressed=true
	check(director.no_delay and director.guaranteed,"Debug switches")
	press(KEY_F3)
	for s in range(1,6):
		controller.select_stage(s)
		office._inspect(null,director.objects.cup)
		director._process(4.)
		check(director.active!=null and director.cooldown.is_empty(),"Override "+str(s))
		office._close()
		await get_tree().process_frame
	skip.button_pressed=false
	always.button_pressed=false
	_sample_rates()
	controller.select_stage(5)
	for id:String in director.Effect.IDS:
		await inspect(id)
	controller.select_stage(0)
	office._inspect(null,director.objects.cup)
	director._process(5.)
	check(not director.active,"Stage zero")
	controller.select_stage(5)
	director._process(1.)
	check(director.active!=null,"Sanity fell")
	controller.select_stage(0)
	check(not director.active and director.trigger=="","Sanity restored")
	office._close()
	office.deserialize(original)
	GameState.sanity=sanity
	GameState.reduce_distortion=old_low
	print("STEP 5.7.1 PASS" if failures==0 else "STEP 5.7.1 FAIL"," automatic ",cases," triggers ",triggers," mechanisms ",mechanisms," failures ",failures)
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)

func _sample_rates()->void:
	controller.select_stage(0)
	office._inspect(null,director.objects.cup)
	for s in 6:
		director.stage=s
		var hits:=0
		for j in 4000:
			director.clear_effect()
			director._schedule()
			if director.trigger!="": hits+=1
		var ratio:=hits/4000.
		print("Stage ",s," ",ratio)
		check(absf(ratio-Director.CHANCE[s])<.035,"Probability "+str(s))
		check(director.cooldown.is_empty(),"No cooldown on roll")
		if s==0: continue
		director.guaranteed=true
		director._schedule()
		director._process(4.)
		var period:float=director.cooldown.cup-director.clock
		var bounds:Vector2=Director.DELAYS[s]
		check(period>=bounds.x and period<=bounds.y,"Cooldown "+str(s))
		director.clear_effect()
		director._schedule()
		if s<5: check(director.trigger=="","Cooldown blocked")
		director.clock+=bounds.y+.1
		director._schedule()
		check(director.trigger!="","Cooldown expired")
		director.cooldown.clear()
		director.guaranteed=false
	office._close()

func inspect(id:String)->void:
	var item:=director.objects[id]
	var original:=item.global_transform
	var overlay:=item.model.visible
	office._inspect(null,item)
	var v:=office.view
	var prop:=v.prop
	var counts:Dictionary={}
	for i in 1600:
		var key:=director.choose_trigger(id,not prop.joints.is_empty(),true)
		counts[key]=counts.get(key,0)+1
	var allowed:=["zoom","turn","return","wait","reopen"]
	if not prop.joints.is_empty(): allowed.append("part")
	if Director.OPEN.has(id): allowed.append("open")
	check(counts.size()==allowed.size(),"Eligible triggers "+id)
	for key:String in allowed:
		check(counts.get(key,0)>45,"Distribution "+id+" "+key)
		triggers+=1
	# Let the scene tick normally, with F3 closed and no input.
	await get_tree().create_timer(1.06).timeout
	check(not director.panel.visible and not director.manual and director.active!=null,"Idle activation "+id)
	if not director.active:
		office._close()
		return
	check(director.active.strength>.94 and director.active.stage==5,"Full effect "+id)
	await capture("auto_"+id)
	cases+=1
	var effect:=director.active
	var old_basis:=v.pivot.basis
	v.turn(Vector2(23.,-4.))
	check(v.pivot.basis!=old_basis,"Rotate "+id)
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_WHEEL_UP
	mouse.pressed=true
	get_viewport().push_input(mouse,true)
	check(v.zoom>1.,"Zoom "+id)
	if not prop.joints.is_empty():
		press(KEY_SHIFT)
		check(v.pointer,"Shift "+id)
		v.pointer_mode(false)
		var part:String=Director.OPEN[id][0] if Director.OPEN.has(id) else ("page" if id=="ledger" else prop.joints.keys()[0])
		prop.activate(part)
		await get_tree().create_timer(.85).timeout
		check(prop.amounts[part]==1. and director.active==effect,"Open "+id)
		prop.activate(part)
		await get_tree().create_timer(.85).timeout
		check(prop.amounts[part]==0. and director.active==effect,"Close "+id)
		mechanisms+=1
	var sound:=effect.sound
	office._close()
	check(not sound.playing and not director.active and not director.view,"Cleanup "+id)
	check(item.model.visible==overlay and item.global_transform==original and not item.inspecting,"World "+id)
	await get_tree().process_frame
	check(not is_instance_valid(v),"Freed "+id)
	office._inspect(null,item)
	director._process(3.2)
	check(director.active!=null,"Guaranteed reopen "+id)
	cases+=1
	office._close()
	await get_tree().process_frame
