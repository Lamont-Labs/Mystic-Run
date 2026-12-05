extends Node3D
## The camera passes real, fixed roadside stations. Billboard haze stays below
## the roadway. Neither layer spawns gameplay objects nor consumes encounter RNG.
const Geo = preload("res://game/geometry.gd")
const Course = preload("res://core/course_profile.gd")
const Biomes = preload("res://core/biome_progression.gd")
const SLOTS := 12
const STEP := 13.0
const RECYCLE := SLOTS * STEP
const BACK := 16.0
const HAZE_SLOTS := 8
const SHOULDER := 6.9
const HAZE_TINTS := ["8faeca", "679b8e", "bf7d7c"]

var landmarks: Array[MeshInstance3D] = []
var banners: Array[MeshInstance3D] = []
var hues: Array[ArrayMesh] = []
var haze_nodes: Array[MeshInstance3D] = []
var haze_material: ShaderMaterial
var cloth_material: ShaderMaterial


func configure() -> void:
	for zone in range(3):
		hues.append(_build_roadside(zone))
	cloth_material = ShaderMaterial.new()
	cloth_material.shader = preload("res://assets/shaders/roadside_banner.gdshader")
	cloth_material.set_shader_parameter("cloth_color", Color("263d5d"))
	cloth_material.set_shader_parameter("thread_color", Color("dcb67e"))
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(1.0, 1.74)
	cloth.subdivide_width = 7
	cloth.subdivide_depth = 7
	cloth.material = cloth_material
	for i in range(SLOTS):
		var node := MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.mesh = hues[0]
		add_child(node)
		landmarks.append(node)
		var banner := MeshInstance3D.new()
		banner.mesh = cloth
		banner.position = Vector3(0.0, 2.54, .22)
		banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(banner)
		banners.append(banner)
	haze_material = ShaderMaterial.new()
	haze_material.shader = preload("res://assets/shaders/underbridge_haze.gdshader")
	var haze_mesh := QuadMesh.new()
	haze_mesh.size = Vector2(22, 7)
	haze_mesh.material = haze_material
	for i in range(HAZE_SLOTS):
		var cloud := MeshInstance3D.new()
		cloud.mesh = haze_mesh
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		haze_nodes.append(cloud)
	hide()


func _material(hex: String, glow := 0.0) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(hex)
	paint.roughness = .87
	paint.emission_enabled = glow > 0
	paint.emission = paint.albedo_color
	paint.emission_energy_multiplier = glow
	return paint


func _build_roadside(zone: int) -> ArrayMesh:
	var g := Geo.new()
	var stone := _material(["6885a2","446654","745765"][zone], .04)
	var trim := _material(["c5a16e","85ad72","b67e6a"][zone], .13)
	var dark := _material(["26394b","243d39","3b3045"][zone])
	var light := _material(["ffe1a1","81e7bd","f49752"][zone], .36)
	match zone:
		0:
			g.armor(Vector3(0,.25,0),Vector3(.88,.5,.78),stone)
			g.cylinder(Vector3(0,2.17,0),.14,3.55,dark,.8,Vector3.ZERO,8)
			for h in [.66,1.08,3.82]:
				g.cylinder(Vector3(0,h,0),.26,.13,trim,1,Vector3.ZERO,8)
			g.box(Vector3(0,3.46,.18),Vector3(1.43,.09,.12),trim)
			for x in [-.68,.68]:
				g.sphere(Vector3(x,3.46,.18),Vector3.ONE*.15,trim,8)
			g.cylinder(Vector3(0,4.04,0),.16,.38,trim,0,Vector3.ZERO,6)
			g.armor(Vector3(0,.70,.35),Vector3(.35,.42,.22),dark)
			g.armor(Vector3(0,.73,.43),Vector3(.19,.25,.09),light)
		1:
			g.armor(Vector3(0,.20,0),Vector3(1.04,.42,1.0),stone)
			g.cylinder(Vector3(0,1.49,0),.29,2.64,dark,.53,Vector3(0,0,.12),8)
			g.cylinder(Vector3(.27,2.25,.08),.12,1.32,dark,.32,Vector3(0,0,-.51),7)
			for k in range(4):
				var x := -.42+float(k)*.26
				var height := .45+float(k%3)*.31
				g.cylinder(Vector3(x,height*.57,.40),.072,height,trim,.7,Vector3.ZERO,7)
				g.sphere(Vector3(x,height*1.06,.40),Vector3(.35,.16,.35),light,8)
			g.sphere(Vector3(-.20,2.58,0),Vector3(.76,.48,.74),trim,8)
			g.sphere(Vector3(.65,2.83,.08),Vector3(.59,.45,.65),stone,8)
		2:
			g.armor(Vector3(0,.19,0),Vector3(1.21,.38,1.08),dark)
			g.armor(Vector3(0,.49,0),Vector3(.88,.19,.86),trim)
			g.cylinder(Vector3(-.12,1.58,0),.35,2.20,stone,.71,Vector3(0,0,.19),7)
			g.cylinder(Vector3(-.27,2.47,0),.29,.52,stone,.0,Vector3(0,0,.35),7)
			for k in range(3):
				var h := .54+float(k)*.20
				g.cylinder(Vector3(.34+float(k)*.10,h*.83,.32-float(k)*.23),.16,h,light,0,Vector3(.10,0,-.30),5)
			g.box(Vector3(-.04,1.47,.35),Vector3(.19,.033,.055),light)
			g.box(Vector3(-.085,1.72,.35),Vector3(.12,.033,.055),light)
	var assembled: MeshInstance3D = g.build()
	var result: ArrayMesh = assembled.mesh
	assembled.free()
	return result


func advance(distance: float, clock: float, reduced: bool, high_detail: bool, enabled: bool, state: Dictionary) -> void:
	visible = enabled
	if not enabled:
		return
	cloth_material.set_shader_parameter("flutter", 0.0 if reduced else 1.0)
	for i in range(SLOTS):
		var z:=BACK-fposmod(i*STEP-distance,RECYCLE)
		var station:=distance-z
		var d:=maxf(0.0,station)
		var zone:=int(Biomes.sample(d).index)
		var prop:=landmarks[i]
		var side:= -1.0 if i%2 == 0 else 1.0
		var center:=Course.lateral_at(d,distance)
		prop.visible=station >= 0.0 and z > -91.0
		if not prop.visible:
			continue
		if prop.mesh!=hues[zone]:
			prop.mesh=hues[zone]
		prop.position=Vector3(center+side*(SHOULDER+float(i%3)*.25),Course.height_at(d)-.26,z)
		prop.rotation.y=side*(.14+float(i%3)*.095)
		prop.scale=Vector3.ONE*(.93+float(i%4)*.12)
		banners[i].visible=zone==0
	var use_haze:= high_detail and not reduced
	var tint:=Color(HAZE_TINTS[int(state.index)]).lerp(Color(HAZE_TINTS[int(state.next)]),float(state.blend))
	haze_material.set_shader_parameter("haze",Color(tint,.28))
	for i in range(HAZE_SLOTS):
		var cloud:=haze_nodes[i]
		cloud.visible=use_haze
		if not use_haze:
			continue
		var z:=15.0-fposmod(i*22.0-distance*.38,176.0)
		var d:=maxf(0.0,distance-z)
		var side:=-1.0 if i%2==0 else 1.0
		var x:=Course.lateral_at(d,distance)+side*(20.0+float(i%3)*2.3)+sin(clock*.21+float(i))*.82
		cloud.position=Vector3(x,Course.height_at(d)-7.2-float(i%3)*1.1,z)
		cloud.rotation.y=side*.18
