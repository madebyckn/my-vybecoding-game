extends "res://scripts/core/apartment_atmosphere.gd"
## F6. Uses a separate test save and never writes the player's checkpoints.
const ACTIONS:={
	"watch":["lid","crown"], "locket":["lid"], "box":["lid","ring","floor"],
	"matches":["tray"], "ledger":["page","leaf"], "notes":["cover","page","leaf"],
	"book":["cover","page","leaf"], "letter":["fold"], "recipe":["fold"],
	"drug":["cap"], "scent":["cap"], "pen":["cap"], "razor":["blade"],
	"ink":["cap"], "wine":["cap"], "clock":["crown"]
}
var failures:=0
var clicks:=0
var story:OfficeStory
var view:InspectionView

func check(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		push_error(label)

func wait_time(seconds:float)->void:
	await get_tree().create_timer(seconds).timeout

func shift(down:bool)->void:
	var event:=InputEventKey.new()
	event.keycode=KEY_SHIFT
	event.pressed=down
	get_viewport().push_input(event,true)

func click(point:Vector2,down:bool)->void:
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=view.surface.get_global_transform()*point
	event.pressed=down
	get_viewport().push_input(event,true)

func locate(key:String)->Vector2:
	var node:Node3D=view.prop.joints[key]
	var cam:=view.viewport.get_camera_3d()
	var points:Array[Vector3]=[node.global_position]
	for child in node.get_children():
		if child is MeshInstance3D and not child is Label3D:
			points.append(child.to_global(child.get_aabb().get_center()))
			points.append(child.global_position)
			if child.mesh is TorusMesh: points.append(child.to_global(Vector3.RIGHT*child.mesh.outer_radius*.92))
	for p in points:
		var screen:=cam.unproject_position(p)*view.surface.size/Vector2(view.viewport.size)
		if view.hover(screen)==key: return screen
	return Vector2.INF

func operate(key:String,opening:bool)->void:
	shift(true)
	var pos:=locate(key)
	var id:=view.prop.kind
	check(pos!=Vector2.INF,"Hit "+id+"/"+key+" "+str(opening))
	if pos==Vector2.INF:
		view.prop.activate(key)
	else:
		click(pos,true)
		if opening and key in ["cap","tray","crown"]:
			var motion:=InputEventMouseMotion.new()
			var axis:=Vector2.RIGHT if key=="crown" else (Vector2.DOWN if key=="tray" else Vector2.UP)
			motion.position=view.surface.get_global_transform()*(pos+axis*94.)
			get_viewport().push_input(motion,true)
			check(view.dragging and view.prop.amounts[key]>.5,"Drag "+id)
		click(pos,false)
		clicks+=1
	if pos!=Vector2.INF:
		click(pos,true)
		click(pos,false)
	check(view.prop.moving==key,"Rapid input "+id+key)
	shift(false)
	await wait_time(.12)
	if key=="page" and opening and id=="ledger":
		await wait_time(.1)
		await shot("turn")
	view.turn(Vector2(4,2))
	await wait_time(.65)
	check(view.prop.amounts[key]==float(opening),"Limit "+id+key)

func shot(id:String)->void:
	var folder:=OS.get_environment("STEP55_SHOTS")
	if folder.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder+"/"+id+".png")

func _ready()->void:
	super._ready()
	await get_tree().physics_frame
	story=$OfficeStory
	$SanityController.manager.next=INF
	var locale:=TranslationServer.get_locale()
	var all:Dictionary={}
	for item in story.items: all[item.target_id]=item
	var stage:=0
	for id:String in ACTIONS:
		print("Testing ",id)
		$SanityController.select_stage(stage%6)
		stage+=1
		var item:OfficeClue=all[id] if id in all else get_node(id)
		var original:=item.global_transform
		story._inspect(null,item)
		view=story.view
		await wait_time(.44)
		if id in ["watch","clock"]: view.pivot.rotation.y=PI
		if id=="matches":
			check(view.prop.joints.tray.find_children("Match*","Node3D",false,false).size()==3,"Three remaining matches")
		if id=="watch":
			var train:=view.prop.gears
			check(train.size()==3,"Gear train")
			var rest:Array[float]=[]
			for gear in train: rest.append(gear.rotation.z)
			view.prop.pose(.04,"crown")
			for i in 2:
				var first:float=(train[i].rotation.z-rest[i])*[30,18][i]
				var second:float=(train[i+1].rotation.z-rest[i+1])*[18,12][i]
				check(absf(first+second)<.001,"Opposed pitch velocities")
			view.prop.pose(0.,"crown")
		for lang:String in ["en","ru"]:
			TranslationServer.set_locale(lang)
			for key:String in ACTIONS[id]:
				for suffix:String in ["","_back"]:
					var text:="part_"+key+suffix
					check(tr(text)!=text,"Translation "+text)
		for key:String in ACTIONS[id]:
			await operate(key,true)
			if key=="page" or key=="ring": await shot(id+key)
		await shot(id)
		var back:Array=ACTIONS[id].duplicate()
		back.reverse()
		for key:String in back: await operate(key,false)
		# Repeat the entire sequence, including the hidden compartment.
		var saved:=story.serialize()
		for sequence:Array in [ACTIONS[id],back]:
			for key:String in sequence:
				check(view.prop.available(key),"Repeat "+id+"/"+key)
				view.prop.activate(key)
				await wait_time(.77)
		check(story.serialize()==saved,"No duplicate rewards "+id)
		var first:String=ACTIONS[id][0]
		view.prop.activate(first)
		await wait_time(.1)
		story._close()
		await get_tree().process_frame
		check(item.model.visible and item.global_transform==original and not GameState.is_player_input_locked,"Return "+id)
		story._inspect(null,item)
		view=story.view
		check(view.prop.amounts[first]==0.,"Fresh pose "+id)
		if id in OfficeStory.DISCOVERY: check(view.discovery.text=="detail_"+id,"Recall "+id)
		story._close()
		await get_tree().process_frame
	var data:=story.serialize()
	check(story.details.size()==6,"Unique discoveries")
	var slot:="user://step55_regression.json"
	check(OfficeStory.Slots.save_slot(slot,story),"Save")
	var legacy:=data.duplicate(true)
	legacy.erase("details")
	story.deserialize(legacy)
	check(story.details.is_empty(),"Legacy save")
	check(OfficeStory.Slots.load_slot(slot,story) and story.serialize()==data,"Round trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	TranslationServer.set_locale(locale)
	await wait_time(.5)
	print("STEP 5.5 PASS" if failures==0 else "STEP 5.5 FAIL"," clicks ",clicks," failures ",failures)
	await preload("res://scripts/core/audio_test_cleanup.gd").drain(self)
	get_tree().quit(failures)
