extends Node3D
## Prebuilt, bounded, non-colliding biome landmarks and parallax layers.
const Geo=preload("res://game/geometry.gd")
const Course=preload("res://core/course_profile.gd")
const Biomes=preload("res://core/biome_progression.gd")
const POOL=12
const SPACING=32.0
var nodes:Array[Node3D]=[]
var meshes:Array[ArrayMesh]=[]

func material(color:String,emission:float=0) -> StandardMaterial3D:
	var result:=StandardMaterial3D.new()
	result.albedo_color=Color(color)
	result.roughness=.85
	result.emission_enabled=emission>0
	result.emission=Color(color)
	result.emission_energy_multiplier=emission
	return result

func configure() -> void:
	for biome in range(3):
		for variant in range(3):
			meshes.append(_landmark(biome,variant))
	for i in range(POOL):
		var node:=MeshInstance3D.new()
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		nodes.append(node)

func _landmark(biome:int,variant:int) -> ArrayMesh:
	var g=Geo.new()
	var stone:=material(["647f9c","426f66","765466"][biome],.07)
	var trim:=material(["b4885f","75998a","bb7965"][biome],.15)
	var dark:=material(["243e58","21423f","413549"][biome],.08)
	var glow:=material(["c6def5","80dcbf","ffb083"][biome],.31)
	if biome==0:
		# Stepped, pointed observatories lit by an oculus rather than flat art.
		for side in [-1.0,1.0]:
			var centre:=Vector3(side*1.98,0,0)
			var h:=7.4+variant*.8
			g.armor(centre+Vector3(0,h*.35,0),Vector3(2.33,h*.7,1.9),stone,.87)
			g.armor(centre+Vector3(0,h*.77,0),Vector3(2.65,.32,2.13),trim,.89)
			g.cylinder(centre+Vector3(0,h*.99,0),1.30,h*.44,dark,0.0,Vector3.ZERO,6)
			for j in range(3):
				g.box(centre+Vector3(0,1.3+j*1.38,1),Vector3(.23,.63,.04),glow)
			g.armor(centre+Vector3(0,.45,0),Vector3(2.66,.87,2.19),dark)
		g.armor(Vector3(0,-.15,0),Vector3(7.1,.55,3.85),dark,.87)
		g.box(Vector3(0,3.0,0),Vector3(3.26,.30,.85),stone)
		g.ring(Vector3(0,4.02,.12),.75,.063,trim,Vector3(PI/2,0,0))
		g.ring(Vector3(0,4.02,.15),.53,.021,glow,Vector3(PI/2,0,0))
	elif biome==1:
		# Tall fronds and descending aqua veils mark the living canopy.
		for branch in range(3):
			var x:=float(branch-1)*2.0
			var h:=6.0+variant+branch*.65
			g.cylinder(Vector3(x,h*.50,0),.41,h,dark,.46,Vector3(0,0,.12*(branch-1)),8)
			g.sphere(Vector3(x+(branch-1)*.65,h,.15),Vector3(3.42,1.36,2.17),stone,8)
			g.sphere(Vector3(x+(branch-1)*1.0,h+.61,0),Vector3(2.11,1.16,1.50),trim,8)
			g.cylinder(Vector3(x+.65,1.28,.75),.20,2.5,stone,.32,Vector3(0,0,-.48),6)
			g.box(Vector3(x-.48,-1.12,.70),Vector3(.18,4.8+variant*.41,.10),glow)
		g.armor(Vector3(0,-.58,0),Vector3(6.6,.54,3.9),dark,.83)
	else:
		# Angular collapsed forge chimneys, tipped in different directions.
		for pillar in range(3):
			var h:=4.5+pillar*1.45+variant*.66
			var x:float=float(pillar-1)*2.10
			var angle:=.18*(pillar-1)+.06
			g.cylinder(Vector3(x,h*.41,0),.86,h,stone,.60,Vector3(0,0,angle),6)
			for band in range(3):
				var band_y:=1.03+band*1.12
				g.cylinder(Vector3(x-(band_y-h*.41)*sin(angle),band_y,.08),.91,.12,trim,1,Vector3(0,0,angle),6)
			g.box(Vector3(x*.87,h*.53,.75),Vector3(.08,h*.41,.045),glow,Vector3(0,0,angle))
		g.armor(Vector3(0,-.35,0),Vector3(6.8,.55,4.2),dark,.89)
		g.box(Vector3(.15,-.02,.5),Vector3(4.65,.038,.10),glow)
	var node:MeshInstance3D=g.build()
	var result:ArrayMesh=node.mesh
	node.free()
	return result

func advance(distance:float,clock:float,flat:bool,reduced:bool,enabled:bool,high_detail:bool=true) -> void:
	for i in range(nodes.size()):
		var node:MeshInstance3D=nodes[i]
		var z:float=24-fposmod(i*SPACING-distance,POOL*SPACING)
		var station:float=maxf(0,distance-z)
		var state:Dictionary=Biomes.sample(station)
		var variant:int=posmod(floori(station/SPACING)*7+i,3)
		var intended:ArrayMesh=meshes[int(state.index)*3+variant]
		if node.mesh!=intended:
			node.mesh=intended
		var side:float=-1 if i%2==0 else 1
		var lateral:float=0 if flat else Course.lateral_at(station,distance)
		var height:float=0 if flat else Course.height_at(station)
		var shoulder:=15.0+float(i%3)*3.6
		node.position=Vector3(side*shoulder+lateral,height-1.4,z)
		node.rotation.y=side*(.14+float(i%3)*.22)
		node.scale=Vector3.ONE*(.92+float(i%3)*.11)
		node.visible=enabled and z> -170.0 and z<13.0 and (high_detail or i%3!=1)
		if not reduced and state.index==1:
			node.position.y+=sin(clock*.7+i)*.045
