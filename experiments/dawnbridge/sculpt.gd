extends RefCounted

static func cel(tint: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	paint.roughness = 1.0
	return paint

static func illustration(tint:Color,satin:=.40) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=preload("res://art/character_paint.gdshader")
	m.set_shader_parameter("pigment",tint)
	m.set_shader_parameter("satin",satin)
	return m

static func solid(parent: Node3D, mesh: Mesh, pos: Vector3, paint: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.position = pos
	model.material_override = paint
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(model)
	return model

static func pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

static func pill(parent: Node3D, pos: Vector3, radii: Vector3, paint: Material) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 1
	m.height = 2
	m.radial_segments = 26
	m.rings = 14
	var n := solid(parent,m,pos,paint)
	n.scale = radii
	return n

static func block(parent: Node3D, pos: Vector3, size: Vector3, paint: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return solid(parent,m,pos,paint)

static func taper(parent: Node3D,pos: Vector3,h: float,lower: float,upper: float,paint: Material,sides:=12) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.radial_segments = sides
	m.rings=1
	m.top_radius=upper
	m.bottom_radius=lower
	m.height=h
	return solid(parent,m,pos,paint)

static func link(parent: Node3D,a: Vector3,b: Vector3,r1:float,r2:float,paint:Material,sides:=10) -> MeshInstance3D:
	var n := taper(parent,(a+b)*0.5,a.distance_to(b),r1,r2,paint,sides)
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return n

static func plate(parent: Node3D, pts: Array[Vector3], paint: Material, origin:=Vector3.ZERO) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,pts.size()-1):
		for j: int in [0,i,i+1,0,i+1,i]:
			st.add_vertex(pts[j])
	st.generate_normals()
	return solid(parent,st.commit(),origin,paint)

class Player:
	extends Node3D
	const C=preload("res://sculpt.gd")
	var hero_id:=0
	var hips:Node3D
	var spine:Node3D
	var legs:Array[Node3D]=[]
	var knees:Array[Node3D]=[]
	var ankles:Array[Node3D]=[]
	var arms:Array[Node3D]=[]
	var elbows:Array[Node3D]=[]
	var tails:Array[Node3D]=[]
	var tick:=0.0
	var stride:=0.0
	var plant_duty:=.56
	var stride_plant:=OS.get_environment("DAWN_FOOT_PLANT")=="1"
	var coat:=0.0
	var landing:=0.0
	var was_airborne:=false
	var cloth_material:ShaderMaterial
	var cape_finish:ShaderMaterial
	var cape_sway:=0.0
	var cape_lift:=0.0
	var cape_recoil:=0.0
	var right_weapon:Node3D
	var left_guard:Node3D
	var head_pivot:Node3D
	var reference_skin
	var reference_source:Node3D

	func assemble(id:int) -> void:
		hero_id = id
		var gold:=C.illustration(Color("#dfa45b"))
		var brass:=C.illustration(Color("#ffda96"))
		var pure:=C.illustration(Color("#fff0d0"),.07)
		var shadow:=C.illustration(Color("#25233e"))
		var skin:=C.illustration([Color("#df9873"),Color("#789986"),Color("#e5ab98")][id],.1)
		var cheek:=C.illustration([Color("#c97669"),Color("#777e77"),Color("#cf838d")][id],.07)
		var iris:=C.illustration([Color("#41748b"),Color("#b29b52"),Color("#167c89")][id],.50)
		var armor:=C.illustration([Color("#3c6b96"),Color("#58766e"),Color("#624182")][id])
		var edge:=C.illustration([Color("#83b2ce"),Color("#a9b6a1"),Color("#ab81c1")][id])
		var mantle:=C.illustration([Color("#b63e55"),Color("#6c3b7a"),Color("#804495")][id])
		var deep:=C.illustration([Color("#763046"),Color("#492e5b"),Color("#492b65")][id])
		var gem:=C.illustration(Color("#6ef7ed"))
		var candidate:=id==0 and ResourceLoader.exists("res://art/sculpt/knight_cuirass.glb") and OS.get_environment("MYSTIC_KNIGHT_SCULPT")!="0"
		var forged:=candidate and OS.get_environment("DAWN_REFERENCE_ART")!="0"
		var wide:float= [1.0,1.31,.84][id]
		hips=C.pivot(self,Vector3(0,.88,0))
		spine=C.pivot(hips,Vector3.ZERO)
		C.pill(hips,Vector3.ZERO,Vector3(.285*wide,.21,.22),shadow)
		if not candidate: C.pill(spine,Vector3(0,.33,0),Vector3(.38*wide,.43,.265),armor)
		if candidate:
			add_sculpt(spine,"res://art/sculpt/knight_cuirass.glb")
		elif id==0:
			var chest:=C.pill(spine,Vector3(0,.38,-.115),Vector3(.33,.267,.188),gold)
			C.pill(spine,chest.position-Vector3(0,-.006,.022),Vector3(.315,.244,.183),armor)
			# Decorative ridges stand proud of the shell, rather than sharing its surface.
			C.link(spine,Vector3(-.146,.518,-.307),Vector3(0,.469,-.349),.014,.013,edge,8)
			C.link(spine,Vector3(.146,.518,-.307),Vector3(0,.469,-.349),.014,.013,edge,8)
			C.block(spine,Vector3(0,.403,-.333),Vector3(.064,.064,.036),gem).rotation_degrees.z=45
		elif id==1:
			for sign in [-1,1]:
				C.pill(spine,Vector3(.23*sign,.405,-.128),Vector3(.28,.193,.212),edge)
			for i in range(3):
				C.pill(spine,Vector3(0,.117+i*.087,-.243),Vector3(.205+i*.025,.062,.073),edge)
		else:
			C.pill(spine,Vector3(0,.39,-.105),Vector3(.255,.26,.192),deep)
			for sign in [-1,1]:
				C.link(spine,Vector3(sign*.23,.56,-.28),Vector3(sign*.083,.197,-.315),.020,.014,gold)
				C.plate(spine,[Vector3(sign*.26,.53,-.237),Vector3(sign*.11,.42,-.317),Vector3(sign*.107,.17,-.27),Vector3(sign*.23,.32,-.283)],mantle)
		C.taper(spine,Vector3(0,.045,0),.09,.31*wide,.30*wide,gold if id!=1 else mantle,10).scale.z=.75
		C.block(spine,Vector3(0,.045,-.257),Vector3(.13,.11,.055),gold).rotation_degrees.z=45
		C.block(spine,Vector3(0,.045,-.29),Vector3(.07,.07,.04),dark(id)).rotation_degrees.z=45
		var head:=C.pivot(spine,Vector3(0,.79,0))
		head_pivot=head
		if candidate:
			add_sculpt(head,"res://art/sculpt/knight_head.glb")
		else:
			var face_w:float= [.274,.316,.236][id]
			var face_h:float= [.288,.258,.275][id]
			C.pill(head,Vector3(0,.124,0),Vector3(face_w,face_h,.240),skin)
			C.pill(head,Vector3(0,.019,-.083),Vector3(face_w*.87,.159 if id==1 else .127,.191),skin)
			for sign in [-1,1]:
				C.pill(head,Vector3(face_w*.62*sign,.057,-.165),Vector3(.083,.049,.042),cheek).rotation.z=sign*.27
				C.pill(head,Vector3(face_w*.46*sign,.158,-.211),Vector3(.084,.056,.041),shadow).rotation.z=sign*.12
				C.pill(head,Vector3(face_w*.46*sign,.158,-.221),Vector3(.076,.046,.044),pure).rotation.z=sign*.12
				C.pill(head,Vector3(face_w*.46*sign+.013,.158,-.255),Vector3(.038,.041,.024),iris)
				C.pill(head,Vector3(face_w*.46*sign+.016,.158,-.271),Vector3(.019,.030,.012),shadow)
				C.pill(head,Vector3(face_w*.46*sign+.005,.175,-.281),Vector3(.010,.010,.005),pure)
				C.pill(head,Vector3(face_w*.46*sign,.224,-.224),Vector3(.091,.022 if id==2 else .030,.037),shadow).rotation.z=(.22 if id==0 else .34)*sign
			C.pill(head,Vector3(0,.093,-.251),Vector3(.067 if id==1 else .047,.047,.065),skin)
			if id==1:
				C.pill(head,Vector3(0,.016,-.232),Vector3(.193,.092,.087),skin)
				C.pill(head,Vector3(0,-.007,-.294),Vector3(.139,.035,.028),deep).rotation.z=.19
				for sign in [-1,1]:
					C.taper(head,Vector3(sign*.096,.006,-.314),.098,.035,.001,pure,8).rotation.z=sign*-.12
			else:
				C.pill(head,Vector3(.045,.013,-.259),Vector3(.068,.019,.013),deep).rotation.z=.24
				C.pill(head,Vector3(.048,.016,-.269),Vector3(.046,.007,.005),pure).rotation.z=.24

		for sign in [-1,1]:
			var leg:=C.pivot(hips,Vector3(sign*.18*wide,-.005,0))
			legs.append(leg)
			if forged:
				var tasset:=add_sculpt(leg,"res://art/sculpt/knight_tasset.glb")
				tasset.scale.x=-sign if sign<0 else 1
			else:
				C.pill(leg,Vector3(0,-.19,0),Vector3(.151*wide,.26,.145),shadow)
				C.taper(leg,Vector3(0,-.19,0),.28,.13*wide,.185*wide,armor,8)
			var knee:=C.pivot(leg,Vector3(0,-.39,0))
			knees.append(knee)
			if forged:
				add_sculpt(knee,"res://art/sculpt/knight_greave.glb")
			else:
				if id!=2: C.pill(knee,Vector3(0,-.01,-.045),Vector3(.142*wide,.14,.14),gold if id==0 else edge)
				else: C.taper(knee,Vector3(0,-.043,0),.054,.118,.126,gold,14)
				C.pill(knee,Vector3(0,-.20,0),Vector3(.122*wide,.20,.12),armor)
			if id==0:
				var ankle:=C.pivot(knee,Vector3(0,-.37,0))
				ankles.append(ankle)
				if forged:
					add_sculpt(ankle,"res://art/sculpt/knight_boot.glb")
				else:
					C.pill(ankle,Vector3(0,.0,-.072),Vector3(.137,.081,.204),armor)
					C.pill(ankle,Vector3(0,-.039,-.086),Vector3(.145,.053,.212),shadow)
					C.link(ankle,Vector3(-.101,.034,-.176),Vector3(.101,.034,-.176),.016,.016,edge,8)
			else:
				C.pill(knee,Vector3(0,-.381,-.078),Vector3(.148*wide,.105,.222),deep if id==2 else edge)
			var arm:=C.pivot(spine,Vector3(sign*.37*wide,.55,0))
			arms.append(arm)
			if forged:
				var pauldron:=add_sculpt(arm,"res://art/sculpt/knight_fitted_shoulder.glb")
				pauldron.scale.x=sign
				pauldron.position.x=-.047*sign
				pauldron.rotation.z=-.12*sign
			elif candidate:
				var pauldron:=add_sculpt(arm,"res://art/sculpt/knight_pauldron.glb")
				pauldron.scale.x=sign
				pauldron.rotation.z=.32*sign
			else:
				C.pill(arm,Vector3(sign*.043,-.062,0),Vector3(.215*wide,.164,.218),gold if id==0 else armor)
				C.pill(arm,Vector3(sign*.057,-.03,.004),Vector3(.196*wide,.151,.209),armor)
				C.pill(arm,Vector3(sign*.063,-.009,-.034),Vector3(.135*wide,.105,.172),edge if id!=2 else mantle)
				if id==0 or id==2:
					C.pill(arm,Vector3(sign*.11,-.138,.079),Vector3(.133,.047,.136),gold)
			if forged: add_sculpt(arm,"res://art/sculpt/knight_sleeve.glb")
			else: C.pill(arm,Vector3(0,-.245,0),Vector3(.11*wide,.19,.108),armor)
			var elbow:=C.pivot(arm,Vector3(0,-.32,0))
			elbows.append(elbow)
			if forged: add_sculpt(elbow,"res://art/sculpt/knight_vambrace.glb")
			else:
				C.pill(elbow,Vector3(0,-.11,0),Vector3(.113*wide if id!=1 else .215,.174,.121*wide),armor)
				C.taper(elbow,Vector3(0,-.177,0),.05,.123*wide,.123*wide,gold if id!=1 else edge,10)
				C.pill(elbow,Vector3(0,-.228,0),Vector3(.103*wide,.123,.111*wide),skin if id==1 else shadow)
		if id == 0:
			if not candidate:
				# Rear silhouette: open helm sides, side plume and cut red cape.
				C.pill(head,Vector3(0,.32,.025),Vector3(.306,.182,.277),edge)
				C.link(head,Vector3(-.269,.266,-.037),Vector3(-.177,.294,-.214),.032,.032,gold)
				C.link(head,Vector3(.269,.266,-.037),Vector3(.177,.294,-.214),.032,.032,gold)
				C.pill(head,Vector3(-.073,.305,-.215),Vector3(.126,.071,.065),C.illustration(Color("#693d30"),.20)).rotation.z=.38
				C.pill(head,Vector3(0,.15,.14),Vector3(.30,.267,.166),armor)
				for sign in [-1,1]:
					C.pill(head,Vector3(.246*sign,.135,.015),Vector3(.086,.23,.204),armor)
					C.pill(head,Vector3(.303*sign,.193,0),Vector3(.029,.091,.091),gold)
				C.block(head,Vector3(0,.318,-.235),Vector3(.26,.052,.073),shadow)
				for x in [-.11,0.0,.11]:
					var notch:=C.block(head,Vector3(x,.356,-.242),Vector3(.035,.10,.032),shadow)
					notch.rotation.z=x
				var plume:=C.pivot(head,Vector3(0,.46,0))
				C.pill(plume,Vector3(-.105,.10,.14),Vector3(.13,.135,.285),mantle).rotation.x=.26
				C.pill(plume,Vector3(-.206,.072,.31),Vector3(.111,.094,.229),deep).rotation.y=-.46
				C.pill(plume,Vector3(-.31,.028,.407),Vector3(.072,.064,.107),mantle)
				C.pill(plume,Vector3(-.243,.13,.247),Vector3(.10,.084,.162),mantle).rotation.z=-.40
			var cape:=C.pivot(spine,Vector3(0,.62,.214))
			if candidate:
				make_cape(cape)
			else:
				C.plate(cape,[Vector3(-.26,0,0),Vector3(.26,0,0),Vector3(.41,-.83,.29),Vector3(.14,-1.02,.32),Vector3(-.08,-.92,.30),Vector3(-.41,-.91,.28)],gold)
				C.plate(cape,[Vector3(-.24,0,.008),Vector3(.24,0,.008),Vector3(.38,-.80,.302),Vector3(.14,-.97,.337),Vector3(-.08,-.879,.316),Vector3(-.38,-.867,.294)],mantle)
				C.plate(cape,[Vector3(0,-.36,.135),Vector3(.067,-.48,.188),Vector3(.0,-.61,.236),Vector3(-.075,-.48,.195)],brass)
				for i in range(3):
					var x:=(-1+i)*.109
					C.plate(cape,[Vector3(x-.020,-.026,.027),Vector3(x+.028,-.038,.029),Vector3(x+.056,-.67,.274),Vector3(x+.017,-.75,.291)],deep)
			tails.append(cape)
			var shield:=C.pivot(elbows[0],Vector3(-.136,-.15,.085))
			if forged:
				left_guard=shield
				add_sculpt(shield,"res://art/sculpt/knight_shield.glb")
				shield.rotation.y=-.61
				shield.rotation.z=-.12
			else:
				var pts:Array[Vector3]=[Vector3(-.25,.28,0),Vector3(0,.37,0),Vector3(.25,.28,0),Vector3(.20,-.13,0),Vector3(0,-.39,0),Vector3(-.20,-.13,0)]
				C.plate(shield,pts,gold)
				var center:Array[Vector3]=[]
				for p in pts: center.append(p*.81+Vector3(0,0,.02))
				C.plate(shield,center,armor)
				C.plate(shield,[Vector3(0,.21,.03),Vector3(.061,.066,.036),Vector3(.155,.04,.037),Vector3(.053,-.019,.036),Vector3(0,-.20,.04),Vector3(-.056,-.026,.034),Vector3(-.15,.036,.034),Vector3(-.056,.067,.032)],brass)
			var sword:=C.pivot(elbows[1],Vector3(.015,-.24,.05))
			sword.rotation.x=.4
			if forged:
				right_weapon=sword
				add_sculpt(sword,"res://art/sculpt/knight_blade.glb")
			else:
				C.link(sword,Vector3(0,0,-.10),Vector3(0,0,.18),.053,.047,gold)
				C.link(sword,Vector3(-.155,0,.152),Vector3(.155,0,.152),.05,.05,brass)
				C.plate(sword,[Vector3(-.075,0,.19),Vector3(.075,0,.19),Vector3(.065,.02,.69),Vector3(0,.025,.86),Vector3(-.07,.028,.69)],edge)
		elif id == 1:
			for sign in [-1,1]:
				C.pill(head,Vector3(sign*.36,.17,.043),Vector3(.15,.14,.11),edge).rotation.z=sign*.54
				C.link(head,Vector3(sign*.22,.28,.077),Vector3(sign*.30,.53,.13),.121,.085,gold)
				C.link(head,Vector3(sign*.30,.53,.13),Vector3(sign*.18,.65,.07),.086,.046,gold)
				C.link(head,Vector3(sign*.18,.65,.07),Vector3(sign*.085,.575,-.035),.047,.01,pure)
				var wing:=C.pivot(spine,Vector3(sign*.33,.48,.20))
				var a:=Vector3(0,0,0)
				var b:=Vector3(sign*.36,.61,.06)
				var c:=Vector3(sign*.70,.68,.07)
				var d:=Vector3(sign*.94,.34,.138)
				var e:=Vector3(sign*.91,-.39,.23)
				var f:=Vector3(sign*.67,-.13,.227)
				var g:=Vector3(sign*.47,-.36,.18)
				C.plate(wing,[a,b,c,d,e,f,g,Vector3(sign*.22,-.16,.06)],mantle)
				for tip:Vector3 in [c,e,f,g]:
					C.link(wing,b,tip,.06,.012,edge)
				C.link(wing,a,b,.10,.065,armor)
				tails.append(wing)
			C.plate(spine,[Vector3(-.21,0,.242),Vector3(.21,0,.242),Vector3(.14,-.48,.283),Vector3(0,-.59,.29),Vector3(-.16,-.45,.266)],mantle)
		else:
			C.pill(head,Vector3(0,.235,.128),Vector3(.294,.258,.204),pure)
			for sign in [-1,1]:
				C.pill(head,Vector3(sign*.217,.171,-.065),Vector3(.081,.184,.133),pure).rotation.z=sign*.25
				C.pill(head,Vector3(sign*.238,-.021,-.041),Vector3(.022,.048,.022),gold)
			C.pill(head,Vector3(.069,.307,-.205),Vector3(.173,.056,.079),pure).rotation.z=.24
			var hat:=C.pivot(head,Vector3(0,.34,0))
			hat.rotation.z=-.15
			C.pill(hat,Vector3(0,0,0),Vector3(.585,.055,.426),gold)
			C.pill(hat,Vector3(0,.028,0),Vector3(.566,.058,.412),deep)
			C.pill(hat,Vector3(.30,.06,-.133),Vector3(.238,.047,.28),mantle).rotation.z=.19
			C.taper(hat,Vector3(0,.184,.019),.34,.266,.134,mantle,12)
			C.taper(hat,Vector3(-.060,.362,.04),.23,.143,.067,armor,10).rotation.z=.62
			C.taper(hat,Vector3(-.175,.42,.049),.24,.074,.005,armor,8).rotation.z=1.32
			C.taper(hat,Vector3(0,.086,.018),.058,.251,.249,gold,12)
			var braid:=C.pivot(head,Vector3(-.229,.043,.144))
			for i in range(6):
				C.pill(braid,Vector3(.044*sin(i*1.7)-i*.021,-.126*i,-.057*i),Vector3(.105-.008*i,.103-.004*i,.097-.006*i),pure).rotation.z=.42*(-1 if i%2==0 else 1)
			tails.append(braid)
			for sign in [-1,1]:
				var front:=C.pivot(spine,Vector3(sign*.13,.021,-.205))
				C.plate(front,[Vector3(-.12,0,0),Vector3(.12,0,0),Vector3(sign*.19,-.65,.02),Vector3(sign*.27,-.68,.088),Vector3(sign*.27,-.20,.015)],gold)
				C.plate(front,[Vector3(-.098,-.03,-.009),Vector3(.098,-.03,-.009),Vector3(sign*.186,-.604,.00),Vector3(sign*.237,-.643,.064),Vector3(sign*.242,-.201,.009)],mantle)
				var skirt:=C.pivot(spine,Vector3(sign*.105,.04,.12))
				C.plate(skirt,[Vector3(-.19,0,0),Vector3(.19,0,0),Vector3(.24,-.74,.28),Vector3(-.22,-.85,.27)],gold)
				C.plate(skirt,[Vector3(-.17,0,.009),Vector3(.17,0,.009),Vector3(.215,-.704,.28),Vector3(-.196,-.809,.29)],deep)
				tails.append(skirt)
			var staff:=C.pivot(elbows[1],Vector3(.08,-.19,.02))
			staff.rotation.x=.36
			C.link(staff,Vector3(0,-.34,0),Vector3(0,1.15,0),.043,.045,gold)
			C.pill(staff,Vector3(0,1.12,0),Vector3(.115,.157,.1),gem)
			for sign in [-1,1]:
				C.link(staff,Vector3(0,.99,0),Vector3(sign*.19,1.12,0),.049,.03,gold)
				C.link(staff,Vector3(sign*.19,1.12,0),Vector3(sign*.06,1.29,0),.03,.01,brass)

		if id==0 and forged and OS.get_environment("DAWN_RECONSTRUCTION")=="1":
			install_reference_skin()

	func install_reference_skin()->void:
		var asset:PackedScene=load("res://art/sculpt/knight-reconstructed.glb")
		if not asset: return
		var original_meshes:Array[Node]=find_children("*","MeshInstance3D",true,false)
		reference_source=asset.instantiate()
		add_child(reference_source)
		var skeletons:Array[Node]=reference_source.find_children("*","Skeleton3D",true,false)
		if skeletons.size()!=1:
			reference_source.queue_free()
			return
		reference_skin=preload("res://visual_retarget.gd").new()
		var map:Dictionary={"Pelvis":hips,"Chest":spine,"Head":head_pivot,"CapeRoot":spine,"CapeHem":tails[0]}
		# Blender rig uses geometric side names relative to the subject.
		for i in range(2):
			var side:="L" if i==0 else "R"
			map["UpperArm"+side]=arms[i]
			map["LowerArm"+side]=elbows[i]
			map["Hand"+side]=elbows[i]
			map["UpperLeg"+side]=legs[i]
			map["LowerLeg"+side]=knees[i]
			map["Foot"+side]=ankles[i]
		if not reference_skin.bind(self,skeletons[0],map):
			reference_source.queue_free()
			reference_skin=null
			return
		for m:Node in original_meshes:
			if not (left_guard.is_ancestor_of(m) or right_weapon.is_ancestor_of(m)): m.hide()
		var material:=ShaderMaterial.new()
		material.shader=preload("res://art/reconstructed_fabric.gdshader")
		for m:Node in reference_source.find_children("*","MeshInstance3D",true,false):
			var mesh:=m as MeshInstance3D
			if String(mesh.name).to_lower().contains("woven"):
				cape_finish=material.duplicate() as ShaderMaterial
				cape_finish.set_shader_parameter("cape_pass", true)
				mesh.material_override=cape_finish
				mesh.extra_cull_margin=.32
			else:
				mesh.material_override=material
		reference_skin.apply_pose()

	func add_sculpt(parent:Node3D,asset:String)->Node3D:
		var node:Node3D=load(asset).instantiate()
		parent.add_child(node)
		for child:Node in node.find_children("*","MeshInstance3D",true,false):
			var mesh:=child as MeshInstance3D
			for i in mesh.mesh.get_surface_count():
				var incoming:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
				if not incoming: continue
				var material_name:=incoming.resource_name
				var metallic:=material_name in ["Gold","Steel","Edge"]
				var tint:=C.illustration(incoming.albedo_color,.88 if metallic else .22)
				tint.set_shader_parameter("forged_finish",1.0 if metallic and OS.get_environment("DAWN_REFERENCE_ART")!="0" else 0.0)
				if incoming.vertex_color_use_as_albedo:
					tint.set_shader_parameter("use_sculpt_color",1.)
				mesh.set_surface_override_material(i,tint)
		return node

	func make_cape(root:Node3D)->void:
		var builder:=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for y in range(26):
			for x in range(30):
				for k:int in [0,1,2,2,1,3]:
					var uv:=Vector2(float(x+k%2)/30.,float(y+int(k>=2))/26.)
					builder.set_uv(uv)
					builder.add_vertex(Vector3(uv.x*.8-.4,-uv.y*.84,0.))
		builder.generate_normals()
		builder.index()
		cloth_material=ShaderMaterial.new()
		cloth_material.shader=preload("res://art/cape.gdshader")
		var instance:=C.solid(root,builder.commit(),Vector3.ZERO,cloth_material)
		instance.extra_cull_margin=1.0

	func dark(i:int)->ShaderMaterial:
		return C.illustration([Color("#37577d"),Color("#4c385b"),Color("#593971")][i])

	func pose(dt:float, speed:float, moving:float, air:float, slide:bool, action:float, vertical_speed:=0.0) -> void:
		tick+=dt
		if hero_id==0 and speed>0.1:
			pose_dawn_guard(dt,speed,moving,air,slide,action,vertical_speed)
			return
		stride+=dt*(8.7+speed*.26)
		var stride_scale:=0.69 if hero_id==1 else .93
		var running:=clampf(speed/8.0,0,1)
		var w:=cos(stride)*running
		var stomp:=absf(sin(stride))*running*(.068 if hero_id==1 else .105)
		var low:= .43 if slide else (.80 if hero_id==1 else .851)
		hips.position.y=lerpf(hips.position.y,low+stomp*(0.25 if air>.03 else 1.0),1.0-exp(-14*dt))
		spine.rotation.x=lerpf(spine.rotation.x,-.17 if running>0.0 else 0.0,dt*8.)
		spine.rotation.y=lerpf(spine.rotation.y,-.40*moving + (.79*sin(action*PI) if action>0.0 else 0.0),minf(1.,dt*13.))
		spine.rotation.z=lerpf(spine.rotation.z,-.17*moving,dt*8.)
		for i in range(2):
			var k:=1.0 if i==0 else -1.0
			var step:=w*k
			legs[i].rotation.x=(step*stride_scale if air<=.03 else -.29*k-.38) if not slide else (.93 if i==0 else -.57)
			knees[i].rotation.x= (maxf(0.0,-step)*1.31 if air<=.03 else .90) if not slide else 1.0
			arms[i].rotation.x= -step*.60 if not slide else -.86
			arms[i].rotation.z=k*.08 + (sin(action *PI)*k*(-.9 if i==0 else -1.1) if action>0.0 else 0.0)
			elbows[i].rotation.x=-.75-.23*step
		coat+=dt*(4.4+speed*.26)
		if cloth_material:
			cloth_material.set_shader_parameter("motion_clock",coat)
			cloth_material.set_shader_parameter("speed_weight",running)
			cloth_material.set_shader_parameter("drift",moving)
			cloth_material.set_shader_parameter("impulse",clampf(air,0.,1.))
		for i in range(tails.size()):
			tails[i].rotation.x= -.12 - running*.22 + sin(coat+.7*i)*.13 - .29*action
			tails[i].rotation.y=sin(coat*.61+i)*.076 + moving*.17
			if hero_id==1:
				tails[i].rotation.y=sin(coat+i*.19)*.20 - (1.0 if i==0 else -1.0)*(.38-minf(air,.38))

	func pose_dawn_guard(dt:float, speed:float, steer:float, air:float, slide:bool, action:float, dy:float)->void:
		var acting=preload("res://knight_acting.gd")
		var cadence:=lerpf(2.10,2.76,clampf((speed-11.0)/11.0,0.0,1.0))
		stride=fposmod(stride+dt*cadence,1.0)
		# A visual step backs up against the approaching stone at road speed.
		# A faster road means a shorter support phase, not an altered motor.
		var half_travel:=.34
		plant_duty=clampf(2.0*half_travel*scale.z*cadence/speed,.065,.27) if stride_plant else .56
		var airborne:=air>.025 or dy>.7
		var rising:=dy>0.0
		var slash:=sin(clampf(1.0-action,0.0,1.0)*PI) if action>0.0 else 0.0
		if was_airborne and not airborne:
			landing=1.0
			if stride_plant: stride=.025 if stride<.25 or stride>=.75 else .525
		was_airborne=airborne
		landing=maxf(0.0,landing-dt*6.0)
		var base:float=acting.hip_at(stride)
		var h:=.50 if slide else (.83 if airborne else base-.105*landing-.055-(.038 if stride_plant else 0.0))
		hips.position.y=lerpf(hips.position.y,h,1.0-exp(-27.0*dt))
		spine.rotation.x=lerpf(spine.rotation.x,-.34 if slide else (-.23+.12*float(airborne and rising)-.23*landing),1.0-exp(-18.0*dt))
		spine.rotation.y=lerpf(spine.rotation.y,-steer*.47+.84*slash,1.0-exp(-24.0*dt))
		spine.rotation.z=lerpf(spine.rotation.z,-steer*.27,1.0-exp(-20.0*dt))
		for i in range(2):
			var key:Vector3=acting.key_at(stride,i)
			if airborne:
				key=Vector3(.88,1.21,-.8) if i==0 else Vector3(.24,.78,-.18)
				if not rising: key=Vector3(.48,.59,-.62) if i==0 else Vector3(-.28,.61,-.49)
			elif slide:
				key=Vector3(.94,1.10,-.57) if i==0 else Vector3(-.40,1.08,-.96)
			if not airborne and not slide:
				var gait:=fposmod(stride+float(i)*.5,1.0)
				var on_ground:=gait<plant_duty
				var swing_phase:=clampf((gait-plant_duty)/(1.0-plant_duty),0.0,1.0)
				var plant_first:=half_travel if stride_plant else .28
				var plant_last:=-half_travel if stride_plant else -.27
				var lead:=lerpf(plant_first,plant_last,gait/plant_duty) if on_ground else lerpf(plant_last,plant_first,smoothstep(0.0,1.0,swing_phase))
				var lift:=0.0 if on_ground else sin(PI*swing_phase)*(.29 if stride_plant else .235)
				point_boot(i,lead,.095+lift,steer)
				if stride_plant and not on_ground:
					ankles[i].rotation.x+=sin(TAU*swing_phase)*.19
			else:
				legs[i].rotation.x=lerpf(legs[i].rotation.x,key.x,1.0-exp(-38.0*dt))
				legs[i].rotation.z=lerpf(legs[i].rotation.z,-steer*(.12 if i==0 else .22),1.0-exp(-30.0*dt))
				knees[i].rotation.x=lerpf(knees[i].rotation.x,-key.y,1.0-exp(-38.0*dt))
				ankles[i].rotation.x=lerpf(ankles[i].rotation.x,-.18,1.0-exp(-22.0*dt))
			arms[i].rotation.x=lerpf(arms[i].rotation.x,key.z-(.70 if i==1 else .16)*slash,1.0-exp(-30.0*dt))
			arms[i].rotation.z=lerpf(arms[i].rotation.z,(-.10 if i==0 else .10)+(1.13 if i==0 else -.99)*slash,1.0-exp(-27.0*dt))
			elbows[i].rotation.x=-.69-.22*absf(key.z)+.34*slash
		if right_weapon:
			right_weapon.rotation.x=lerpf(right_weapon.rotation.x,-.99+.92*slash,1.0-exp(-18.0*dt))
			right_weapon.rotation.y=lerpf(right_weapon.rotation.y,.23-.45*slash,1.0-exp(-18.0*dt))
		coat+=dt*(4.4+speed*.26)
		if cloth_material:
			cloth_material.set_shader_parameter("motion_clock",coat)
			cloth_material.set_shader_parameter("speed_weight",clampf(speed/18.0,0.0,1.0))
			cloth_material.set_shader_parameter("drift",steer)
			cloth_material.set_shader_parameter("impulse",clampf(air,0.0,1.0))
		if cape_finish:
			# Rigid shoulder attachment, delayed red velvet at the lower third.
			# Inputs are existing visual states only. No change to any action/collision.
			cape_sway=lerpf(cape_sway,steer,1.0-exp(-7.5*dt))
			cape_lift=lerpf(cape_lift,(.80 if rising else .30) if airborne else 0.0,1.0-exp(-9.0*dt))
			cape_recoil=lerpf(cape_recoil,clampf(.62*slash+.69*landing,0.0,1.0),1.0-exp(-10.0*dt))
			cape_finish.set_shader_parameter("cloth_clock",coat)
			cape_finish.set_shader_parameter("cloth_speed",clampf((speed-9.0)/12.0,0.23,1.0))
			cape_finish.set_shader_parameter("cloth_sway",cape_sway)
			cape_finish.set_shader_parameter("cloth_lift",cape_lift)
			cape_finish.set_shader_parameter("cloth_recoil",cape_recoil)
		for tail in tails:
			tail.rotation.x=lerpf(tail.rotation.x,-.31-.17*float(airborne)-.15*slash,1.0-exp(-7.0*dt))
			tail.rotation.y=lerpf(tail.rotation.y,steer*.26,1.0-exp(-7.0*dt))
		if reference_skin: reference_skin.apply_pose()

	## Analytical sagittal fit gives a consistent vertical contact during
	## stance. It does not promise no world-space foot skating at top speed.
	func point_boot(i:int,forward:float,elevation:float,steer:float)->void:
		var a:=.39
		var b:=.37
		var down:=maxf(.18,hips.position.y+legs[i].position.y-elevation)
		var distance:=minf(sqrt(down*down+forward*forward),a+b-.001)
		var bend:=-acos(clampf((distance*distance-a*a-b*b)/(2.0*a*b),-1.0,1.0))
		var hip:=atan2(forward,down)-atan2(b*sin(bend),a+b*cos(bend))
		legs[i].rotation.x=hip
		legs[i].rotation.z=-steer*(.065 if i==0 else .11)
		knees[i].rotation.x=bend
		ankles[i].rotation.x=-hip-bend

## Bake rigid scenery nodes by material so each bridge chunk uses a small
## number of draws. Articulated players and moving pickups stay individual.
static func batch_static(root:Node3D) -> void:
	var meshes:Dictionary={}
	for model:Node in root.get_children():
		if not model is MeshInstance3D: continue
		var part:=model as MeshInstance3D
		var material:=part.material_override
		if not meshes.has(material):
			var builder:=SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			meshes[material]=builder
		var local:=part.transform
		meshes[material].append_from(part.mesh,0,local)
		root.remove_child(part)
		part.queue_free()
	for material:Material in meshes:
		var m:ArrayMesh=meshes[material].commit()
		if m and m.get_surface_count():
			solid(root,m,Vector3.ZERO,material)
