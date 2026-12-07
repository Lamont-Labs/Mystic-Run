extends Node3D

const C=preload("res://sculpt.gd")
const Track=preload("res://castle_route.gd")
const Gesture=preload("res://gesture.gd")
const Tone=preload("res://art/resonance.gd")
const HEROES=["KNIGHT","GARGOYLE","WITCH"]
const EPITHETS=["THE DAWN GUARD","THE STONEHEART","THE MOONWEAVER"]
const ABILITIES=["Dawncleave","Stonebreak","Starcast"]
const COLORS=[Color("#ffe0a7"),Color("#9debd2"),Color("#dcb1fd")]
const STEP:=2.15
const BRIDGE:=7.23
const TILE:=13.0
const CROSS:=0.19
const LOOP:=.40
const STRIKE_OPEN:=.07
const STRIKE_CLOSE:=.22
const STRIKE_REACH:=2.55
const CUE_SECONDS:=.92
var seed_value:=761
var camera:Camera3D
var shadow:MeshInstance3D
var actor
var actor_yaw:=0.0
var hero_id:=0
var plaza:Node3D
var title_stage:Camera3D
var world:Node3D
var bridge:Node3D
var stream:Node3D
var cuts:Array[Node3D]=[]
var rows:Array[Dictionary]=[]
var looming:Array[Node3D]=[]
var gates:Array[Node3D]=[]
var paints:Dictionary={}
var ui:Control
var hud:VBoxContainer
var page:VBoxContainer
var header:Label
var subhead:Label
var desc:Label
var buttons:HBoxContainer
var start_btn:Button
var dist_label:Label
var charm_label:Label
var impact:Label
var pause_btn:Button
var bars:ColorRect
var sky_tint:ColorRect
var scene_vignette:TextureRect
var eye_y:=4.85
var eye_z:=7.0
var aim_y:=1.6
var time:=0.0
var cut_clock:=0.0
var mode:="ready"
var lane:=1
var lane_x:=0.0
var from_x:=0.0
var turn_age:=1.0
var gestures=Gesture.new()
var touch_queue:Array[String]=[]
var course:Array[Dictionary]=Track.schedule()
var next_cue:=0
var current_chapter:=-1
var chapter_label:Label
var physics_tick:=0
var input_trace:Array[Dictionary]=[]
var hit_count:=0
var active_struck:=false
var trail_row_limit:=0
var painted_route := OS.get_environment("DAWN_REFERENCE_ART")!="0"
var deck_materials:Array[ShaderMaterial]=[]
var height:=0.0
var v_up:=0.0
var crouch:=0.0
var swing:=0.0
var swing_lock:=0.0
var flare:=0.0
var shields:=2
var charms:=0
var best:=0
var flash:=0.0
var report:=0.0
var meters:=0.0
var speed:=11.0
var step_index:=0
var strikes:=0
var hit_kind:=0
var score_saved:=false
var ready_fade:=1.0
var voices:Array[AudioStreamPlayer]=[]
var sweep_mesh:MeshInstance3D
var sweep_paint:StandardMaterial3D
var fxs:Array[Dictionary]=[]

func _ready() -> void:
	make_sky()
	for i in range(5):
		var voice:=AudioStreamPlayer.new()
		voice.stream=Tone.voice(i)
		voice.max_polyphony=4
		add_child(voice)
		voices.append(voice)
	make_world()
	make_ui()
	open_roster(0)
	var cfg:=ConfigFile.new()
	if cfg.load("user://dawnbridge-preview.cfg")==OK: best=int(cfg.get_value("records","best",0))

func play_sound(id:int)->void:
	if DisplayServer.get_name()!="headless": voices[id].play()

func cel(key:String, color:String) -> StandardMaterial3D:
	if not paints.has(key):
		paints[key]=C.cel(Color(color))
	return paints[key]

func glow(key:String,col:String) -> StandardMaterial3D:
	var m:=cel(key,col)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func worn_masonry(key:String,dye:Color,rhythm:float)->Material:
	if not paints.has(key):
		var m:=ShaderMaterial.new()
		m.shader=preload("res://art/dawnbridge-stone.gdshader")
		var swatch:=Image.create_empty(2,2,false,Image.FORMAT_RGB8)
		swatch.fill(Color(.60,.60,.60))
		m.set_shader_parameter("painted_stone",ImageTexture.create_from_image(swatch))
		m.set_shader_parameter("dye",dye)
		m.set_shader_parameter("rhythm",rhythm)
		paints[key]=m
		deck_materials.append(m)
	return paints[key]

func make_sky()->void:
	var layer:=CanvasLayer.new()
	layer.layer=-5
	add_child(layer)
	var fill:=ColorRect.new()
	fill.color=Color("#7f6f86")
	fill.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(fill)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var plate:=TextureRect.new()
	plate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists("res://art/dawn.jpg"):
		plate.texture=load("res://art/dawn.jpg")
	sky_tint=ColorRect.new()
	sky_tint.color=Color(0.18,0.105,0.32,.14)
	sky_tint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(sky_tint)
	sky_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ambient:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_CANVAS
	env.background_canvas_max_layer=-4
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(0.75,0.66,0.95)
	env.ambient_light_energy=.69
	ambient.environment=env
	add_child(ambient)
	var key:=DirectionalLight3D.new()
	key.light_color=Color("#ffe0ab")
	key.light_energy=1.12
	key.rotation_degrees=Vector3(-41,-34,0)
	add_child(key)
	var bounce:=DirectionalLight3D.new()
	bounce.light_color=Color("#8bacc8")
	bounce.light_energy=.45
	bounce.rotation_degrees=Vector3(-27,130,0)
	add_child(bounce)

func make_world()->void:
	camera=Camera3D.new()
	camera.fov=58
	camera.near=.1
	camera.far=195
	add_child(camera)
	camera.make_current()
	world=C.pivot(self,Vector3.ZERO)
	bridge=C.pivot(world,Vector3.ZERO)
	stream=C.pivot(world,Vector3.ZERO)
	plaza=C.pivot(self,Vector3.ZERO)
	for i in range(18):
		var part:=C.pivot(bridge,Vector3.ZERO)
		build_tile(part,i)
		C.batch_static(part)
		cuts.append(part)
	for i in range(8):
		var tower:=C.pivot(world,Vector3.ZERO)
		build_tower(tower,i)
		C.batch_static(tower)
		looming.append(tower)
	for i in range(Track.CHAPTER_NAMES.size()):
		var gate:=C.pivot(bridge,Vector3.ZERO)
		build_gate(gate,i)
		C.batch_static(gate)
		gates.append(gate)
	var cream:=cel("plazacream","#746487")
	var base:=cel("plazabase","#463654")
	var gold:=cel("trim","#d6ab72")
	C.taper(plaza,Vector3(0,-.34,0),.62,4.63,4.45,base,14)
	C.taper(plaza,Vector3(0,-.087,0),.16,4.5,4.5,gold,14)
	C.taper(plaza,Vector3(0,-.045,0),.105,4.46,4.46,cream,14)
	C.taper(plaza,Vector3(0,.009,0),.013,1.44,1.44,gold,12)
	C.taper(plaza,Vector3(0,.019,0),.012,1.38,1.38,base,12)
	for i in range(12):
		var an:=i*TAU/12.0
		var p:=Vector3(cos(an)*3.95,.05,sin(an)*3.95)
		C.block(plaza,p,Vector3(.105,.10,.105),glow("lamp","#ffd18e")).rotation.y=an
	var sm:=StandardMaterial3D.new()
	sm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color=Color(.09,.04,.20,.42)
	shadow=C.taper(self,Vector3.ZERO,.01,.48,.48,sm,18)
	shadow.scale.z=.85
	make_sweep()

func build_gate(gate:Node3D, chapter:int)->void:
	if painted_route:
		var stone_cut=preload("res://architecture.gd")
		stone_cut.portal(gate,chapter,cel("carved-pier-deep","#55475d"),
			worn_masonry("portal moonstone",Color("#c2adb3"),.213),
			cel("carved-portal-edge","#bd9b89"),cel("inlaid-dusk-brass","#d2aa74"))
		return
	# Hand-built landmark silhouettes outside the lane clearance envelope.
	var stone:Material=worn_masonry("arch stone",Color("#978b9b"),.40) if painted_route else cel("gate stone","#747587")
	var dark:=cel("gate shadow","#46455b")
	var relief:=cel("gate trim","#9b93a0")
	var cloth:=cel("gate banner","#873c4a" if chapter%2==0 else "#426471")
	var gold:=glow("gate gold","#deac67")
	var peak:=6.3+float(chapter%3)*.33
	for side in [-1.0,1.0]:
		var x:float=side*3.94
		C.block(gate,Vector3(x,2.29,0),Vector3(.79,4.6,1.05),stone)
		for y in [.42,1.02,4.38,4.62]:
			C.block(gate,Vector3(x,y,0),Vector3(.97,.17,1.20),relief)
		C.block(gate,Vector3(x-side*.43,2.8,.31),Vector3(.12,1.54,.08),dark)
		C.plate(gate,[Vector3(x-.22,3.84,.59),Vector3(x+.22,3.84,.59),Vector3(x+.22,2.99,.59),Vector3(x,2.70,.59),Vector3(x-.22,2.99,.59)],cloth)
		C.block(gate,Vector3(x,3.36,.603),Vector3(.137,.137,.024),gold).rotation.z=PI/4.0
		var points:Array[Vector3]=[Vector3(x,4.57,0),Vector3(side*3.19,5.40,0),Vector3(side*2.20,5.93,0),Vector3(side*1.04,peak-.27,0),Vector3(0,peak,0)]
		for i in range(points.size()-1):
			C.link(gate,points[i],points[i+1],.34,.37,stone,6)
			C.link(gate,points[i]+Vector3(0,-.18,.17),points[i+1]+Vector3(0,-.18,.17),.082,.088,relief,6)
	C.taper(gate,Vector3(0,peak+.091,.07),.66,.26,.07,relief,5)

func make_sweep()->void:
	sweep_paint=StandardMaterial3D.new()
	sweep_paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	sweep_paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	sweep_paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	var surf:=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(18):
		for pick:int in [0,1,2,2,1,3]:
			var k:=i+(1 if pick>=2 else 0)
			var q:=float(k)/18.
			var angle:=lerpf(-1.02,1.82,q)
			var side:=1 if (pick%2)==0 else -1
			var r:=1.04+.23*side*sin(PI*q)
			surf.add_vertex(Vector3(r*sin(angle),.46*sin(angle*.7),-r*cos(angle)))
	sweep_mesh=C.solid(self,surf.commit(),Vector3.ZERO,sweep_paint)
	sweep_mesh.hide()

func build_tile(p:Node3D,n:int)->void:
	var core:=cel("slatecore","#554d77")
	var bind:=cel("trim","#d6ab72")
	var bezel:=cel("bezel","#a292b4")
	var grout:=cel("grout","#504568")
	var tile_a:=cel("tile_a","#a9a2bd")
	var tile_b:=cel("tile_b","#b7aabe")
	var tile_c:=cel("tile_c","#9e9ab7")
	var gold:=cel("veins","#c2a58d")
	C.block(p,Vector3(0,-.64,-TILE*.5),Vector3(BRIDGE,1.07,TILE-.03),core)
	C.block(p,Vector3(0,-.16,-TILE*.5),Vector3(BRIDGE+.18,.27,TILE-.02),bezel)
	C.block(p,Vector3(0,-.035,-TILE*.5),Vector3(BRIDGE-.07,.04,TILE-.014),grout)
	for sign in [-1,1]:
		var x:float=sign*(BRIDGE*.5-.23)
		C.block(p,Vector3(x,.025,-TILE*.5),Vector3(.06,.06,TILE-.011),bind)
		C.block(p,Vector3(sign*3.55,-.393,-TILE*.5),Vector3(.125,.12,TILE-.052),bind)
		for z in [2.6,8.85]:
			C.taper(p,Vector3(sign*3.45,.33,-z),.66,.38,.33,core,8)
			C.taper(p,Vector3(sign*3.45,.66,-z),.12,.39,.25,bind,8)
			var l:=C.taper(p,Vector3(sign*3.45,.98,-z),.56,.20,.018,glow("lamp","#ffd18e"),4)
			l.rotation.y=.78
			C.pill(p,Vector3(sign*3.45,.70,-z),Vector3(.26,.059,.26),bind)
	if painted_route:
		var surface:=worn_masonry("patina of the dawnbridge",Color("#c8b8c4"),.19)
		C.block(p,Vector3(0,-.018,-TILE*.5),Vector3(7.10,.039,TILE),surface)
	else:
		for k in range(5):
			for l in range(5):
				var cell_x:= -2.75+(l*1.375)
				var cell_z:= -(k+.5)*TILE/5.0
				var palette:=[tile_a,tile_b,tile_c]
				C.block(p,Vector3(cell_x,-.018,cell_z),Vector3(1.358,.039,TILE/5.0-.037),palette[posmod(13*n+k*2+l*3+(k*l),3)])
	for l in [-1.0,1.0]:
		C.block(p,Vector3(l*1.03,.004,-TILE*.5),Vector3(.03,.006,TILE-.04),gold)
	for z_i in range(3):
		var z:float=-(z_i+.55)*4.22
		var n0:=C.block(p,Vector3(0,.008,z),Vector3(.22,.013,.22),gold)
		n0.rotation.y=.785

func build_tower(p:Node3D,n:int)->void:
	if painted_route:
		build_citadel_cluster(p,n)
		return
	var base:=cel("far stone","#79779e")
	var hi:=cel("far highlight","#aaa2bd")
	var top:=cel("far roof","#634e89")
	var glow_gold:=glow("far window","#e2bf91")
	C.taper(p,Vector3(0,-4.1,0),5.2,.60,4.8,base,7)
	C.taper(p,Vector3(0,-1.1,0),1.12,4.8,4.3,hi,9)
	for i in range(3):
		var x:float=(i-1)*2.0
		var span:=3.75+float(posmod(i*2+n,3))*1.6
		var z:float=-.70-abs(i-1)*1.6
		C.taper(p,Vector3(x,span*.5-1,z),span,.95,.74,hi,9)
		C.taper(p,Vector3(x,span,z),2.3,1.13,.018,top,9)
		C.pill(p,Vector3(x,span+1.20,z),Vector3(.15,.23,.15),glow_gold)
		for j in range(2):
			C.pill(p,Vector3(x,span-.9-j*1.14,z+.79),Vector3(.215,.41,.050),glow_gold)

func build_citadel_cluster(p:Node3D,n:int)->void:
	# Distant painted skyline layers in actual 3D parallax. The Knight and
	# all near track colliders/props remain full 3D. No gameplay plane sprites.
	var layer:=Sprite3D.new()
	if ResourceLoader.exists("res://art/citadel-distance.png"):
		layer.texture=load("res://art/citadel-distance.png")
	layer.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	layer.pixel_size=.0125+.002*float(n%3)
	layer.position=Vector3(-.4*float(n%3),5.05,-.9)
	layer.modulate=Color(.93,.82,.83,1.0)
	layer.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
	var city:=ShaderMaterial.new()
	city.shader=preload("res://art/distant_city.gdshader")
	city.set_shader_parameter("paint",layer.texture)
	layer.material_override=city
	p.add_child(layer)
	if n%2==0:
		var tower:=layer.duplicate() as Sprite3D
		tower.flip_h=true
		tower.pixel_size*=.65
		tower.position=Vector3(3.6,3.85,-2.3)
		tower.modulate=Color(.64,.57,.77,1.0)
		p.add_child(tower)
	var rock:=cel("citadel foundation","#55445d")
	var strata:=cel("citadel layers","#78566d")
	for j in range(7):
		var x:=float(j-3)*.94
		var depth:=2.5+1.13*sin(float(j)*2.6+n)
		var z:=.92*cos(j*2.3+n)
		C.taper(p,Vector3(x,-depth*.53,z),depth,.11,.73+float(j%3)*.21,rock,5).rotation.z=.19*sin(float(j))
		C.taper(p,Vector3(x,-.12,z),.42,.57,.68,strata,6)
	C.taper(p,Vector3(0,-.25,0),.82,2.92,3.40,rock,9).scale.z=.61

func make_ui()->void:
	var layer:=CanvasLayer.new()
	add_child(layer)
	ui=Control.new()
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade:=Gradient.new()
	fade.colors=PackedColorArray([Color(.115,.073,.248,.94),Color(.14,.09,.21,.0),Color(.16,.093,.25,.0),Color(.10,.055,.19,.97)])
	fade.offsets=PackedFloat32Array([0.,.31,.51,1.])
	var tex:=GradientTexture2D.new()
	tex.gradient=fade
	tex.fill_from=Vector2(.5,0)
	tex.fill_to=Vector2(.5,1)
	var vign:=TextureRect.new()
	scene_vignette=vign
	vign.texture=tex
	vign.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	vign.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(vign)
	vign.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud=VBoxContainer.new()
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.position=Vector2(28,27)
	hud.add_theme_constant_override("separation",1)
	ui.add_child(hud)
	chapter_label=label("I   DAWNBRIDGE",16,Color("#ffe4ad"))
	hud.add_child(chapter_label)
	dist_label=label("0000 m",40,Color("#fff3dc"))
	hud.add_child(dist_label)
	charm_label=label("",16,Color("#dbcee5"))
	hud.add_child(charm_label)
	pause_btn=button("Ⅱ", "", 56)
	ui.add_child(pause_btn)
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.position=Vector2(454,28)
	pause_btn.pressed.connect(toggle_pause)
	impact=label("",20,Color("#ffe6b4"))
	impact.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(impact)
	impact.position=Vector2(15,716)
	impact.custom_minimum_size=Vector2(510,28)
	page=VBoxContainer.new()
	page.add_theme_constant_override("separation",8)
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.position=Vector2(22,605)
	page.size=Vector2(496,312)
	ui.add_child(page)
	header=label("",46,Color("#fff1d5"))
	subhead=label("",16,Color("#fcd6a4"))
	desc=label("",16,Color("#e5d3e4"))
	for v:Label in [subhead,header,desc]:
		v.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		page.add_child(v)
	buttons=HBoxContainer.new()
	buttons.alignment=BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation",8)
	page.add_child(buttons)
	for i in range(3):
		var b:=button(HEROES[i], "",143)
		buttons.add_child(b)
		b.pressed.connect(choose.bind(i))
	buttons.hide()
	start_btn=button("BEGIN THE RUN   →","",410,true)
	start_btn.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	page.add_child(start_btn)
	start_btn.pressed.connect(on_start)
	bars=ColorRect.new()
	bars.color=Color(1,.15,.26,0)
	bars.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(bars)
	bars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top:=label("M Y S T I C   R U N",25,Color("#fff0d4"))
	ui.add_child(top)
	top.name="Brand"
	top.position=Vector2(20,37)
	top.custom_minimum_size.x=500
	top.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func label(s:String,pt:int,c:Color)->Label:
	var l:=Label.new()
	l.text=s
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",c)
	l.add_theme_color_override("font_shadow_color",Color(.08,.04,.17,.86))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func panel(bg:Color,border:Color)->StyleBoxFlat:
	var sty:=StyleBoxFlat.new()
	sty.bg_color=bg
	sty.border_color=border
	sty.set_border_width_all(1)
	sty.set_corner_radius_all(11)
	sty.content_margin_left=12
	sty.content_margin_right=12
	return sty

func button(caption:String,hint:String,w:int,primary:=false)->Button:
	var b:=Button.new()
	b.text=caption
	b.tooltip_text=hint
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.custom_minimum_size=Vector2(w,58 if primary else 44)
	b.add_theme_font_size_override("font_size",20 if primary else 15)
	b.add_theme_stylebox_override("normal",panel(Color("#e8b978") if primary else Color("#312448"),Color("#ffdfa0") if primary else Color("#8d6e92")))
	b.add_theme_stylebox_override("hover",panel(Color("#ffdda1") if primary else Color("#574169"),Color("#ffdfa0")))
	b.add_theme_stylebox_override("pressed",panel(Color("#b58858") if primary else Color("#6c4c82"),Color("#ffdfa0")))
	for s in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(s,Color("#291e3c") if primary else Color("#fff0de"))
	return b

func open_roster(id:int)->void:
	mode="ready"
	world.hide()
	plaza.show()
	choose(id)
	hud.hide()
	pause_btn.hide()
	impact.hide()
	page.show()
	ui.get_node("Brand").show()
	scene_vignette.modulate.a=1.0
	update_camera(1.0)

func choose(id:int)->void:
	if mode!="ready" or id!=0: return
	if is_instance_valid(actor):
		remove_child(actor)
		actor.queue_free()
	hero_id=id
	actor=C.Player.new()
	add_child(actor)
	actor.assemble(id)
	actor.rotation.y=PI-.30
	actor.scale=Vector3.ONE*1.25
	actor.position=Vector3(0,.048,.06)
	actor_yaw=actor.rotation.y
	header.text="Dawnbridge"
	subhead.text="✦    THE FIRST CASTLE RUN    ✦"
	subhead.add_theme_color_override("font_color",COLORS[id])
	desc.text=[
		"Lead the Dawn Guard to Sunrise Gate.",
		"Stone wings, iron fists, and a surprisingly good heart.",
		"Silver braid, star magic, and trouble on the breeze."
	][id]
	for i in range(3):
		var b:Button=buttons.get_child(i)
		b.add_theme_stylebox_override("normal",panel(Color("#58416f") if i==id else Color("#312448"),COLORS[id] if i==id else Color("#8d6e92")))

func clear_route()->void:
	for child in stream.get_children():
		stream.remove_child(child)
		child.queue_free()
	rows.clear()
	fxs.clear()
	step_index=0

func start_run()->void:
	mode="run"
	world.show()
	plaza.hide()
	hud.show()
	pause_btn.show()
	impact.show()
	page.hide()
	ui.get_node("Brand").hide()
	if painted_route: scene_vignette.modulate.a=.38
	clear_route()
	meter_reset()
	if is_instance_valid(actor):
		actor.rotation=Vector3.ZERO
		actor.scale=Vector3.ONE*1.13
		actor.position=Vector3.ZERO
	actor_yaw=0.0
	update_route()
	update_chapter()
	update_hud()
	toast("SWIPE TO MOVE   •   TAP TO STRIKE",2.9)
	update_camera(1.0)

func meter_reset()->void:
	meters=0
	speed=11
	lane=1
	lane_x=0
	from_x=0
	turn_age=1
	height=0
	v_up=0
	crouch=0
	swing=0
	swing_lock=0
	shields=2
	charms=0
	strikes=0
	score_saved=false
	flash=0
	flare=0
	sweep_mesh.hide()
	reset_input()
	next_cue=0
	current_chapter=-1
	physics_tick=0
	input_trace.clear()
	hit_count=0
	active_struck=false
	trail_row_limit=0

func on_start()->void:
	match mode:
		"ready": start_run()
		"paused": toggle_pause()
		"lost","complete": start_run()

func toggle_pause()->void:
	reset_input()
	if mode=="run":
		mode="paused"
		page.show()
		buttons.hide()
		header.text="TAKE A BREATH"
		subhead.text="✧  DAWNBRIDGE  ✧"
		desc.text="The sky can wait."
		start_btn.text="RESUME   →"
	elif mode=="paused":
		mode="run"
		page.hide()

func end_run(completed:=false)->void:
	mode="complete" if completed else "lost"
	reset_input()
	sweep_mesh.hide()
	pause_btn.hide()
	page.show()
	buttons.hide()
	impact.hide()
	header.text="Sunrise Gate" if completed else "%d m" % int(meters)
	subhead.text="✦   ROUTE CLEARED   ✦" if completed else "✦   CASTLE RUN   ✦"
	desc.text="%d stars  ·  %d seals broken  ·  Best %d m" % [charms,strikes,best]
	start_btn.text="RUN AGAIN   →"
	var back:=buttons.get_node_or_null("Roster")
	if not back:
		back=button("CHANGE HERO","",140)
		back.name="Roster"
		buttons.add_child(back)
		back.pressed.connect(reset_page)
	for i in range(3): buttons.get_child(i).hide()
	back.show()

func reset_page()->void:
	buttons.hide()
	for i in range(3): buttons.get_child(i).show()
	var back:=buttons.get_node_or_null("Roster")
	if back: back.hide()
	start_btn.text="BEGIN THE RUN   →"
	open_roster(hero_id)

func toast(message:String,for_secs:float)->void:
	impact.text=message
	report=for_secs

func command(word:String)->void:
	if mode!="run": return
	match word:
		"left","right":
			var next:=clampi(lane+(-1 if word=="left" else 1),0,2)
			if next!=lane:
				lane=next
				from_x=lane_x
				turn_age=0
		"up":
			if height<=.015 and crouch<=0:
				v_up=8.5
				play_sound(1)
		"down":
			if height>.025:
				v_up=minf(v_up,-9)
			else:
				crouch=.61
		"strike":
			if swing_lock<=0:
				swing=LOOP
				swing_lock=.49
				active_struck=false
				play_sound(2)

func reset_input()->void:
	gestures.reset()
	touch_queue.clear()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		reset_input()

func queue_touch(word:String)->void:
	if word.is_empty() or touch_queue.size()>=2: return
	touch_queue.append(word)
	trace_input("gesture",word)

func trace_input(stage:String, word:String)->void:
	input_trace.append({"tick":physics_tick,"stage":stage,"word":word,"at":meters})
	if input_trace.size()>64: input_trace.pop_front()

func _unhandled_input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if mode=="lost" or mode=="complete": reset_page()
				else: toggle_pause()
			KEY_ENTER:
				if mode!="run": on_start()
			KEY_A,KEY_LEFT: command("left")
			KEY_D,KEY_RIGHT: command("right")
			KEY_W,KEY_UP: command("up")
			KEY_S,KEY_DOWN: command("down")
			KEY_SPACE: command("strike")
	if mode!="run": return
	var width:=get_viewport().get_visible_rect().size.x
	if e is InputEventScreenTouch:
		if e.pressed: gestures.begin(e.index,e.position,time)
		else: queue_touch(gestures.end(e.index,e.position,width,time,e.canceled))
	elif e is InputEventScreenDrag:
		queue_touch(gestures.move(e.index,e.position,width))
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed: gestures.begin(-1,e.position,time)
		else: queue_touch(gestures.end(-1,e.position,width,time,false))
	elif e is InputEventMouseMotion and gestures.pointer==-1:
		queue_touch(gestures.move(-1,e.position,width))

func _physics_process(dt:float)->void:
	time+=dt
	if mode!="paused":
		update_camera(dt)
	if mode=="ready":
		actor.position.y=.039+sin(time*1.93)*.014
		actor.rotation.y=PI-.56+sin(time*.81)*.095
		actor.pose(dt,0,0,0,false,0)
		return
	if mode!="run":
		return
	physics_tick+=1
	if not touch_queue.is_empty():
		var word:String=touch_queue.pop_front()
		trace_input("applied",word)
		command(word)
	crouch=maxf(0,crouch-dt)
	swing=maxf(0,swing-dt)
	swing_lock=maxf(0,swing_lock-dt)
	flash=maxf(0,flash-dt)
	flare=maxf(0,flare-dt)
	report=maxf(0,report-dt)
	impact.modulate.a=minf(1,report*3.)
	bars.color.a=flash*.52
	speed=minf(Track.MAX_SPEED,11.0+sqrt(meters)*.36)
	meters+=dt*speed
	turn_age=minf(1,turn_age+dt/CROSS)
	var prev:=lane_x
	lane_x=lerpf(from_x,(lane-1)*STEP,smoothstep(0.,1.,turn_age))
	var dx:=clampf((lane_x-prev)/dt/11.5,-1,1)
	if height>0 or v_up>0:
		v_up-=23.0*dt
		height=maxf(0.,height+v_up*dt)
		if height<=0 and v_up<0:
			if v_up< -4.0: burst(Vector3(lane_x,.08,0),Color("#e1c5c7"),4,.24)
			v_up=0.0
	actor.position=Vector3(lane_x,height,0)
	actor.pose(dt,speed,dx,height,crouch>0,swing/LOOP,v_up)
	var strike_age:=LOOP-swing
	var active:=swing>0.0 and strike_age>=STRIKE_OPEN and strike_age<STRIKE_CLOSE
	sweep_mesh.visible=active
	if active:
		var q:=clampf((strike_age-STRIKE_OPEN)/(STRIKE_CLOSE-STRIKE_OPEN),0.0,1.0)
		sweep_mesh.position=Vector3(lane_x,height+.91,-.78-.84*q)
		sweep_mesh.rotation=Vector3(.01,lerpf(.9,-1.25,q),-.23)
		sweep_mesh.scale=Vector3.ONE*(.82+q*.47)
		var shade:Color=COLORS[0]
		shade.a=sin(q*PI)*.86
		sweep_paint.albedo_color=shade
		strike()
	shadow.position=Vector3(lane_x,.037,0.)
	shadow.scale=Vector3(1.0+.10*height,1.,.85+.09*height)
	update_route()
	update_chapter()
	update_cues()
	check_contacts()
	update_fx(dt)
	update_hud()
	if shields<=0:
		save_record()
		end_run()
	elif meters>=Track.FINISH:
		meters=Track.FINISH
		save_record()
		end_run(true)

func save_record()->void:
	if score_saved: return
	score_saved=true
	best=maxi(best,int(meters))
	var cfg:=ConfigFile.new()
	cfg.set_value("records","best",best)
	cfg.save("user://dawnbridge-preview.cfg")

func update_camera(dt:float)->void:
	var goal:Vector3
	var point:Vector3
	if mode=="ready":
		goal=Vector3(.07+sin(time*.40)*.19,2.47,6.65)
		point=Vector3(0,.68,0)
	else:
		goal=Vector3(lane_x*.28,eye_y+height*.11,eye_z)
		point=Vector3(lane_x*.38,aim_y-height*.012,-6.9)
	var a:=1.0-exp(-dt*(4.8 if mode=="ready" else 6.1))
	if camera.position.length()<.2: a=1
	camera.position=camera.position.lerp(goal,a)
	camera.look_at(point,Vector3.UP)
	camera.fov=lerpf(camera.fov,51.5 if mode=="ready" else 56.0+(speed-11)*.31,a)

func add_row(info:Dictionary)->void:
	var root:=C.pivot(stream,Vector3(0,0,meters-float(info.at)))
	rows.append({"root":root,"at":float(info.at),"open":int(info.open),"entities":[]})
	var entry:Dictionary=rows.back()
	var kinds:Array=info.kind
	for x in range(3):
		if kinds[x]>0:
			var a:=C.pivot(root,Vector3((x-1)*STEP,0,0))
			make_hazard(a,kinds[x])
			C.batch_static(a)
			entry.entities.append({"node":a,"kind":int(kinds[x]),"lane":x,"done":false})
	for j in range(2 if info.reward else 0):
		var node:=C.pivot(root,Vector3((int(info.open)-1)*STEP,.80,.6+j*1.48))
		var mesh:=C.pill(node,Vector3.ZERO,Vector3(.175,.246,.084),glow("relic","#ffdc8a"))
		mesh.rotation.z=.785
		var ring:=C.pill(node,Vector3(0,0,.07),Vector3(.097,.144,.051),glow("lightcore","#fff4c3"))
		ring.rotation.z=.785
		entry.entities.append({"node":node,"kind":0,"lane":int(info.open),"done":false,"offset":.6+j*1.48})

func update_chapter()->void:
	var chapter:int=Track.chapter_at(meters)
	if chapter==current_chapter: return
	current_chapter=chapter
	chapter_label.text="%02d   %s" % [chapter+1,Track.CHAPTER_NAMES[chapter].to_upper()]
	if chapter>0: toast(Track.CHAPTER_NAMES[chapter].to_upper(),1.75)

func update_cues()->void:
	while next_cue<course.size() and course[next_cue].at-meters<=maxf(14.0,speed*CUE_SECONDS):
		var info:Dictionary=course[next_cue]
		next_cue+=1
		if info.cue.is_empty() or info.at<meters: continue
		if info.chapter>0 and info.cue!="strike": continue
		var lead:Dictionary={"up":"SWIPE UP  ·  LOW BARRICADE","down":"SWIPE DOWN  ·  LOW ARCH",
			"strike":"TAP AT THE GLOW  ·  SENTINEL","lane":"SWIPE TO AN OPEN LANE"}
		toast(lead[info.cue],.95)

func update_route()->void:
	# Assign persistent instances by the logical sequence rather than sliding
	# every instance to a different logical cell when the origin index steps.
	for surface in deck_materials:
		surface.set_shader_parameter("course_meters",meters)
	var first:=floori((meters-22.0)/TILE)
	for i in range(cuts.size()):
		var tile:=first+i
		cuts[posmod(tile,cuts.size())].position.z=meters-float(tile)*TILE
	var district:=floori((meters-24.0)/32.0)
	for i in range(looming.size()):
		var j:=district+i
		var sign0:=1 if j%2==0 else -1
		looming[posmod(j,looming.size())].position=Vector3(sign0*(19.+posmod(j,3)*4.3),-7.6+posmod(j,4)*.68,meters-float(j)*32.0)
	for i in range(gates.size()):
		var entry:float=float(Track.START_AT[i])+(12.0 if i==0 else 0.0)
		var delta:=meters-entry
		gates[i].visible=delta<22.0 and delta>-218.0
		if gates[i].visible: gates[i].position.z=delta
	while step_index<course.size() and course[step_index].at <meters+Track.LOOKAHEAD:
		add_row(course[step_index])
		step_index+=1
	while not rows.is_empty() and rows[0].at < meters-13.0:
		var row:Dictionary=rows.pop_front()
		stream.remove_child(row.root)
		row.root.queue_free()
	trail_row_limit=maxi(trail_row_limit,rows.size())
	for row:Dictionary in rows:
		row.root.position.z=meters-row.at
		for e:Dictionary in row.entities:
			if e.done: continue
			if e.kind==0:
				e.node.rotation.y=time*3.2-e.lane
				e.node.position.y=.81+.13*sin(time*4.4+row.at)
			elif e.kind==3:
				var signal_node:Node3D=e.node.get_node_or_null("StrikeSignal")
				if signal_node:
					var approach:float=row.at-meters
					signal_node.visible=approach>0.5 and approach<STRIKE_REACH+speed*.18
					signal_node.scale=Vector3.ONE*(1.0+.12*sin(time*21.0))

func make_hazard(p:Node3D,kind:int)->void:
	var rose:=cel("opal rose","#ae5574")
	var nearwarm:=glow("warning","#f0a887")
	var dog:=cel("sentry","#693963")
	var dark:=cel("attackshade","#39294f")
	var light:=glow("mint","#9df4e6")
	var amethyst:=cel("viorock","#905aa3")
	var gold:=cel("trim","#d6ab72")
	match kind:
		1: # Low wall: jump.
			if painted_route:
				var masonry=preload("res://architecture.gd")
				var block_stone=worn_masonry("barricade sandstone",Color("#ad8a93"),.335)
				var recess:=cel("lunar wall core","#51445b")
				var amber:=cel("lunar wall inlay","#f5c281")
				masonry.cut(p,Vector3(0,.185,0),Vector3(1.51,.36,.49),.055,recess)
				masonry.cut(p,Vector3(0,.407,0),Vector3(1.49,.18,.41),.058,block_stone)
				masonry.cut(p,Vector3(0,.565,0),Vector3(1.51,.18,.53),.061,block_stone)
				for x:float in [-.51,0.0,.51]:
					var frame:MeshInstance3D=masonry.cut(p,Vector3(x,.340,.269),Vector3(.223,.223,.079),.034,rose)
					frame.rotation.z=PI*.25
					var inset:MeshInstance3D=masonry.cut(p,Vector3(x,.340,.315),Vector3(.136,.136,.038),.020,amber)
					inset.rotation.z=PI*.25
				return
			for x in [-.58,.58]:
				C.taper(p,Vector3(x,.37,0),.74,.20,.15,rose,7)
				C.taper(p,Vector3(x,.75,0),.33,.18,.016,nearwarm,7)
			C.block(p,Vector3(0,.285,0),Vector3(1.36,.56,.42),dog)
			C.block(p,Vector3(0,.56,0),Vector3(1.33,.082,.48),rose)
			for x in [-.32,0.,.32]:
				var s:=C.block(p,Vector3(x,.35,.227),Vector3(.133,.133,.032),nearwarm)
				s.rotation.z=.785
		2: # Low arch: slide.
			for x in [-.78,.78]:
				C.taper(p,Vector3(x,.73,0),1.46,.15,.125,amethyst,7)
				C.taper(p,Vector3(x,1.51,0),.45,.20,.022,nearwarm,6)
			C.block(p,Vector3(0,1.46,0),Vector3(1.78,.38,.40),amethyst)
			for x in [-.45,0.,.45]:
				C.taper(p,Vector3(x,1.19,.04),.34,.012,.123,nearwarm,5)
		3: # Glass sentinel: attack.
			var signal_node:=C.pivot(p,Vector3(0,2.05,0.31))
			signal_node.name="StrikeSignal"
			signal_node.hide()
			C.taper(signal_node,Vector3.ZERO,.34,.15,0.0,glow("strike_signal","#ffe494"),4)
			C.taper(signal_node,Vector3(0,-.16,0),.18,.02,.14,glow("strike_signal","#ffe494"),4)
			C.taper(p,Vector3(0,.13,0),.26,.68,.50,dark,8)
			C.pill(p,Vector3(0,1.14,0),Vector3(.55,.61,.33),dog)
			C.pill(p,Vector3(0,1.64,0),Vector3(.322,.33,.272),dark)
			C.pill(p,Vector3(0,1.54,.235),Vector3(.218,.086,.10),light)
			C.pill(p,Vector3(0,1.15,.29),Vector3(.15,.218,.083),light).rotation.z=.44
			for si in [-1,1]:
				C.link(p,Vector3(si*.34,1.28,0),Vector3(si*.64,.64,.09),.15,.18,amethyst)
				C.taper(p,Vector3(si*.66,.64,.09),.30,.28,.22,gold,8)
		4: # Lunar fracture: a full-height obstruction. Change lanes.
			for i in range(4):
				var x:=sin(i*1.35)*.34
				var sp:=C.taper(p,Vector3(x,1.03+i*.072,cos(i)*.20),2.09+i*.17,.38,.00,amethyst if i%2==0 else dog,5)
				sp.rotation.z=(i-1)*.18
			C.taper(p,Vector3(0,.07,0),.14,.71,.78,rose,8)

func strike()->void:
	if active_struck or height>.64: return
	var reach:=STRIKE_REACH
	var breadth:=.88
	for row:Dictionary in rows:
		var gap:float=row.at-meters
		if gap<-.18 or gap>reach: continue
		for e:Dictionary in row.entities:
			if e.kind==3 and not e.done and absf(e.node.position.x-lane_x) < breadth:
				e.done=true
				e.node.visible=false
				play_sound(3)
				strikes+=1
				charms+=3
				burst(Vector3(e.node.position.x,1.11,-gap),COLORS[hero_id],21,.58)
				active_struck=true
				trace_input("contact","strike")
				toast("SENTINEL CLEARED   +3",.61)
				return

func check_contacts()->void:
	for row:Dictionary in rows:
		for e:Dictionary in row.entities:
			if e.done: continue
			var z:float=row.at-meters-float(e.get("offset",0.0))
			if z< -.66:
				e.done=true
				continue
			if absf(z)>.58 or absf(e.node.position.x-lane_x)>.70: continue
			e.done=true
			match int(e.kind):
				0:
					play_sound(0)
					charms+=1
					e.node.hide()
					burst(Vector3(e.node.position.x,.93,0),Color("#ffd18e"),5,.27)
					if charms%20==0:
						shields=mini(2,shields+1)
						toast("STARLIGHT RESTORED",1.2)
				1:
					if height < .67: hit(1)
				2:
					if crouch<=0 or height>.16: hit(2)
				3: hit(3)
				4: hit(4)

func hit(kind:int)->void:
	if flash>0: return
	play_sound(4)
	hit_count+=1
	trace_input("damage",str(kind))
	shields-=1
	hit_kind=kind
	flash=.53
	burst(Vector3(lane_x,1.15,0),Color("#ff9eaa"),14,.49)
	if shields>0:
		toast(["","JUMP THE LOW WALL","SLIDE UNDER THE ARCH","TAP TO BREAK THE SENTINEL","DODGE THE CRYSTALS"][kind],1.22)

func burst(p:Vector3,shade:Color,amount:int,life:float)->void:
	var mat:=glow("fx"+shade.to_html(),shade.to_html())
	var m:=BoxMesh.new()
	m.size=Vector3(.079,.088,.064)
	for i in range(amount):
		var k:=C.solid(stream,m,p,mat)
		k.scale*=.56+float((i*7)%9)*.14
		fxs.append({"node":k,"v":Vector3(sin(i*2.399)*2.1,.7+float((i*3)%7)*.57,-.50+cos(i*2.399)*1.25),"life":life*(.72+float(i%4)*.13),"age":0.0})

func update_fx(dt:float)->void:
	for i in range(fxs.size()-1,-1,-1):
		var f:Dictionary=fxs[i]
		f.age+=dt
		if f.age>=f.life:
			f.node.queue_free()
			fxs.remove_at(i)
		else:
			f.node.position+=(f.v+Vector3(0,-5.*f.age,speed*.45))*dt
			f.node.rotation+=Vector3(3,3,2)*dt
			f.node.scale*=1.-.89*dt

func update_hud()->void:
	dist_label.text="%04d m" % int(meters)
	charm_label.text="✦  %03d     %s" % [charms,"◆ ".repeat(maxi(0,shields))+"◇ ".repeat(2-maxi(0,shields))]
