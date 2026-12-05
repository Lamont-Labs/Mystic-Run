extends Node3D
## Original, noncolliding cyan ribbons and brass waygates for Aether Glide.
## Input to advance is the ordinary shared course-distance position.
const Glide=preload("res://core/aether_glide.gd")
const Course=preload("res://core/course_profile.gd")
const Geo=preload("res://game/geometry.gd")
const STEP:=2.0
const LINKS:=36
const LOOKAHEAD:=120.0
const OFFSETS:=[0.0,24.0,48.0,72.0]

var links: MultiMeshInstance3D
var gates: Array[MeshInstance3D]=[]
var edge_light: StandardMaterial3D
var crystal: StandardMaterial3D
var gold: StandardMaterial3D
var structure: StandardMaterial3D


func _paint(hex: String, energy: float, unlit: bool=false) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	mat.metallic=.32 if not unlit else 0.0
	mat.roughness=.53
	if energy>0:
		mat.emission_enabled=true
		mat.emission=mat.albedo_color
		mat.emission_energy_multiplier=energy
	if unlit:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func configure() -> void:
	if is_instance_valid(links):return
	edge_light=_paint("73eefa",.42,true)
	crystal=_paint("baeeff",.51)
	gold=_paint("d5a35f",.15)
	structure=_paint("253655",.02)
	var rail:=BoxMesh.new()
	rail.size=Vector3(.12,1.0,.17)
	rail.material=edge_light
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=rail
	multi.instance_count=LINKS*2
	multi.visible_instance_count=0
	multi.custom_aabb=AABB(Vector3(-42,-28,-147),Vector3(84,65,248))
	links=MultiMeshInstance3D.new()
	links.multimesh=multi
	links.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(links)
	var portal:=_gate_mesh(true)
	var skyring:=_gate_mesh(false)
	for index in range(OFFSETS.size()):
		var gate:=MeshInstance3D.new()
		gate.mesh=portal if index==0 or index==OFFSETS.size()-1 else skyring
		gate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gate)
		gates.append(gate)
	hide()


func _gate_mesh(terminal: bool) -> ArrayMesh:
	var design:=Geo.new()
	var span:=4.2
	var height:=4.1 if terminal else 3.8
	for side in [-1.0,1.0]:
		var x:float=float(side)*span
		design.armor(Vector3(x,.65,0),Vector3(.67,1.72,1.05),structure,.83)
		design.armor(Vector3(x,1.72,0),Vector3(.45,.84,.55),gold,.62)
		design.box(Vector3(x,1.25,.31),Vector3(.13,1.78,.08),edge_light)
		design.armor(Vector3(x,2.26,.1),Vector3(.31,.67,.31),crystal,.58)
		for i in range(3):
			var offset:=float(i)*.17
			design.armor(Vector3(x+side*(.24+offset),1.28+offset,.20),Vector3(.24,.57,.26),gold,.72)
		# A sweeping two-tone arch, broken open around the flight line.
		for i in range(7):
			var a:=float(i)/7.0
			var b:=float(i+1)/7.0
			var start:=Vector3(side*lerpf(span,0.0,a),2.3+sin(a*PI*.5)*(height-2.3),0.0)
			var finish:=Vector3(side*lerpf(span,0.0,b),2.3+sin(b*PI*.5)*(height-2.3),0.0)
			var mid:=(start+finish)*.5
			var rise:=finish-start
			var roll:=atan2(rise.y,rise.x)
			design.box(mid,Vector3(start.distance_to(finish)+.018,.14,.17),structure,Vector3(0,0,roll))
			design.box(mid+Vector3(0,.07,.071),Vector3(start.distance_to(finish)+.02,.07,.07),gold,Vector3(0,0,roll))
	if terminal:
		design.armor(Vector3(0,height+.18,0),Vector3(.45,.74,.56),gold,.77)
		design.armor(Vector3(0,height+.27,.14),Vector3(.22,.42,.40),crystal,.64)
	var mesh_instance:=design.build()
	var result:=mesh_instance.mesh as ArrayMesh
	mesh_instance.free()
	return result


func _point(station: float, lateral: float, origin: float) -> Vector3:
	return Vector3(lateral+Course.lateral_at(station,origin),Course.height_at(station)+Glide.height_at(station)+.04,origin-station)


func advance(distance: float, enabled: bool, reduced_motion: bool=false) -> void:
	if not enabled:
		hide()
		return
	if links==null:configure()
	# Include the ending arch until it passes well behind the player.
	var upcoming:=Glide.upcoming_windows(distance-18.0,LOOKAHEAD+18.0)
	if upcoming.is_empty():
		hide()
		return
	show()
	var start:float=upcoming[0].start
	var count:=0
	for side in [-1.0,1.0]:
		for index in range(LINKS):
			var station:=start+float(index)*STEP
			if station<distance-19.0 or station>distance+LOOKAHEAD:continue
			var a:=_point(station,side*3.98,distance)
			var b:=_point(station+STEP,side*3.98,distance)
			var segment:=b-a
			var turn:=Basis(Quaternion(Vector3.UP,segment.normalized()))
			turn=turn.scaled_local(Vector3(1.0,segment.length()+.025,1.0))
			links.multimesh.set_instance_transform(count,Transform3D(turn,(a+b)*.5))
			count+=1
	links.multimesh.visible_instance_count=count
	for index in range(gates.size()):
		var station:=start+float(OFFSETS[index])
		var gate:=gates[index]
		gate.visible=station>=distance-18.0 and station<=distance+LOOKAHEAD
		if gate.visible:
			gate.position=_point(station,0.0,distance)
			gate.rotation.y=atan2(Course.lateral_at(station+1.0,distance)-Course.lateral_at(station-1.0,distance),2.0)
	edge_light.emission_energy_multiplier=.42 if reduced_motion else .43+.075*sin(distance*.26)
