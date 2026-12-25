extends RefCounted
# Surface anchors in apartment space. Sizes are in metres.
const PLACES: Dictionary[String,Vector4]={
	"pen":Vector4(-4.313,.81,-5.44,.17),
	"ink":Vector4(-4.32,.81,-5.16,.084),
	"spec":Vector4(-3.55,.81,-5.51,.15),
	"key":Vector4(-2.49,.81,-4.79,.105),
	"fork":Vector4(-3.09,.823,-5.13,.15),
	"seal":Vector4(-2.41,.81,-5.45,.10),
	"locket":Vector4(-8.52,.715,-1.66,.071),
	"scent":Vector4(-8.51,.715,-1.99,.126),
	"comb":Vector4(-9.14,.715,-1.47,.151),
	"box":Vector4(-8.71,.715,-1.82,.151),
	"portrait":Vector4(-9.14,.715,-1.66,.125),
	"cup":Vector4(5.32,.815,3.55,.135),
	"matches":Vector4(5.31,.815,4.25,.084),
	"knife":Vector4(5.24,.815,3.91,.258),
	"wine":Vector4(6.48,.815,3.54,.263),
	"recipe":Vector4(5.547,.815,3.56,.121),
	"bird":Vector4(6.41,.745,-5.89,.163),
	"record":Vector4(5.494,.495,-3.653,.199),
	"candle":Vector4(4.815,.495,-4.303,.24),
	"book":Vector4(4.848,.495,-4.94,.205),
	"clock":Vector4(6.87,.745,-5.89,.156),
	"gloves":Vector4(-6.91,.855,3.52,.22),
	"card":Vector4(-6.48,.855,3.18,.106),
	"mirror":Vector4(-6.49,.855,4.54,.163),
	"umbrella":Vector4(-6.295,0,3.21,.92),
	"drug":Vector4(-2.36,.935,2.21,.135),
	"razor":Vector4(-2.177,.935,2.34,.231),
	"soap":Vector4(-2.714,.935,2.213,.154),
}

static func install(home: Node3D, inspect: Callable) -> void:
	for id: String in PLACES:
		var v:=PLACES[id]
		var data:=MemoryData.new()
		data.clue=ClueData.new()
		data.clue.id=id
		data.clue.title="item_"+id
		data.clue.surface_description="desc_"+id
		data.width=v.w
		data.desk_position=Vector3(v.x,v.y,v.z)
		data.angle=sin(float(id.hash()))*.14
		if id in ["knife","razor","gloves"]: data.angle+=PI/2
		var obj:=OfficeClue.new()
		obj.install(data)
		home.add_child(obj)
		obj.interacted.connect(inspect.bind(obj))
