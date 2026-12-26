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

func _ready()->void:
	super._ready()
	await get_tree().physics_frame
	var story:OfficeStory=$OfficeStory
	var d:=story.distortions
	var logic:SanityController=$SanityController
	logic.manager.automatic=false
	logic.gradual=false
	var prior:=GameState.reduce_distortion
	GameState.reduce_distortion=false
	var locale:=TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	var data:=story.serialize()
	var initial:=GameState.apartment_stage
	d.panel.open_panel()
	for i in d.panel.category.item_count:
		if d.panel.category.get_item_text(i)=="D57_title": d.panel.category.select(i)
	d.panel.category.item_selected.emit(d.panel.category.selected)
	var force:Button=d.panel.find_child("D57_force",true,false)
	check(force.is_visible_in_tree(),"F3 category")
	d.off.button_pressed=true
	await capture("menu")
	check(tr("D57_title")=="Искажения предметов","Russian")
	d.panel.find_child("D57_reset",true,false).pressed.emit()
	check(not d.manual and not story.modal and d.active==null,"F3 reset")
	force.pressed.emit()
	press(KEY_0)
	check(d.active==null and story.view.prop.amounts.lid==0.,"Zero preview")
	press(KEY_3)
	press(KEY_TAB)
	check(d.active.stage==3 and d.active.mode==1 and d.banner.text.contains("3"),"Live switching")
	d.variants.select(0)
	press(KEY_R)
	check(d.active!=null,"Repeat key")
	press(KEY_T)
	check(d.active.frozen,"Freeze key")
	press(KEY_T)
	press(KEY_X)
	check(d.active==null,"Reset key")
	press(KEY_ESCAPE)
	check(d.panel.visible and not story.modal,"Back to F3")
	d.panel.find_child("D57_repeat",true,false).pressed.emit()
	check(d.active!=null,"Panel repeat")
	press(KEY_F3)
	check(d.panel.visible and not story.modal,"F3 return")
	for i in d.selected.item_count:
		d.selected.select(i)
		d.selected.item_selected.emit(i)
		var id:String=d.Effect.IDS[i]
		var obj:OfficeClue=d.objects[id]
		var original:=obj.global_transform
		print("Testing ",id)
		for s in 6:
			d.levels.select(s)
			d.variants.select(0)
			force.pressed.emit()
			var v:=story.view
			check(d.manual and (d.active!=null)==(s>0),id+" stage "+str(s))
			cases+=1
			await get_tree().process_frame
			if s in [0,3,5]:
				await capture(id+str(s))
			if s>0:
				d.freeze.button_pressed=true
				var phase:=d.active.elapsed
				d._process(.2)
				check(d.active.elapsed==phase,"Freeze "+id)
				d.freeze.button_pressed=false
				d._process(.2)
				check(d.active.elapsed>phase,"Resume "+id)
				if s==5:
					if id=="box":
						v.prop.pose(1.,"ring")
						v.prop.pose(1.,"floor")
					await capture(id)
					if id=="watch":
						v.pivot.rotation.y=0.
						v.prop.pose(0.,"lid")
						await capture("dial")
				v.turn(Vector2(37,12))
				v.zoom=1.23
				var effect:=d.active
				d.reset_preview()
				for n in effect.transforms:
					check(n.position.is_equal_approx(effect.transforms[n].origin),"Position "+id)
					if n!=v.prop.fluid: check(n.transform.is_equal_approx(effect.transforms[n]),"Rest "+id)
				for n in effect.materials: check(n.material_override==effect.materials[n],"Material "+id)
				for n in effect.words: check(n.text==effect.words[n],"Text "+id)
				d.repeat()
				if not v.prop.joints.is_empty():
					var part:String=v.prop.joints.keys()[0]
					v.prop.activate(part)
					await get_tree().process_frame
			story._close()
			await get_tree().process_frame
			check(d.active==null and obj.model.visible and obj.global_transform==original,"Return "+id)
			check(story.serialize()==data and GameState.apartment_stage==initial,"Preview leaked "+id)
		for variant in [1,2]:
			d.variants.select(variant)
			force.pressed.emit()
			d._process(.5)
			check(d.active.mode==variant,"Selection "+id)
			if variant==2: check(not d.active.programs.is_empty(),"Ink "+id)
			story._close()
			await get_tree().process_frame
		GameState.reduce_distortion=true
		d.variants.select(0)
		force.pressed.emit()
		d._process(1.)
		check(d.active.low and d.active.strength<.3 and not d.active.sound.playing,"Reduced "+id)
		story._close()
		GameState.reduce_distortion=false
		await get_tree().process_frame
	TranslationServer.set_locale("en")
	check(tr("D57_title")=="Object distortions","English")
	check(tr("D57_"+d.Effect.IDS[0])=="Backwards movement","Effect translation")
	GameState.reduce_distortion=prior
	d.panel.close_panel()
	var slot:="user://step57_regression.json"
	check(OfficeStory.Slots.save_slot(slot,story),"Save")
	logic.select_stage(5)
	story._inspect(null,d.objects.cup)
	check(d.trigger=="","Disabled")
	story._close()
	d.off.button_pressed=false
	d.rng.seed=57
	for attempt in 12:
		d.clock+=45.
		story._inspect(null,d.objects.cup)
		story.view.zoom=1.6
		story.view.pivot.rotation.y=PI
		d._process(2.)
		story.view.pivot.rotation.y=0.
		d._process(.3)
		if d.active: break
		story._close()
		await get_tree().process_frame
	check(d.active!=null,"Automatic")
	if d.active:
		d._process(.9)
		check(d.active.strength>0.,"Automatic strength")
	logic.select_stage(0)
	check(d.active==null and d.trigger=="","Stage zero")
	story._close()
	for id:String in d.Effect.IDS:
		d.clock+=50.
		if d.objects[id].supports_focus: continue
		story._inspect(null,d.objects[id])
		d._process(3.)
		check(d.trigger=="" and d.active==null,"Normal "+id)
		story._close()
		await get_tree().process_frame
	check(OfficeStory.Slots.load_slot(slot,story) and story.serialize()==data,"Load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	TranslationServer.set_locale(locale)
	print("STEP 5.7 PASS" if failures==0 else "STEP 5.7 FAIL"," cases ",cases," failures ",failures)
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)
