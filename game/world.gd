extends Node3D

const Geo = preload("res://game/geometry.gd")
const WIDTH := 2.6
const CHUNK := 24.0
const PIECE_ORDER := [0,0,1,1,2,2,3,1,4,4,3,1]
const PIECE_NAMES := ["CATHEDRAL ARCADE","OPEN CROWN BRIDGE","RIBBED VAULT","RELIQUARY COURT","BROKEN WORKS"]
const PAINT = preload("res://assets/shaders/moonforge_world.gdshader")
const CourseProfile=preload("res://core/course_profile.gd")
const AssetDistricts=preload("res://game/asset_districts.gd")
const Biomes=preload("res://core/biome_progression.gd")
const LivingScenery=preload("res://game/living_scenery.gd")
const RideAtmosphere=preload("res://game/ride_atmosphere.gd")
const VISTAS=[
preload("res://assets/environment/moonforge/castle_vigil.svg"),
preload("res://assets/environment/moonforge/wilds_vigil.svg"),
preload("res://assets/environment/moonforge/ember_vigil.svg")]
const STORMHOLD_SKY=preload("res://assets/environment/stormhold/skyline.jpg")
const STONES=[
preload("res://assets/environment/living-world/castle_stone.jpg"),
preload("res://assets/environment/living-world/wilds_stone.jpg"),
preload("res://assets/environment/living-world/ember_stone.jpg")]
const PREMIUM_BACKDROPS := {"knight":VISTAS[0],"gargoyle":VISTAS[1],"witch":VISTAS[2]}
const BASE_STRUCTURE := {"stone":"78849c","dark":"293c56","roof":"3c5870","metal":"849cb0"}
const STRUCTURE_BY_BIOME := [
	{"stone":"8097af","dark":"24364d","roof":"3e5d7c","metal":"8caabc"},
	{"stone":"6d958a","dark":"2a4947","roof":"477269","metal":"82aba3"},
	{"stone":"958090","dark":"493b52","roof":"805568","metal":"b18891"},
]


var themes: Dictionary = {}
var chunks: Array[MeshInstance3D] = []
var current_theme: String = "knight"
var materials: Dictionary = {}
var machine: Node3D
var dust: MultiMeshInstance3D
var dust_material: ShaderMaterial
var ride: Node3D
var high_detail: bool = true
const MOTE_TINTS := ["ffe2a6","9cf8c9","ffac76"]
var elapsed: float = 0.0
var course_bend: float = 0.0
var flat_course: bool = false
var districts: Node3D
var secret_theme:String=""
var secret_level:String=""
var reduced_motion:bool=false
var secret_meshes:Dictionary={}
var lanterns:Array[Node3D]=[]
var sky_props:Array[Node3D]=[]
var sky_birds:Array[Node3D]=[]
var horizon_plate:MeshInstance3D
var horizon_material:StandardMaterial3D
var biome_progression:bool=false
var biome_state:Dictionary=Biomes.sample(0.0)
var living:Node3D
var living_plate:MeshInstance3D
var vista_material:ShaderMaterial
var living_was_active:bool=false


func _paint(hex: String, metal: float=0.0, glow: float=0.0) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=PAINT
	mat.set_shader_parameter("paint",Color(hex))
	mat.set_shader_parameter("metal",metal)
	mat.set_shader_parameter("glow",glow)
	return mat


func configure() -> void:
	materials = {
		"cloud":_paint("b1c9dc"),"stone":_paint(BASE_STRUCTURE.stone),"pale":_paint("bfc9d8"),"dark":_paint(BASE_STRUCTURE.dark),
		"metal":_paint(BASE_STRUCTURE.metal,.35),"gold":_paint("d4a768",.24,.12),
		"amber":_paint("ffcc4e",.10,.55),"teal":_paint("4ee3cc",.10,.70),
		"violet":_paint("c17aff",.10,.70),"red":_paint("ff6c7f",.10,.65),
		"roof":_paint(BASE_STRUCTURE.roof),"grass":_paint("537b6c"),"leaves":_paint("6a9c86"),"pink":_paint("b48da8"),"void":_paint("29485b"),"road":_paint("8191a8"),"road_alt":_paint("76869e"),"lava_seam":_paint("48252b"),
		"storm_stone":_paint("656d79"),"storm_rib":_paint("a0a1a6"),"storm_shadow":_paint("394653"),
		"storm_bronze":_paint("99764e",.68),"storm_lamp":_paint("ffbc75",.1,.87),
		"hazard_body":_paint("292f48",.14),"hazard_strike":_paint("ff8e64",.08,1.25),
		"hazard_air":_paint("9cfaff",.10,1.30),"hazard_fracture":_paint("ffbe75",.08,1.08),
	}
	materials.lava_seam.set_shader_parameter("lava_seam",true)
	materials.road.set_shader_parameter("pavement",true)
	materials.road_alt.set_shader_parameter("pavement",true)
	for key in ["storm_stone","storm_rib","storm_shadow"]:
		materials[key].set_shader_parameter("masonry",true)
	for key in ["road","road_alt"]:
		materials[key].set_shader_parameter("stormhold_road",true)
	for kind in ["knight", "gargoyle", "witch"]:
		var pieces:Array[ArrayMesh]=[]
		for variant in range(PIECE_NAMES.size()):
			var template:MeshInstance3D=_chunk_mesh(kind,variant)
			pieces.append(template.mesh);template.free()
		themes[kind]=pieces
		for level in range(3):
			var chamber:MeshInstance3D=_secret_mesh(kind,level);secret_meshes[["citadel","spires","rift"][level]+"/"+kind]=chamber.mesh;chamber.free()
	for index in range(11):
		var node := MeshInstance3D.new()
		node.mesh = themes[current_theme][0]
		add_child(node)
		chunks.append(node)
		node.extra_cull_margin=35.0
	_build_horizon()
	_build_dust()
	_build_city_layers()
	_build_lanterns()
	_build_sky_props()
	_build_living_world()
	ride=RideAtmosphere.new()
	add_child(ride)
	ride.configure()

func _build_living_world() -> void:
	living=LivingScenery.new()
	add_child(living)
	living.configure()
	living_plate=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(400,440)
	living_plate.mesh=quad
	vista_material=ShaderMaterial.new()
	vista_material.shader=preload("res://assets/shaders/biome_panorama.gdshader")
	vista_material.set_shader_parameter("current_vista",VISTAS[0])
	vista_material.set_shader_parameter("next_vista",VISTAS[1])
	living_plate.material_override=vista_material
	living_plate.position=Vector3(0,12,-231)
	add_child(living_plate)
	living_plate.visible=false
	for key in ["road","road_alt"]:
		materials[key].set_shader_parameter("castle_stone",STONES[0])
		materials[key].set_shader_parameter("wilds_stone",STONES[1])
		materials[key].set_shader_parameter("ember_stone",STONES[2])


func _build_city_layers() -> void:
	districts=AssetDistricts.new()
	add_child(districts)
	districts.configure()

func _arch(geo: RefCounted, z: float, width: float, height: float, mat: Material, radius: float=.13) -> void:
	var points: Array[Vector3]=[]
	for i in range(17):
		var t:=float(i)/16
		var x:=lerpf(-width,width,t)
		var y:=height*sqrt(maxf(0.0,1.0-pow(t*2-1,2.0)))
		points.append(Vector3(x,3.2+y,z))
	for i in range(points.size()-1):
		var a:=points[i]
		var b:=points[i+1]
		var direction:=b-a
		geo.cylinder((a+b)*.5,radius,direction.length(),mat,1,Vector3(0,0,-atan2(direction.x,direction.y)),8)


func _pointed_arch(t:float, side:float, outer:bool) -> Vector2:
	# An ogee opening: steep shoulders; a sharp crown shared by both halves.
	var x:=side*lerpf(5.40+(.72 if outer else 0.0),0.0,pow(t,1.64))
	var y:=4.01+4.28*t+(lerpf(.12,.68,t) if outer else 0.0)
	return Vector2(x,y)


func _storm_portal(b:RefCounted, z:float, variant:int) -> void:
	# Each visible arch is an actual deep cut-stone vault, not a plane against the sky.
	var stone:Material=materials.storm_stone
	var edge:Material=materials.storm_rib
	var dark:Material=materials.storm_shadow
	var bronze:Material=materials.storm_bronze
	for side in [-1.0,1.0]:
		var x:float=side*5.73
		b.armor(Vector3(x,-1.42,z),Vector3(2.36,3.4,3.1),dark,.97)
		b.armor(Vector3(x,.18,z),Vector3(2.38,.42,3.04),stone,.94)
		for ledge in [.46,3.86,4.08]:
			b.armor(Vector3(x,ledge,z),Vector3(1.72,.15,2.18),edge,.76)
		b.box(Vector3(x,2.12,z),Vector3(1.54,3.76,1.91),stone)
		b.box(Vector3(x+side*.55,2.12,z+.87),Vector3(.42,3.72,.47),dark)
		for moulding in [-.47,-.29,.29,.47]:
			b.cylinder(Vector3(x+side*moulding,2.21,z+.91),.11,3.25,edge,.84,Vector3.ZERO,10)
		b.armor(Vector3(x+side*1.23,1.70,z-.28),Vector3(.8,4.0,1.48),dark,.91)
		b.armor(Vector3(x+side*1.34,3.82,z-.28),Vector3(.66,.28,1.25),edge)
		b.cylinder(Vector3(x+side*1.37,5.18,z-.28),.41,2.46,stone,.07,Vector3.ZERO,8)
		b.cylinder(Vector3(x+side*1.37,6.46,z-.28),.11,.40,bronze,0.05,Vector3.ZERO,8)
		b.armor(Vector3(x+side*.12,2.49,z+1.03),Vector3(.51,.66,.30),dark,.88)
		b.box(Vector3(x+side*.12,2.50,z+1.20),Vector3(.26,.45,.09),materials.storm_lamp)
		for rib in [-.16,.16]:
			b.box(Vector3(x+side*.12+rib,2.49,z+1.26),Vector3(.035,.60,.04),bronze)
		for i in range(13):
			var a:=float(i)/13.0+.002
			var q:=float(i+1)/13.0-.002
			if i==12:q=1.0
			var inner_a:=_pointed_arch(a,side,false)
			var inner_b:=_pointed_arch(q,side,false)
			var outer_a:=_pointed_arch(a,side,true)
			var outer_b:=_pointed_arch(q,side,true)
			var depth:=1.42 if variant==0 else 1.12
			var f0:=Vector3(inner_a.x,inner_a.y,z+depth*.5)
			var f1:=Vector3(inner_b.x,inner_b.y,z+depth*.5)
			var f2:=Vector3(outer_b.x,outer_b.y,z+depth*.5)
			var f3:=Vector3(outer_a.x,outer_a.y,z+depth*.5)
			var centre_a:=f0.lerp(f3,.52)
			var centre_b:=f1.lerp(f2,.52)
			var block:=centre_b-centre_a
			# Real closed voussoirs keep their silhouette from below and behind.
			b.box((centre_a+centre_b)*.5-Vector3(0,0,depth*.5),Vector3(.68,block.length()+.009,depth),stone if i%4!=0 else edge,Vector3(0,0,-atan2(block.x,block.y)))
			var a_r:=f0.lerp(f3,.30)+Vector3(0,0,.045)
			var b_r:=f1.lerp(f2,.30)+Vector3(0,0,.045)
			var seg:=b_r-a_r
			if seg.length()>.005:
				b.cylinder((a_r+b_r)*.5,.055,seg.length(),bronze,1.0,Vector3(0,0,-atan2(seg.x,seg.y)),8)
	b.armor(Vector3(0,8.66,z+.61),Vector3(.74,.72,.42),edge,.85)



func _deck(b:RefCounted) -> void:
	# Subdivide the decorative deck so its terrain warp follows the paving.
	# A single 24 m face cut through the tiles on curved climbs and descents.
	for strip in range(16):
		b.box(Vector3(0,-.44,-.75-strip*1.5),Vector3(9.4,.72,1.5),materials.stone)


func _chunk_mesh(kind: String, variant:int=0) -> MeshInstance3D:
	var b=Geo.new()
	var accent: Material=materials[{"knight":"amber","gargoyle":"teal","witch":"violet"}[kind]]
	_deck(b)
	for row in range(8):
		var z: float=-1.5-row*3.0
		for column in range(3):
			b.armor(Vector3((column-1)*3.0,.006,z),Vector3(2.97,.07,2.97),materials.road if (row+column)%2==0 else materials.road_alt,.995)
		# Edge-lit dual deck joints are part of the architecture, not collectibles.
		if row%4==0:
			for side in [-1.0,1.0]:
				b.box(Vector3(side*3.95,.048,z),Vector3(.42,.013,.06),materials.metal)
	for side in [-1.0,1.0]:
		for z in [-1.0,-7.0,-13.0,-19.0]:
			b.armor(Vector3(side*4.9,-1.4,z),Vector3(.7,2.7,1.2),materials.stone,.8)
			b.box(Vector3(side*3.4,-1.55,z),Vector3(3.0,.34,.55),materials.dark,Vector3(0,0,side*.25))
			b.armor(Vector3(side*4.20,.075,z),Vector3(.34,.06,.62),materials.gold)
		# Layered, biome-specific parapets outside the obstacle corridor.
		if kind=="knight":
			for strip in range(8):
				var z:float=-1.5-float(strip)*3.0
				b.armor(Vector3(side*4.78,.31,z),Vector3(.45,.66,2.97),materials.stone,.92)
				b.box(Vector3(side*4.78,.66,z),Vector3(.57,.095,2.96),materials.pale)
				if strip%2==0:
					b.armor(Vector3(side*4.78,.89,z),Vector3(.58,.48,.79),materials.dark,.96)
					b.box(Vector3(side*4.78,1.13,z),Vector3(.56,.06,.75),materials.pale)
		elif kind=="gargoyle":
			for strip in range(8):
				var z:float=-1.5-float(strip)*3.0
				var h:float=.37+float((strip+variant)%3)*.12
				b.armor(Vector3(side*4.74,h*.38,z),Vector3(.47,h,2.83),materials.dark,.90)
				b.armor(Vector3(side*4.78,h*.87,z),Vector3(.51,.17,2.65),materials.stone,.90)
				if strip%2==1:
					b.sphere(Vector3(side*4.94,h+.14,z+.25),Vector3(.37,.19,.52),materials.grass,8)
		else:
			for strip in range(8):
				var z:float=-1.5-float(strip)*3.0
				var h:float=.39+float((strip+variant*2)%4)*.11
				b.armor(Vector3(side*4.76,h*.36,z),Vector3(.54,h,2.79),materials.dark,.86)
				b.armor(Vector3(side*4.82,h*.88,z+.34),Vector3(.42,.20,1.53),materials.stone,.72)
				if strip%3==0:
					b.box(Vector3(side*4.67,h*.74,z+.28),Vector3(.022,.061,1.00),accent)
		if kind=="knight" and variant==1:
			b.box(Vector3(side*5.14,.82,-12),Vector3(.7,.82,22.2),materials.storm_stone)
			b.box(Vector3(side*5.14,1.27,-12),Vector3(.86,.15,22.2),materials.storm_rib)
		elif kind=="gargoyle" and variant!=1:
			b.armor(Vector3(side*6.6,.45,-12),Vector3(1.2,.9,2.2),materials.stone,.72)
			for root in range(3):
				b.cylinder(Vector3(side*(6.1+root*.5),.3,-11+root*.7),.22,2,materials.dark,.65,Vector3(0,0,side*.8),8)
			for mushroom in range(3):
				b.cylinder(Vector3(side*5.7,.45,-5-mushroom*5),.06,.7,materials.grass)
				b.sphere(Vector3(side*5.7,.84,-5-mushroom*5),Vector3(.65,.22,.65),materials.teal,10)
		elif kind=="witch" and variant!=1:
			b.cylinder(Vector3(side*6.6,2.5,-12),.85,5.5,materials.dark,.65,Vector3(0,0,side*.14),8)
			for band in range(4):
				b.cylinder(Vector3(side*6.6,.7+band*1.15,-12),.92,.13,materials.stone,1,Vector3.ZERO,8)
			for crystal in range(3):
				b.cylinder(Vector3(side*(5.5+crystal*.4),1+crystal*.3,-6-crystal*3),.22,2+crystal*.4,materials.red,0,Vector3(0,0,side*.25),5)
			b.box(Vector3(side*7.55,-2.35,-12),Vector3(2.5,.08,24),materials.lava_seam)
	if kind=="knight" and variant in [0,1,2]:
		_storm_portal(b,-10.0 if variant!=2 else -13.5,variant)
	if kind=="witch":
		b.ring(Vector3(0,.053,-12),1.7,.016,accent)
		b.ring(Vector3(0,.054,-12),2.0,.012,materials.gold)
	_decorate_piece(b,variant,accent,kind)
	return b.build()


func _decorate_piece(b:RefCounted,variant:int,accent:Material,kind:String) -> void:
	if kind!="knight":
		# Distinct shoulder markers, rather than cathedral arches in a forest.
		if variant in [2,3,4]:
			for side in [-1.0,1.0]:
				var x:float=side*(7.4 if variant==3 else 6.8)
				var h:float=1.8+float(variant)*.40
				b.armor(Vector3(x,.14,-13),Vector3(1.42,.28,1.29),materials.dark,.9)
				b.cylinder(Vector3(x,h*.45,-13),.47,h,materials.stone,.56,Vector3(0,0,side*.13),8)
				if kind=="gargoyle":
					b.sphere(Vector3(x,h*.92,-12.95),Vector3(1.25,.43,1.20),materials.grass,10)
				else:
					b.cylinder(Vector3(x,h*.95,-12.7),.25,.77,accent,0,Vector3(0,0,side*.22),5)
		return
	# All pieces share the same 24 m deck, width and elevation contract.
	# Architecture changes the silhouette without entering the playable corridor.
	match variant:
		1: # Open bridge: low parapets and a view across the city.
			for side in [-1.0,1.0]:
				for z in [-2.0,-22.0]:
					b.armor(Vector3(side*5.8,1.4,z),Vector3(1.6,2.8,1.6),materials.stone,.72)
					b.armor(Vector3(side*5.8,2.92,z),Vector3(1.54,.31,1.54),materials.storm_rib,.83)
					b.armor(Vector3(side*5.8,3.17,z),Vector3(.81,.20,.86),materials.storm_shadow,.85)
				b.box(Vector3(side*6.5,-1.5,-12),Vector3(.7,1.0,24),materials.dark)
		2: # Sculpted vaults leave long clear sections between supports.
			for side in [-1.0,1.0]:
				b.box(Vector3(side*6.3,2.2,-12),Vector3(.82,.55,24),materials.storm_shadow)
				b.box(Vector3(side*6.3,2.49,-12),Vector3(.87,.12,24),materials.storm_rib)
		3: # Reliquary court: flank the route with raised, ringed shrines.
			for side in [-1.0,1.0]:
				b.cylinder(Vector3(side*7.4,-.1,-12),3.1,.7,materials.dark,1,Vector3.ZERO,12)
				b.cylinder(Vector3(side*7.4,1.2,-12),1.8,2.0,materials.stone,.45,Vector3.ZERO,10)
				b.cylinder(Vector3(side*7.4,2.8,-12),.65,2.4,materials.pale,.02,Vector3.ZERO,6)
				b.ring(Vector3(side*7.4,3.8,-12),1.8,.055,accent,Vector3(PI/2,0,0))
				b.ring(Vector3(side*7.4,3.8,-12),2.1,.025,materials.gold,Vector3(PI/2,0,0))
		4: # Broken works: asymmetric outside structures frame the descent.
			for side in [-1.0,1.0]:
				var h:float=6.8 if side<0 else 10.2
				b.armor(Vector3(side*7.2,h*.5,-6),Vector3(2.2,h,3.0),materials.dark,.74)
				for tier in range(3):
					b.box(Vector3(side*7.2,1.2+tier*2.4,-4.45),Vector3(1.7,.08,.08),accent)
				b.box(Vector3(side*8.3,5.2,-15),Vector3(1.0,5.3,4.0),materials.stone,Vector3(0,0,side*.24))
				b.cylinder(Vector3(side*6.5,8.1,-17),.48,4.0,materials.metal,.16,Vector3(0,0,side*.35),8)


func set_theme(kind: String) -> void:
	if kind == current_theme:
		return
	current_theme = kind
	for chunk in chunks:
		chunk.mesh = themes[kind][int(chunk.get_meta("variant",0))]
	if is_instance_valid(horizon_material):
		horizon_material.albedo_texture=PREMIUM_BACKDROPS.get(kind,PREMIUM_BACKDROPS["knight"])


func update(distance: float, delta: float) -> void:
	elapsed += delta
	_update_biomes(distance)
	materials.lava_seam.set_shader_parameter("lava_flow",0.0 if reduced_motion else .24)
	course_bend=sin(distance/145.0)*2.2
	for mat in materials.values():
		mat.set_shader_parameter("bend",course_bend)
		mat.set_shader_parameter("course_distance",distance)
		mat.set_shader_parameter("flat_course",flat_course)
	var first_piece:=floori(distance/CHUNK)-1
	for index in range(chunks.size()):
		var piece:int=first_piece+index
		var slot:=posmod(piece,chunks.size())
		chunks[slot].position.z=distance-float(piece)*CHUNK
		chunks[slot].set_meta("station_piece",piece)
		var variant:int=PIECE_ORDER[posmod(piece,PIECE_ORDER.size())]
		if int(chunks[slot].get_meta("variant",-1))!=variant:
			chunks[slot].mesh=themes[current_theme][variant]
			chunks[slot].set_meta("variant",variant)
			chunks[slot].set_meta("piece_name",PIECE_NAMES[variant])
		var secret_key:String=secret_level+"/"+secret_theme
		var piece_theme:String=Biomes.sample(maxf(0,float(piece)*CHUNK)).key if biome_progression else current_theme
		var intended:Mesh=secret_meshes[secret_key] if secret_meshes.has(secret_key) else themes[piece_theme][variant]
		if chunks[slot].mesh!=intended:chunks[slot].mesh=intended
	for i in range(lanterns.size()):
		lanterns[i].position.z=14-fposmod(i*19.0-distance*.8,160.0)
		lanterns[i].position.y=5.5+(i%3)*1.8+(0.0 if reduced_motion else sin(elapsed*1.4+i)*.45)
		lanterns[i].rotation.z=0 if reduced_motion else sin(elapsed*1.8+i)*.12
	for prop in sky_props:
		var i:int=prop.get_meta("index")
		# Recycle to the far skyline only after a silhouette has left the near layer.
		prop.position.z=30.0-fposmod(i*37.0-distance*.25,266.0)
		prop.visible=prop.visible and prop.position.z<12.0 and prop.position.z> -218.0
		prop.position.y=12.0+(i%3)*4.0+(0.0 if reduced_motion else sin(elapsed*.9+i)*.65)
		prop.rotation.z=0.0 if reduced_motion else sin(elapsed*1.2+i)*.055
	for i in range(sky_birds.size()):
		var bird:Node3D=sky_birds[i]
		var t:float=0.0 if reduced_motion else elapsed
		bird.position=Vector3(sin(t*.12+i*1.7)*24,18+(i%3)*3+sin(t*1.2+i)*.3,-55-i*17)
		bird.rotation.z=sin(t*5.0+i)*.15
	districts.update_scenery(distance,delta,flat_course,reduced_motion,not secret_theme.is_empty())
	living.advance(distance,elapsed,flat_course,reduced_motion,biome_progression and secret_theme.is_empty() and int(biome_state.index)!=0,high_detail)
	ride.advance(distance,elapsed,reduced_motion,high_detail,biome_progression and secret_theme.is_empty() and not flat_course,biome_state)
	districts.visible=not biome_progression
	if is_instance_valid(machine):
		machine.rotation.z = sin(elapsed * 0.08) * 0.12
		machine.rotation.y = elapsed * 0.02
	if is_instance_valid(dust):
		dust.visible=not reduced_motion
		if dust.visible:
			var living_fx:=biome_progression and secret_theme.is_empty()
			dust.multimesh.visible_instance_count=45 if high_detail else 24
			for index in range(dust.multimesh.visible_instance_count):
				dust.multimesh.set_instance_transform(index,_mote_transform(index,distance,living_fx))


func _mote_transform(index:int,distance:float,living_fx:bool) -> Transform3D:
	var z:=12.0-fposmod(index*7.23-distance*.73,110.0)
	if not living_fx:
		return Transform3D(Basis(),Vector3(sin(index*21.7)*8.0,.5+fposmod(index*1.79+elapsed*.10,6.5),z))
	var side:=-1.0 if index%2==0 else 1.0
	var d:=maxf(0.0,distance-z)
	var x:=CourseProfile.lateral_at(d,distance)+side*(5.45+fposmod(index*2.19,6.3)+sin(elapsed*.65+index)*.32)
	var local_y:=fposmod(index*1.37+elapsed*(.22+float(biome_state.index)*.11),4.8)
	var basis:=Basis().scaled(Vector3(.78,1.2,3.1) if biome_state.index==0 else Vector3(1.12,1.8,1.12) if biome_state.index==2 else Vector3.ONE*1.24)
	return Transform3D(basis,Vector3(x,CourseProfile.height_at(d)+.44+local_y,z))


func _update_biomes(distance:float) -> void:
	var active:bool=biome_progression and secret_theme.is_empty()
	living_plate.visible=active
	horizon_plate.visible=not active
	machine.visible=not active
	for prop_node in sky_props:prop_node.visible=not active
	for lantern in lanterns:lantern.visible=not active
	for bird in sky_birds:bird.visible=not active
	biome_state=Biomes.sample(distance)
	for key in ["road","road_alt"]:
		materials[key].set_shader_parameter("detailed_pavement",active)
		materials[key].set_shader_parameter("biome_index",float(biome_state.index))
		materials[key].set_shader_parameter("next_biome",float(biome_state.next))
		materials[key].set_shader_parameter("biome_blend",biome_state.blend)
	if not active:
		if is_instance_valid(dust_material):
			dust_material.set_shader_parameter("paint",Color("ffcc4e"))
		if living_was_active:
			for key in BASE_STRUCTURE:
				materials[key].set_shader_parameter("paint",Color(BASE_STRUCTURE[key]))
		living_was_active=false
		return
	living_was_active=true
	var from:int=biome_state.index
	var to:int=biome_state.next
	vista_material.set_shader_parameter("current_vista",STORMHOLD_SKY if from==0 else VISTAS[from])
	vista_material.set_shader_parameter("next_vista",STORMHOLD_SKY if to==0 else VISTAS[to])
	vista_material.set_shader_parameter("storm_current",from==0)
	vista_material.set_shader_parameter("storm_next",to==0)
	vista_material.set_shader_parameter("blend",biome_state.blend)
	vista_material.set_shader_parameter("drift",0.0 if reduced_motion else sin(distance/310.0)*.012)
	for key in BASE_STRUCTURE:
		var color:Color=Color(STRUCTURE_BY_BIOME[int(biome_state.index)][key]).lerp(Color(STRUCTURE_BY_BIOME[int(biome_state.next)][key]),float(biome_state.blend))
		materials[key].set_shader_parameter("paint",color)
	if is_instance_valid(dust_material):
		var color:=Color(MOTE_TINTS[int(biome_state.index)]).lerp(Color(MOTE_TINTS[int(biome_state.next)]),float(biome_state.blend))
		dust_material.set_shader_parameter("paint",color)


func _build_horizon() -> void:
	var b = Geo.new()
	# A distant painted city plate supplies architectural detail and cloud layers;
	# nearby arches, road, props, characters and effects are rendered in 3D.
	horizon_plate=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(360,540)
	horizon_plate.mesh=quad
	horizon_material=StandardMaterial3D.new()
	horizon_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	horizon_material.disable_fog=true
	horizon_material.albedo_texture=PREMIUM_BACKDROPS.get(current_theme,PREMIUM_BACKDROPS["knight"])
	horizon_material.albedo_color=Color.WHITE
	horizon_plate.material_override=horizon_material
	horizon_plate.position=Vector3(0,15,-235)
	add_child(horizon_plate)
	machine = Node3D.new()
	machine.position = Vector3(0, 39, -170)
	add_child(machine)
	var rings = Geo.new()
	rings.ring(Vector3.ZERO, 15.0, 0.45, materials["gold"], Vector3(PI / 2, 0.35, 0))
	rings.ring(Vector3.ZERO, 12.4, 0.13, materials["amber"], Vector3(PI / 2, -0.25, 0.35))
	rings.ring(Vector3.ZERO, 8.3, 0.28, materials["dark"], Vector3(PI / 2, -0.25, 0.35))
	for index in range(12):
		var angle := index * TAU / 12
		rings.box(Vector3(sin(angle) * 15.0, cos(angle) * 15.0, 0), Vector3(1.0, 2.0, 0.8), materials["pale"], Vector3(0, 0, -angle))
	rings.sphere(Vector3.ZERO, Vector3.ONE * 3.7, materials["teal"])
	machine.add_child(rings.build())



func _build_dust() -> void:
	dust = MultiMeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.018
	mesh.height = 0.036
	mesh.radial_segments = 6
	mesh.rings = 3
	dust_material = _paint("ffcc4e",.1,.55)
	mesh.material = dust_material
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = 45
	dust.multimesh = multi
	add_child(dust)


func set_gaps(rows: Array[Dictionary], distance: float) -> void:
	var openings:=PackedVector4Array()
	for row in rows:
		if row.kind=="gap" and float(row.at)-distance<120 and float(row.at)-distance> -18:
			openings.append(Vector4((int(row.lane)-1)*WIDTH,distance-float(row.at),1.23,1.76))
			if openings.size()==12:break
	var count:=openings.size()
	while openings.size()<12:openings.append(Vector4.ZERO)
	for mat in materials.values():
		mat.set_shader_parameter("gap_count",count)
		mat.set_shader_parameter("gaps",openings)


func update_labels(node: Node3D) -> void:
	for child in node.get_children():
		if child is Label3D:
			var bend_at:=clampf((-node.position.z-8)/70.0,0,2.6)
			child.position.x=float(child.get_meta("lane_x"))+course_bend*bend_at*bend_at


func prop(kind: String,station:float=-1.0) -> Node3D:
	if kind=="enemy":
		var enemy=preload("res://game/hero.gd").new()
		enemy.configure("knight")
		enemy.sentinel()
		return enemy
	var root := Node3D.new()
	var b = Geo.new()
	match kind:
		"drone":
			b.sphere(Vector3(0, 1.5, 0), Vector3(0.9, 0.6, 0.7), materials["metal"])
			b.sphere(Vector3(0, 1.5, 0.36), Vector3(0.34, 0.24, 0.08), materials["red"])
			b.ring(Vector3(0, 1.5, 0), 0.70, 0.06, materials["gold"], Vector3(0.25, 0, 0.1))
			b.cylinder(Vector3(0, 1.0, 0), 0.22, 0.35, materials["red"], 0.0)
		"barrier":
			# A squat solid chest, capped with a warm warning plate. Never use the
			# hanging frame's open silhouette for something meant to be jumped.
			b.armor(Vector3(0,.55,0),Vector3(2.05,1.10,.66),materials.hazard_body,.91)
			b.box(Vector3(0,1.12,0),Vector3(2.13,.10,.68),materials.hazard_strike)
			b.box(Vector3(0,.40,.349),Vector3(1.52,.155,.025),materials.hazard_strike)
			for side in [-1.0,1.0]:
				b.armor(Vector3(side*.87,.55,.028),Vector3(.20,1.05,.72),materials.metal,.83)
				b.box(Vector3(side*.73,.76,.36),Vector3(.25,.12,.03),materials.hazard_strike,Vector3(0,0,side*.42))
			var skin:int=int(Biomes.sample(station).index) if biome_progression and station>=0 else int(biome_state.index) if biome_progression else 0
			var ornament:Material=[materials.gold,materials.grass,materials.red][skin]
			b.armor(Vector3(0,.73,.35),Vector3(.31,.30,.035),ornament,.72)
		"beam":
			# An uninterrupted dark opening below a cold, double-rail crossbar.
			for side in [-1.0,1.0]:
				b.box(Vector3(side*1.08,1.1,0),Vector3(.18,2.2,.4),materials.hazard_body)
				b.box(Vector3(side*1.08,1.70,.21),Vector3(.15,.92,.028),materials.hazard_air)
				b.armor(Vector3(side*1.08,.14,.05),Vector3(.32,.25,.53),materials.metal,.84)
			b.box(Vector3(0,1.49,0),Vector3(2.3,.36,.55),materials.hazard_body)
			for y in [1.34,1.63]:
				b.box(Vector3(0,y,.29),Vector3(2.20,.058,.035),materials.hazard_air)
			for rune in range(3):
				b.armor(Vector3((rune-1)*.56,1.49,.30),Vector3(.11,.13,.03),materials.pale,.62)
		"gap":
			# The shader opens the real road. The thin bevels and striped rim are
			# purely visual and preserve the exact hazard width and rim station.
			for side in [-1.0,1.0]:
				b.armor(Vector3(0,-.07,side*1.87),Vector3(2.49,.23,.23),materials.hazard_body,.81)
				b.box(Vector3(0,.076,side*1.91),Vector3(2.49,.05,.075),materials.hazard_fracture)
				b.box(Vector3(side*1.26,-.055,0),Vector3(.11,.20,3.74),materials.metal)
				for band in range(4):
					b.box(Vector3((band-1.5)*.55,.105,side*2.01),Vector3(.20,.042,.22),materials.hazard_fracture,Vector3(0,.39,0))
		"shard":
			_star(b,Vector3(0,1.02,0),.28,materials.amber)
			b.ring(Vector3(0,1.02,0),.38,.02,materials.gold,Vector3(PI/2,0,0))
		"artifact":
			b.armor(Vector3(0,.8,0),Vector3(.85,.65,.65),materials.gold,.85)
			b.armor(Vector3(0,1.16,0),Vector3(.95,.16,.75),materials.teal,.82)
			_star(b,Vector3(0,1.65,0),.48,materials.amber)
			b.ring(Vector3(0,1.65,0),.65,.035,materials.violet,Vector3(PI/2,0,0))
		"gate":
			for index in range(3):
				var x := (index - 1) * WIDTH
				var color: Material = materials[["teal", "amber", "violet"][index]]
				for side in [-1.0, 1.0]:
					b.box(Vector3(x + side * 1.15, 1.8, 0), Vector3(0.20, 3.6, 0.6), materials["dark"])
					b.box(Vector3(x + side * 1.15, 1.8, 0.32), Vector3(0.05, 3.4, 0.03), color)
				b.box(Vector3(x, 3.6, 0), Vector3(2.5, 0.2, 0.6), materials["metal"])
				b.ring(Vector3(x, 4.05, 0), 0.30, 0.025, color, Vector3(PI / 2, 0, 0))
				var label := Label3D.new()
				label.text = ["GARGOYLE", "KNIGHT", "WITCH"][index]
				label.font = load("res://assets/fonts/manrope.ttf")
				label.font_size = 48
				label.pixel_size = 0.006
				label.modulate = [Color("8ce5df"), Color("efd09b"), Color("d8bcff")][index]
				label.position = Vector3(x, 3.20, 0.36)
				label.set_meta("lane_x",x)
				label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				root.add_child(label)
	root.add_child(b.build())
	for child in root.get_children():
		if child is MeshInstance3D:child.extra_cull_margin=35.0
	return root


func _secret_mesh(kind:String,level:int=0) -> MeshInstance3D:
	var b=Geo.new();var glow:Material=materials[{"knight":"amber","gargoyle":"teal","witch":"violet"}[kind]]
	_deck(b)
	for row in range(8):
		for col in range(3):b.armor(Vector3((col-1)*3.0,0,-1.5-row*3),Vector3(2.97,.08,2.97),materials.road,.98)
	for side in [-1.0,1.0]:
		b.box(Vector3(side*4.5,.06,-12),Vector3(.10,.10,24),glow)
		if kind=="knight":
			b.armor(Vector3(side*6.2,3.4,-12),Vector3(1.4,6.8,24),materials.stone,.92)
			for z in [-4.0,-16.0]:
				b.ring(Vector3(side*5.4,4.8,z),2,.22,materials.gold,Vector3(0,0,PI/2))
				b.ring(Vector3(side*5.35,4.8,z),1.55,.045,glow,Vector3(0,0,PI/2))
				for tooth in range(12):
					var a:float=TAU*tooth/12;b.box(Vector3(side*5.4,4.8+cos(a)*2.1,z+sin(a)*2.1),Vector3(.4,.5,.45),materials.gold,Vector3(a,0,0))
		elif kind=="gargoyle":
			for z in [-4.0,-16.0]:
				b.cylinder(Vector3(side*7.2,1,z),2.4,2.5,materials.pale,.5,Vector3(PI,0,0),8)
				b.ring(Vector3(side*7.2,2.4,z),2,.05,glow)
				for cloud in range(3):b.sphere(Vector3(side*(6.0+cloud*.7),3+sin(cloud)*.3,z),Vector3(1.8,1,1.8),materials.cloud,12)
				b.cylinder(Vector3(side*7.2,5,z),.25,4,materials.gold,0,Vector3.ZERO,6)
		else:
			for z in [-3.0,-11.0,-19.0]:
				b.cylinder(Vector3(side*6.3,1.2,z),.10,2.4,materials.metal)
				b.sphere(Vector3(side*6.3,2.7,z),Vector3(.8,1,.8),glow,12)
				b.ring(Vector3(side*6.3,2.8,z),.8,.05,materials.gold,Vector3(.4,0,0))
				b.cylinder(Vector3(side*6.3,4.2,z),.5,1.8,materials.pale,0,Vector3.ZERO,6)
			b.ring(Vector3(side*7,6,-12),2.5,.12,glow,Vector3(PI/2,0,0))
	if kind=="knight":
		for z in [-2.0,-14.0]:_arch(b,z,6.2,5.8,materials.gold,.18)
	elif kind=="gargoyle":_arch(b,-12,8.5,8,glow,.09)
	else:b.ring(Vector3(0,.06,-12),3.4,.04,glow);b.ring(Vector3(0,.07,-12),2.7,.025,materials.gold)
	_decorate_secret_level(b,kind,level,glow)
	return b.build()

func _build_lanterns() -> void:
	for index in range(9):
		var b=Geo.new();var colour:Material=materials[["teal","amber","violet"][index%3]]
		b.sphere(Vector3.ZERO,Vector3(.60,.88,.60),colour,12);b.cylinder(Vector3(0,-.5,0),.15,.18,materials.gold)
		b.cylinder(Vector3(0,-.78,0),.016,.45,materials.gold);b.ring(Vector3.ZERO,.34,.025,materials.gold,Vector3(.2,0,.2))
		var node:Node3D=b.build();node.position.x=(-1.0 if index%2 else 1.0)*(8.0+index%3*2.3)
		add_child(node);lanterns.append(node)

func secret_portal(hero:String,unlocked:bool) -> Node3D:
	var b=Geo.new();var root:=Node3D.new()
	var light:Material=materials[{"knight":"amber","gargoyle":"teal","witch":"violet"}[hero]] if unlocked else materials.metal
	for side in [-1.0,1.0]:
		b.armor(Vector3(side*1.03,1.5,0),Vector3(.24,3,.38),materials.gold,.85);b.sphere(Vector3(side*1.03,3.12,0),Vector3.ONE*.40,light)
	b.ring(Vector3(0,1.7,0),1.08,.075,light,Vector3(PI/2,0,0));b.ring(Vector3(0,1.7,0),1.23,.025,materials.gold,Vector3(PI/2,0,0));root.add_child(b.build())
	var label:=Label3D.new();label.text="SECRET!" if unlocked else "LOCKED";label.font=load("res://assets/fonts/bangers.ttf");label.font_size=52;label.pixel_size=.008
	label.position=Vector3(0,3.7,0);label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.modulate=Color("ffe6a0") if unlocked else Color("c3cbdb");root.add_child(label)
	return root

func _star(b:RefCounted,at:Vector3,radius:float,material:Material) -> void:
	for side in [-1.0,1.0]:
		for i in range(10):
			var a:float=TAU*i/10;var c:float=TAU*(i+1)/10;var r0:float=radius if i%2==0 else radius*.45;var r1:float=radius if (i+1)%2==0 else radius*.45
			var first:Vector3=at+Vector3(sin(a)*r0,cos(a)*r0,0);var second:Vector3=at+Vector3(sin(c)*r1,cos(c)*r1,0);var centre:Vector3=at+Vector3(0,0,side*radius*.25)
			if side>0:b.triangle(second,first,centre,material)
			else:b.triangle(first,second,centre,material)

func _decorate_secret_level(b:RefCounted,kind:String,level:int,glow:Material) -> void:
	# Each character/level pair has its own authored mesh and physical treasure ID.
	if level==0:
		for side in [-1.0,1.0]:
			for z in [-2.0,-22.0]:
				b.armor(Vector3(side*8.4,4,z),Vector3(1.5,8,1.4),materials.pale,.82)
				if kind=="gargoyle":
					b.cylinder(Vector3(side*7.0,5.2,z),.8,1.2,materials.gold,.55,Vector3.ZERO,10)
					b.sphere(Vector3(side*7.0,4.5,z),Vector3.ONE*.25,glow)
				elif kind=="witch":
					for shelf in range(4):
						b.box(Vector3(side*7.0,1.1+shelf*.9,z),Vector3(1.5,.12,1.3),materials.gold)
						for book in range(4):b.box(Vector3(side*7.0+(book-1.5)*.25,1.4+shelf*.9,z),Vector3(.16,.55,.8),glow if book%2 else materials.pale)
	else:
		var accent:Material=materials.teal if level==1 else materials.violet
		for side in [-1.0,1.0]:
			for z in [-4.0,-12.0,-20.0]:
				b.cylinder(Vector3(side*9.5,1.4,z),1.4,3,materials.pale,0,Vector3(PI,0,0),5)
				b.ring(Vector3(side*9.5,3.4,z),1.4,.08,accent,Vector3(PI/2,0,.35 if level==1 else -.35))
		if level==1:
			b.ring(Vector3(0,9.4,-12),2.7,.12,materials.gold,Vector3(PI/2,0,0))
			_star(b,Vector3(0,9.4,-12),1.2,glow)
		else:
			b.ring(Vector3(0,8.6,-12),3.2,.13,accent,Vector3(PI/2,0,0))
			b.ring(Vector3(0,8.6,-12),2.6,.04,materials.gold,Vector3(PI/2,0,0))
			for star in range(5):_star(b,Vector3((star-2)*1.3,7.6+sin(star)*.4,-12),.35,glow)


func _build_sky_props() -> void:
	# Decorative meshes stay outside the playable corridor and never own collision.
	for index in range(6):
		var g=Geo.new();var colour:Material=materials[["pink","teal","roof"][index%3]]
		g.sphere(Vector3.ZERO,Vector3(2.6,3.1,2.6),colour,20)
		g.ring(Vector3(0,-.25,0),1.28,.075,materials.gold)
		for side in [-1.0,1.0]:g.cylinder(Vector3(side*.42,-1.8,0),.035,1.6,materials.gold)
		g.armor(Vector3(0,-2.35,0),Vector3(1.15,.62,.86),materials.pale,.92)
		var balloon:Node3D=g.build();balloon.position.x=(-1 if index%2 else 1)*(16+index%3*7)
		balloon.set_meta("index",index);add_child(balloon);sky_props.append(balloon)
	for i in range(6):
		var g=Geo.new()
		g.triangle(Vector3.ZERO,Vector3(-.75,.22,.1),Vector3(-.22,.04,-.12),materials.cloud)
		g.triangle(Vector3.ZERO,Vector3(.22,.04,-.12),Vector3(.75,.22,.1),materials.cloud)
		var bird:Node3D=g.build();add_child(bird);sky_birds.append(bird)
