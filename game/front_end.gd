extends Control

signal intent(action: String, value: String)
const LateLab=preload("res://core/late_run_lab.gd")
const Courses=preload("res://core/course_catalog.gd")
const Progress=preload("res://core/progression.gd")
const Secrets=preload("res://core/secret_catalog.gd")
const INK:=Color("09121e")
const MIDNIGHT:=Color("111e30")
const LINE:=Color("4c6678")
const GOLD:=Color("f2cb91")
const WHITE:=Color("f5f2e9")
const MUTED:=Color("b9c9d2")
const ACCENTS:={"knight":Color("92e8ee"),"gargoyle":Color("9de1c1"),"witch":Color("cab2fa")}
const HEROES:={
 "knight":{"role":"THE VANGUARD","power":"SUNBURST","detail":"Land a sword strike. Sunburst sends a golden shockwave through nearby enemies.","cooldown":"8 SEC RECHARGE"},
 "gargoyle":{"role":"THE SKYBREAKER","power":"STONE POP","detail":"Land a claw strike. Stone Pop blasts nearby enemies with a stone burst.","cooldown":"7 SEC RECHARGE"},
 "witch":{"role":"THE RIFTWEAVER","power":"STARFALL","detail":"Land an arcane strike. Starfall zaps up to three enemies with starlight.","cooldown":"9 SEC RECHARGE"}}
class StageFrame:
	extends Control
	var tint:Color
	var brass:=Color("f2cb91")
	func _draw() -> void:
		if minf(size.x,size.y)<100:return
		var centre:=size*.5
		var radial:=minf(size.x,size.y)*.43
		draw_arc(centre,radial,0.0,TAU,100,Color(tint,.43),1.4,true)
		draw_arc(centre,radial+9.0,0.0,TAU,100,Color(brass,.29),1.0,true)
		for i in range(12):
			var ray:=Vector2.from_angle(float(i)*TAU/12.0)
			draw_line(centre+ray*(radial+12.0),centre+ray*(radial+(25 if i%3==0 else 18)),Color(brass,.62 if i%3==0 else .36),1.4,true)
		for flip in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
			var corner:Vector2=centre+(centre-Vector2(5,5))*flip
			draw_polyline(PackedVector2Array([corner-Vector2(31,0)*flip,corner,corner-Vector2(0,31)*flip]),Color(tint,.72),1.6,true)
		for fx in [-1.0,1.0]:
			var mark:=Vector2(centre.x+fx*(radial+15),centre.y)
			draw_colored_polygon(PackedVector2Array([mark+Vector2(0,-4),mark+Vector2(4,0),mark+Vector2(0,4),mark+Vector2(-4,0)]),brass)

class RouteBadge:
	extends Control
	var route:String
	var tint:Color
	func _draw() -> void:
		var centre:=size*.5
		draw_circle(centre,41,Color(tint,.10))
		draw_arc(centre,34,0.0,TAU,48,Color(tint,.4),1.4,true)
		var geometry:PackedVector2Array
		match route:
			"citadel":
				geometry=PackedVector2Array([Vector2(-20,13),Vector2(-20,-14),Vector2(-10,-14),Vector2(-10,-4),Vector2(0,-4),Vector2(0,-14),Vector2(10,-14),Vector2(10,-4),Vector2(20,-4),Vector2(20,13),Vector2(-20,13)])
			"spires":
				geometry=PackedVector2Array([Vector2(-22,13),Vector2(-9,-9),Vector2(-3,1),Vector2(10,-20),Vector2(24,13),Vector2(-22,13)])
			"rift":
				geometry=PackedVector2Array([Vector2(0,-22),Vector2(16,-4),Vector2(8,1),Vector2(14,5),Vector2(0,22),Vector2(-16,4),Vector2(-8,-1),Vector2(-14,-5),Vector2(0,-22)])
			_:
				for i in range(61):
					var phase:=float(i)*TAU/60
					geometry.append(Vector2(cos(phase)*22,sin(phase*2)*9))
		var points:=PackedVector2Array()
		for point in geometry:points.append(point+centre)
		draw_polyline(points,tint,2.5,true)

class TreasureStamp:
	extends Control
	var owned:bool=false
	var tint:=Color("ffcf58")
	var font:Font
	func _draw() -> void:
		var centre:=size*.5;draw_circle(centre,35,Color(tint,.14))
		if owned:
			var points:=PackedVector2Array()
			for i in range(10):
				var a:float=TAU*i/10-PI*.5;points.append(centre+Vector2(cos(a),sin(a))*(28 if i%2==0 else 13))
			draw_colored_polygon(points,tint)
		else:
			draw_arc(centre,28,0,TAU,40,Color(tint,.4),3,true)
			if font:draw_string(font,centre+Vector2(-10,11),"?",HORIZONTAL_ALIGNMENT_LEFT,-1,36,Color(tint,.6))

var screen: String="opening"
var visual_clock:float=0.0
var selected: String="knight"
var course_id: String="endless"
var profile: Dictionary={}
var result: Dictionary={}
var buttons: Dictionary={}
var portraits: Dictionary={}
var title_font: Font
var body_font: Font
var frontispiece:Texture2D
var brand_crest:Texture2D
var dock_icons:Dictionary={}
var editorial:Font
var shade: GradientTexture2D
var content: VBoxContainer
var header: HBoxContainer
var actions: VBoxContainer
var dock: HBoxContainer
var scroll: ScrollContainer
var frame: VBoxContainer
var stage_control:Control
var page_tween:Tween
var back_visible: bool=false
var top_inset: float=24
var bottom_inset: float=18

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	frontispiece=load("res://assets/ui/moonforge/frontispiece.svg")
	brand_crest=load("res://assets/ui/moonforge/sigil.svg")
	editorial=load("res://assets/fonts/cinzel.ttf")
	for id in ["home","team","routes","records"]:
		dock_icons[id]=load("res://assets/ui/moonforge/%s.svg"%id)
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.0,.21,.53,.76,1.0])
	g.colors=PackedColorArray([Color("09121e",.95),Color("09121e",.75),Color("122138",.27),Color("081424",.82),Color("09121e",.97)])
	shade=GradientTexture2D.new();shade.gradient=g;shade.fill_from=Vector2.ZERO;shade.fill_to=Vector2(0,1)
	frame=VBoxContainer.new();frame.add_theme_constant_override("separation",14)
	add_child(frame)
	header=HBoxContainer.new();header.add_theme_constant_override("separation",14);frame.add_child(header)
	scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;frame.add_child(scroll)
	content=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",15);scroll.add_child(content)
	actions=VBoxContainer.new();actions.add_theme_constant_override("separation",12);frame.add_child(actions)
	dock=HBoxContainer.new();dock.add_theme_constant_override("separation",8);frame.add_child(dock)
	_layout()

func _notification(what: int) -> void:
	if what==NOTIFICATION_RESIZED and is_instance_valid(frame): _layout()

func _layout() -> void:
	top_inset=24;bottom_inset=18
	if OS.get_name()=="Android":
		var safe:=DisplayServer.get_display_safe_area()
		var window:=DisplayServer.window_get_size()
		if window.y>0 and safe.size.y>0:
			var scale_y:=size.y/window.y
			top_inset=maxf(24,safe.position.y*scale_y+12)
			bottom_inset=maxf(18,(window.y-safe.end.y)*scale_y+12)
	frame.position=Vector2(27,top_inset)
	frame.size=Vector2(maxf(100,size.x-54),maxf(100,size.y-top_inset-bottom_inset))
	queue_redraw()

func show_screen(value: String, hero: String, route: String, data: Dictionary, end_data: Dictionary, can_back: bool) -> void:
	screen=value;selected=hero;course_id=route;profile=data;result=end_data;back_visible=can_back
	if not is_instance_valid(content): return
	buttons.clear()
	stage_control=null
	for container in [header,content,actions,dock]:
		for child in container.get_children(): child.hide();child.queue_free()
	scroll.scroll_vertical=0
	header.visible=true
	_build_header()
	match screen:
		"opening":_opening()
		"home":_home()
		"team":_team()
		"routes":_routes()
		"late_lab":_late_lab()
		"late_lab_results":_late_lab_results()
		"records":_records()
		"settings":_settings()
		"howto":_howto()
		"credits":_credits()
		"pause":_pause()
		"results":_results()
		"collection":_collection()
		"achievements":_achievements()
		"privacy":_privacy()
		"reset_confirm":_reset_confirm()
	if screen in ["opening","home","team","routes","records","collection","achievements"]: _build_dock()
	dock.visible=screen in ["opening","home","team","routes","records","collection","achievements"]
	set_process(screen in ["opening","home"] and not profile.get("settings",{}).get("reduced_motion",false))
	_animate_page()
	queue_redraw()

func _style(primary: bool=false, selected_card: bool=false) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=GOLD if primary else Color("122236",.97) if selected_card else Color("101d2d",.95)
	s.border_color=Color("fff0c6") if primary else ACCENTS[selected] if selected_card else LINE
	s.set_border_width_all(2)
	s.border_width_left=4 if selected_card and not primary else 2
	s.shadow_color=Color("060a12",.56);s.shadow_size=4;s.shadow_offset=Vector2(0,5)
	s.set_corner_radius_all(14)
	s.corner_detail=10
	s.content_margin_left=14;s.content_margin_right=14;s.content_margin_top=11;s.content_margin_bottom=11
	return s

func _emblem(texture:Texture2D, dimensions:Vector2) -> TextureRect:
	var art:=TextureRect.new()
	art.texture=texture;art.custom_minimum_size=dimensions
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return art

func _stage(height:float) -> void:
	var stage:=StageFrame.new()
	stage.tint=ACCENTS[selected];stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.custom_minimum_size.y=height
	content.add_child(stage)
	stage_control=stage

func _section(parent:Node, value:String) -> void:
	var line:=HBoxContainer.new();line.add_theme_constant_override("separation",12);parent.add_child(line)
	var lab:=_text(line,value,18,GOLD);lab.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	lab.autowrap_mode=TextServer.AUTOWRAP_OFF
	var rule:=ColorRect.new();rule.color=Color(GOLD,.32);rule.custom_minimum_size.y=1
	rule.size_flags_vertical=Control.SIZE_SHRINK_CENTER;rule.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rule.mouse_filter=Control.MOUSE_FILTER_IGNORE;line.add_child(rule)

func _text(parent: Node, value: String, point_size: int=26, color: Color=WHITE, display: bool=false) -> Label:
	var label:=Label.new();label.text=value
	label.add_theme_font_override("font",title_font if display else body_font)
	label.add_theme_font_size_override("font_size",point_size);label.add_theme_color_override("font_color",color)
	if display:
		label.add_theme_color_override("font_outline_color",INK);label.add_theme_constant_override("outline_size",5)
		label.add_theme_color_override("font_shadow_color",Color("05101c",.8));label.add_theme_constant_override("shadow_offset_y",4)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(label)
	return label

func _button(parent: Node, id: String, text: String, action: String, value: String="", primary: bool=false, height: float=96) -> Button:
	var b:=Button.new()
	b.text=text;b.accessibility_name=text
	b.custom_minimum_size=Vector2(0,maxf(92,height));b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font",body_font);b.add_theme_font_size_override("font_size",27 if primary else 22)
	for slot in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(slot,INK if primary else WHITE)
	b.add_theme_stylebox_override("normal",_style(primary))
	var pressed:=_style(primary,true);pressed.bg_color=Color("ffe6b6") if primary else Color("22384a")
	b.add_theme_stylebox_override("pressed",pressed);b.add_theme_stylebox_override("hover",pressed)
	var focused:=_style(false,true)
	focused.draw_center=false;focused.set_border_width_all(3);focused.shadow_size=0
	b.add_theme_stylebox_override("focus",focused)
	b.pressed.connect(func():intent.emit(action,value))
	parent.add_child(b);buttons[id]=b
	return b

func _panel(parent: Node, active: bool=false) -> VBoxContainer:
	var p:=PanelContainer.new();p.add_theme_stylebox_override("panel",_style(false,active));p.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(p)
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",14);box.mouse_filter=Control.MOUSE_FILTER_IGNORE;p.add_child(box)
	return box

func _heading(kicker: String, title: String, detail: String="") -> void:
	var chapter:=_panel(content)
	_section(chapter,kicker)
	var heading:=_text(chapter,title,43,WHITE)
	heading.add_theme_font_override("font",editorial)
	if not detail.is_empty(): _text(chapter,detail,24,MUTED)

func _build_header() -> void:
	if back_visible:
		var back:=_button(header,"back","‹  BACK","back","",false,92);back.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;back.custom_minimum_size.x=122
	var insignia:=_emblem(brand_crest,Vector2(53,53));insignia.size_flags_vertical=Control.SIZE_SHRINK_CENTER;header.add_child(insignia)
	var landing:bool=screen in ["opening","home"]
	var title:=_text(header,"LAMONT LABS" if landing else "MYSTIC RUN",18 if landing else 22,GOLD)
	title.add_theme_font_override("font",editorial)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if screen in ["opening","home","team","routes","records"]:
		var settings:=_button(header,"settings","SETTINGS","navigate","settings",false,92);settings.size_flags_horizontal=Control.SIZE_SHRINK_END;settings.custom_minimum_size.x=142

func _build_dock() -> void:
	for item in [["home","PLAY"],["team","RUNNERS"],["routes","MODES"],["records","JOURNAL"]]:
		var b:=_button(dock,"nav_"+item[0],item[1],"tab",item[0],false,96)
		b.add_theme_font_size_override("font_size",17)
		b.icon=dock_icons[item[0]]
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width",27)
		b.add_theme_constant_override("h_separation",3)
		if screen==item[0] or screen=="opening" and item[0]=="home" or screen in ["collection","achievements"] and item[0]=="records":
			b.add_theme_stylebox_override("normal",_style(false,true));b.add_theme_color_override("font_color",ACCENTS[selected])

func _hero_image(parent: Node, hero: String, height: float) -> void:
	var image:=TextureRect.new();image.texture=portraits[hero];image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size=Vector2(0,height);image.size_flags_horizontal=Control.SIZE_EXPAND_FILL;image.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(image)

func _opening() -> void:
	_home()

func _home() -> void:
	var title:=_text(content,"MYSTIC RUN",76,WHITE)
	title.add_theme_font_override("font",editorial)
	title.add_theme_color_override("font_outline_color",INK)
	title.add_theme_constant_override("outline_size",7)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var line:=_text(content,"THE MOONFORGE EXPEDITIONS",17,GOLD)
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_stage(clampf(size.y-925,275,640))
	var hero:=_panel(content,true)
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",12);hero.add_child(row)
	var identity:=VBoxContainer.new();identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(identity)
	_text(identity,HEROES[selected].role,16,GOLD)
	_text(identity,"THE "+selected.to_upper(),28,WHITE,true)
	_text(identity,HEROES[selected].power,18,ACCENTS[selected])
	var change:=_button(row,"view_team","CHANGE","navigate","team",false,92)
	change.size_flags_horizontal=Control.SIZE_SHRINK_END;change.custom_minimum_size.x=124
	_text(hero,Progress.next_goal(_progress(),selected),18,MUTED)
	var course:=Courses.get_course(course_id)
	_button(content,"choose_course","ROUTE   /   "+course.title+"  ›","navigate","routes",false,92)
	_button(actions,"play","ENTER THE RUN  ›","start","",true,99)
	var control_mode:=str(profile.get("settings",{}).get("control_mode","lane_swipe"))
	var hint:=_text(actions,"SWIPE TO MOVE  /  TAP TO ATTACK" if control_mode=="lane_swipe" else control_mode.to_upper()+" TO STEER  /  SWIPE TO ATTACK",16,MUTED)
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func _team() -> void:
	_heading("THE RUNNER ROSTER","CHOOSE A RUNNER","Each runner has a distinct special and secret traversal ability.")
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",10);content.add_child(row)
	for kind in ["knight","gargoyle","witch"]:
		var b:=_button(row,kind,kind.to_upper(),"character",kind,false,96);b.add_theme_font_override("font",title_font);b.add_theme_font_size_override("font_size",30)
		if kind==selected:b.add_theme_stylebox_override("normal",_style(false,true))
	_stage(clampf(size.y-1130,215,420))
	var hero:=_panel(content,true);var progress:Dictionary=_progress()
	_text(hero,selected.to_upper()+" · "+HEROES[selected].power,37,WHITE,true)
	_text(hero,HEROES[selected].detail,24,MUTED)
	_text(hero,("TRAVERSAL UNLOCKED · " if Progress.ability_unlocked(progress,selected) else "EARN 60 MASTERY XP · ")+Secrets.ABILITIES[selected],22,ACCENTS[selected])
	_text(hero,Secrets.ABILITY_DETAILS[selected],21,MUTED);_meter(hero,int(progress.mastery[selected]),60)
	_text(hero,"%d MASTERY XP · %s"%[int(progress.mastery[selected]),HEROES[selected].cooldown],18,GOLD)
	_button(actions,"team_done","RUN AS "+selected.to_upper()+"  ›","home","",true,100)

func _routes() -> void:
	_heading("THE MOONFORGE ATLAS","CHOOSE A ROUTE","Pick a finite expedition or chase a record in Endless.")
	_button(content,"late_lab","LATE RUN LAB  ›","lab_setup","",false,96)
	for id in Courses.ORDER:
		var course:=Courses.get_course(id)
		var b:=_button(content,"route_"+id,"","course",id,false,157)
		b.accessibility_name=course.title
		if id==course_id:b.add_theme_stylebox_override("normal",_style(false,true))
		var margin:=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);margin.add_theme_constant_override("margin_left",22);margin.add_theme_constant_override("margin_right",22);margin.add_theme_constant_override("margin_top",12);margin.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.add_child(margin)
		var layout:=HBoxContainer.new();layout.mouse_filter=Control.MOUSE_FILTER_IGNORE;layout.add_theme_constant_override("separation",15);margin.add_child(layout)
		var box:=VBoxContainer.new();box.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.add_theme_constant_override("separation",6);layout.add_child(box)
		var route_tint:Color=Color("f2cb91") if id=="endless" else ACCENTS[course.theme]
		var emblem:=RouteBadge.new();emblem.route=id;emblem.tint=route_tint;emblem.mouse_filter=Control.MOUSE_FILTER_IGNORE;emblem.custom_minimum_size=Vector2(86,86);emblem.size_flags_vertical=Control.SIZE_SHRINK_CENTER;layout.add_child(emblem)
		_text(box,course.difficulty+"  /  "+("NO FINISH LINE" if course.length==0 else str(int(course.length))+" METRES"),19,route_tint)
		var nameplate:=_text(box,course.title,29,WHITE);nameplate.add_theme_font_override("font",editorial)
		_text(box,course.subtitle,23,MUTED)
	var chosen:=Courses.get_course(course_id)
	_text(content,chosen.description,25,MUTED)
	var records: Dictionary=profile.get("route_records",{})
	if records.has(course_id):_text(content,"PERSONAL BEST: %d m"%int(records[course_id].get("best",0)),22,ACCENTS[selected])
	_button(actions,"start","RUN "+("ENDLESS" if course_id=="endless" else "EXPEDITION"),"start","",true,100)
	_button(content,"route_team","CHANGE STARTING RUNNER","navigate","team",false,76)

func _late_lab() -> void:
	_heading("REPEATABLE PLAYTEST","LATE RUN LAB","Start at 1,200 m. Run the same obstacles for up to 60 seconds at full speed. No scores, XP or records are saved.")
	var lab:Dictionary=profile.get("late_lab",{})
	_text(content,"RUNNER",20,GOLD)
	var crew:=HBoxContainer.new();crew.add_theme_constant_override("separation",10);content.add_child(crew)
	for hero in LateLab.RUNNERS:
		var button:=_button(crew,"lab_"+hero,str(hero).to_upper(),"lab_runner",hero)
		if hero==lab.get("runner","knight"):button.add_theme_stylebox_override("normal",_style(false,true))
	_text(content,"STEERING",20,GOLD)
	for mode in LateLab.CONTROLS:
		var option:=_button(content,"lab_"+mode,LateLab.CONTROL_NAMES[mode],"lab_controls",mode)
		if mode==lab.get("controls","lane_swipe"):option.add_theme_stylebox_override("normal",_style(false,true))
	var hint:Dictionary={
		"lane_swipe":"Swipe sideways to change lanes. Tap the playfield to attack.",
		"thumb":"Hold the thumb pad to steer. Swipe sideways in the open play area to attack.",
		"tilt":"Tilt your phone to steer. Swipe sideways in the open play area to attack."
	}
	_text(content,hint.get(lab.get("controls","lane_swipe"),hint.lane_swipe)+" Up jumps. Down slides.",23,MUTED)
	_button(actions,"lab_start","START TEST RUN","lab_start","",true,98)


func _late_lab_results() -> void:
	var outcome:String=str(result.get("outcome",""))
	var title:="TEST COMPLETE" if outcome=="clear" else "TEST ENDED" if outcome=="abandoned" else "RUN STOPPED"
	_heading("LATE RUN LAB",title)
	var box:=_panel(content,true)
	var hero_name:String=str(result.get("hero","knight")).to_upper()
	var control_name:String=LateLab.CONTROL_NAMES.get(result.get("controls","lane_swipe"),"SWIPE")
	_text(box,hero_name+"  /  "+control_name,23,GOLD)
	_text(box,"%.1f / 60 s"%float(result.get("elapsed",0)),54,WHITE,true)
	_text(box,"%d metres in the lab  ·  %d hits taken"%[int(result.get("distance",0)),int(result.get("hits",0))],24,MUTED)
	if outcome!="clear":
		var detail:String=str(result.get("detail",""))
		if not detail.is_empty():_text(box,detail,23,MUTED)
	_text(content,"Not saved to your journal. Retry the same course or change one setting for comparison.",22,MUTED)
	_button(actions,"lab_retry","RETRY SAME RUN","lab_retry","",true,94)
	_button(actions,"lab_setup","CHANGE TEST SETUP","lab_setup")
	_button(content,"lab_exit","BACK TO COURSES","results_routes")


func _records() -> void:
	var progress:Dictionary=_progress()
	_heading("THE EXPEDITION LEDGER","YOUR JOURNAL","Collect treasures, earn badges and unlock secret routes. Saved on this phone.")
	var links:=HBoxContainer.new();links.add_theme_constant_override("separation",12);content.add_child(links)
	_button(links,"collection","TREASURES %d / 9"%progress.artifacts.size(),"navigate","collection")
	_button(links,"achievements","BADGES %d / %d"%[progress.badges.size(),Progress.BADGES.size()],"navigate","achievements")
	var stats:=_panel(content,true)
	_text(stats,"LONGEST RUN",22,ACCENTS[selected]);_text(stats,"%d METRES"%int(profile.get("best",0)),58,WHITE,true)
	_text(stats,"%d RUNS LOGGED  ·  %d RELICS COLLECTED"%[int(profile.get("runs",0)),int(profile.get("relics",0))],25,MUTED)
	var records: Dictionary=profile.get("route_records",{})
	for id in Courses.ORDER:
		var course:=Courses.get_course(id)
		var record: Dictionary=records.get(id,{})
		var card:=_panel(content)
		_text(card,course.title,32,WHITE,true)
		_text(card,"NO RUNS YET" if record.is_empty() else "%d m BEST  ·  %d CLEARS"%[int(record.get("best",0)),int(record.get("clears",0))],23,MUTED)
	var history: Array=profile.get("history",[])
	if not history.is_empty():
		_text(content,"RECENT RUNS",34,WHITE,true)
		for run in history.slice(0,5):
			var card:=_panel(content)
			_text(card,Courses.get_course(str(run.get("course","endless"))).title,28,WHITE,true)
			_text(card,"%d m  ·  %d SCORE  ·  %s"%[int(run.get("distance",0)),int(run.get("score",0)),str(run.get("outcome","finished")).to_upper()],23,MUTED)
	else:_text(content,"Your first expedition will start your journal.",26,MUTED)

func _settings() -> void:
	_heading("TUNE THE EXPERIENCE","SETTINGS")
	var controls:Dictionary=profile.get("settings",{})
	_section(content,"MOVEMENT")
	var steering:=str(controls.get("control_mode","lane_swipe"))
	_button(content,"control_mode","STEERING  /  "+("SWIPE" if steering=="lane_swipe" else steering.to_upper()),"control_mode")
	_button(content,"tilt_sensitivity","TILT SENSITIVITY  /  "+str(controls.get("tilt_sensitivity","normal")).to_upper(),"tilt_sensitivity")
	_button(content,"tilt_invert","INVERT TILT  /  "+("ON" if controls.get("tilt_invert",false) else "OFF"),"setting","tilt_invert")
	if profile.get("in_run",false):_button(content,"recenter","RECENTER TILT & CONTINUE","recenter")
	_text(content,"SWIPE is the default: swipe to move and tap to attack. Thumb and Tilt are optional; in those modes a sideways swipe attacks.",23,MUTED)
	var settings: Dictionary=profile.get("settings",{})
	_section(content,"SOUND & DISPLAY")
	for item in [["music","MUSIC"],["sound","SOUND EFFECTS"],["vibration","HAPTIC FEEDBACK"],["quality","GRAPHICS"],["reduced_motion","REDUCED MOTION"]]:
		var value: bool=settings.get(item[0],true)
		_button(content,item[0],item[1]+"   /   "+(("HIGH" if value else "BATTERY") if item[0]=="quality" else ("ON" if value else "OFF")),"setting",item[0])
	_button(content,"sensitivity","SWIPE SENSITIVITY   /   "+str(settings.get("sensitivity","normal")).to_upper(),"sensitivity")
	_text(content,"High sensitivity needs a shorter swipe. Battery graphics reduce shadows and limit the game to 30 frames per second.",24,MUTED)
	_button(content,"howto","HOW TO PLAY","navigate","howto")
	_button(content,"privacy","PRIVACY & LOCAL PROGRESS","navigate","privacy")
	_button(content,"credits","CREDITS & LICENSES","navigate","credits")
	_text(content,"MYSTIC RUN  "+str(ProjectSettings.get_setting("application/config/version")),20,MUTED)

func _howto() -> void:
	_heading("KEEP THE RUN ALIVE","HOW TO PLAY")
	for item in [["CHOOSE HOW TO STEER","Swipe sideways to change one lane. Thumb and Tilt are available in Settings."],["SWIPE UP / DOWN","Up jumps over barriers and gaps. Down slides beneath overhead beams."],["STRIKE AT THE CUE","In SWIPE mode tap the playfield. With TILT or THUMB, swipe sideways across the open play area to attack."],["THE SPECIAL BUTTON","Sunburst, Stone Pop and Starfall are ready from the start. Press SPECIAL for your character’s combat move; the ring shows its recharge."],["UNLOCK SECRET ABILITIES","Earn 60 mastery XP with a runner to unlock Sunbreak, Skyglide or Riftwalk. They are separate from combat specials. Every runner can finish ordinary routes before unlocking an ability."],["OPEN A SECRET ROUTE","Steer into your marked portal lane and swipe up when close. Your unlocked ability opens a distinct 96-metre area. Follow the stars and steer into its treasure. Every level has a different treasure for each runner."],["BUILD YOUR COLLECTION","There are nine treasures and fourteen badges in Journal. XP comes from ordinary running, relics, defeated enemies and expedition clears. Guided practice earns no mastery."]]:
		var card:=_panel(content);_text(card,item[0],30,ACCENTS[selected],true);_text(card,item[1],25,MUTED)
	if profile.get("in_run",false):_button(actions,"back_to_run","CONTINUE RUN","resume","",true,94)
	else:_button(actions,"practice","TRY GUIDED PRACTICE","practice","",true,94)
	_text(content,"Desktop: arrows or WASD to move, Space to strike, E for the special attack, Escape to go back or pause.",23,MUTED)

func _credits() -> void:
	_heading("LAMONT LABS","CREDITS")
	_text(content,"Mystic Run\nOriginal game design, code, interface, custom equipment and synthesized audio: Lamont Labs.\n\nCharacter illustrations: MysticRun owner-provided concept art and locally generated action-pose artwork; noncommercial game use only. Distant city matte generated for Mystic Run. Humanoid meshes and authored motion: Quaternius, CC0 1.0.\n\nFloating district buildings and trees: Kay Lousberg / KayKit, Medieval Hexagon Pack, CC0 1.0. Adapted and assembled for Mystic Run by Lamont Labs.\n\nGodot Engine: MIT. Bangers, Cinzel and Manrope: SIL OFL 1.1.",25,MUTED)
	for path in ["godot-LICENSE.txt","godot-COPYRIGHT.txt","quaternius-CC0.txt","kaykit-medieval-CC0.txt","mysticrun-owner-provided-noncommercial.txt"]:
		_text(content,FileAccess.get_file_as_string("res://assets/licenses/"+path),18,MUTED)

func _pause() -> void:
	_heading("EXPEDITION ON HOLD","RUN PAUSED")
	var is_lab:bool=result.get("lab",false)
	var box:=_panel(content,true);_text(box,"LATE RUN LAB" if is_lab else Courses.get_course(course_id).title,36,WHITE,true)
	_text(box,"%d METRES  ·  THE %s"%[int(result.get("distance",0)),selected.to_upper()],25,MUTED)
	_button(actions,"resume","CONTINUE RUN","resume","",true,96)
	if not is_lab:_button(content,"pause_settings","SETTINGS","navigate","settings")
	var controls:String=str(result.get("controls","lane_swipe")) if is_lab else str(profile.get("settings",{}).get("control_mode","lane_swipe"))
	if controls=="tilt":_button(content,"pause_recenter","RECENTER TILT","recenter")
	if not is_lab:_button(content,"pause_howto","CONTROLS","navigate","howto")
	_button(content,"abandon","END RUN & SEE RESULTS","abandon","",false,88)

func _results() -> void:
	var outcome: String=result.get("outcome","finished")
	_heading("EXPEDITION REPORT","PRACTICE COMPLETE" if outcome=="practice" else "EXPEDITION COMPLETE" if outcome=="clear" else "RUN COMPLETE")
	_text(content,str(result.get("detail","")),26,MUTED)
	var box:=_panel(content,true)
	_text(box,"%d METRES"%int(result.get("distance",0)),66,WHITE,true)
	_text(box,"%d SCORE  ·  %d RELICS"%[int(result.get("score",0)),int(result.get("shards",0))],28,ACCENTS[selected])
	_text(box,"%d SENTINELS DEFEATED"%int(result.get("defeated",0)),23,MUTED)
	_text(box,"PERSONAL BEST / %d METRES"%int(profile.get("best",0)),23,MUTED)
	if outcome!="practice":
		_text(box,"+%d MASTERY XP"%int(result.get("xp",0)),32,GOLD,true);_meter(box,int(_progress().mastery[selected]),60)
		if result.get("unlocked",false):_text(box,Secrets.ABILITIES[selected]+" UNLOCKED! Secret routes await on your next run.",25,ACCENTS[selected],true)
		for id in result.get("new_badges",[]):_text(box,"BADGE EARNED · "+Progress.badge_title(str(id)),22,GOLD)
		for id in result.get("treasures",[]):_text(box,"TREASURE FOUND · "+Secrets.room(str(id).get_slice("/",0),selected).artifact,23,ACCENTS[selected])
	_button(actions,"restart","PRACTICE AGAIN" if outcome=="practice" else "RUN AGAIN","restart","",true,94)
	_button(content,"choose_route","CHOOSE ANOTHER ROUTE","results_routes")
	_button(content,"choose_runner","CHANGE RUNNER","results_team")
	_button(actions,"home","RETURN HOME","home")

func _progress() -> Dictionary:return Progress.normalise(profile.get("progress",{}),profile)
func _meter(parent:Node,value:int,maximum:int) -> void:
	var meter:=ProgressBar.new();meter.custom_minimum_size.y=16;meter.max_value=maximum;meter.value=mini(value,maximum);meter.show_percentage=false
	var bg:=StyleBoxFlat.new();bg.bg_color=Color("354669");bg.set_corner_radius_all(8)
	var fill:=StyleBoxFlat.new();fill.bg_color=ACCENTS[selected];fill.set_corner_radius_all(8)
	meter.add_theme_stylebox_override("background",bg);meter.add_theme_stylebox_override("fill",fill);parent.add_child(meter)
func _collection() -> void:
	var progress:Dictionary=_progress();_heading("A LITTLE EXPLORING GOES A LONG WAY","THE TREASURE ROOM","%d / 9 found. Every level hides a separate place for each runner."%progress.artifacts.size())
	for level in Secrets.LEVELS:
		_text(content,Courses.get_course(level).title,34,GOLD,true)
		for hero in Secrets.HEROES:
			var entry:Dictionary=Secrets.room(level,hero);var owned:bool=progress.artifacts.has(entry.id);var card:=_panel(content,owned)
			var row:=HBoxContainer.new();row.add_theme_constant_override("separation",18);card.add_child(row)
			var stamp:=TreasureStamp.new();stamp.owned=owned;stamp.tint=ACCENTS[hero];stamp.font=title_font;stamp.custom_minimum_size=Vector2(80,80);row.add_child(stamp)
			var words:=VBoxContainer.new();words.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(words)
			_text(words,entry.artifact if owned else "A SECRET AWAITS…",31,WHITE,true);_text(words,hero.to_upper()+" · "+entry.title,19,ACCENTS[hero])
			_text(card,"FOUND!" if owned else "USE "+entry.ability+" AT THE MARKED PORTAL" if Progress.ability_unlocked(progress,hero) else "EARN 60 MASTERY XP WITH "+hero.to_upper(),19,GOLD)
func _achievements() -> void:
	var progress:Dictionary=_progress();_heading("LOOK WHAT YOU DID!","YOUR BADGES","%d / %d earned. Local achievements, saved on this phone."%[progress.badges.size(),Progress.BADGES.size()])
	for badge in Progress.BADGES:
		var owned:bool=progress.badges.has(badge.id);var card:=_panel(content,owned)
		_text(card,("EARNED! · " if owned else "TO DISCOVER · ")+badge.title,30,GOLD if owned else WHITE,true);_text(card,badge.detail,23,MUTED)
func _privacy() -> void:
	_heading("YOUR ADVENTURE, YOUR PHONE","PRIVACY & LOCAL PROGRESS")
	_text(content,"Mystic Run privacy information — November 2, 2026. Developer: Lamont Labs. Contact: LamontLabs@proton.me.",24,WHITE)
	_text(content,"This build works offline. It has no accounts, advertising, analytics SDKs, purchases or network permission. Lamont Labs does not receive gameplay records through this build.",24,MUTED)
	_text(content,"Settings, run records, mastery, achievements, lessons and treasure discoveries are saved locally on your device. Motion sensors are used locally to steer and calibrate your holding angle. Sensor samples are not saved or transmitted. Vibration provides optional gameplay feedback.",24,MUTED)
	_text(content,"Progress remains until you clear it or remove the app and its data. Android app-data backup is disabled. Clear Local Progress removes game records and their previous-save backup from this phone while retaining your control, audio and accessibility preferences. There are no server accounts or server-side records to delete.",24,MUTED)
	_text(content,"Google Play and your operating system can process their own platform data under their own policies. This notice describes the game. Adding online services or SDKs requires a new disclosure review.",23,MUTED)
	if not profile.get("in_run",false):_button(content,"clear_progress","CLEAR LOCAL PROGRESS…","navigate","reset_confirm")
func _reset_confirm() -> void:
	_heading("START A FRESH ADVENTURE?","CLEAR LOCAL PROGRESS")
	_text(content,"This removes run records, mastery, unlocked abilities, badges, treasures and lessons from this phone, including the previous-save backup. Control, audio and reduced-motion settings stay. This cannot be undone.",25,MUTED)
	if not str(profile.get("reset_error","")).is_empty():_text(content,str(profile.reset_error),24,GOLD)
	_button(actions,"confirm_clear","YES, CLEAR MY PROGRESS","reset_progress");_button(actions,"cancel_clear","KEEP MY ADVENTURE","back","",true)
func _animate_page() -> void:
	if is_instance_valid(page_tween):page_tween.kill()
	frame.modulate=Color.WHITE
	if profile.get("settings",{}).get("reduced_motion",false):return
	frame.modulate.a=.2;page_tween=create_tween();page_tween.tween_property(frame,"modulate:a",1.0,.18).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	if frontispiece==null:return
	if screen in ["opening","home","team"]:
		# Leave the active 3D hero visible; the ornamental viewport lives on its own transparent control.
		draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false)
	elif screen=="pause" or screen in ["settings","howto","credits"] and profile.get("in_run",false):
		draw_rect(Rect2(Vector2.ZERO,size),Color("09121e",.92))
		draw_texture_rect(frontispiece,Rect2(Vector2.ZERO,size),false,Color(1,1,1,.26))
	else:
		draw_texture_rect(frontispiece,Rect2(Vector2.ZERO,size),false)
	var active_colour:Color=ACCENTS[selected]
	if screen in ["opening","home"] and not profile.get("settings",{}).get("reduced_motion",false):
		for i in range(17):
			var at:=Vector2(fposmod(i*137.7+sin(visual_clock*.19+i)*24,maxf(1.0,size.x)),fposmod(i*79.3-visual_clock*(4+i%4),maxf(1.0,size.y)))
			draw_circle(at,1.2 if i%5 else 2.0,Color(GOLD,.25+sin(visual_clock+i)*.09))
	var y:=top_inset+4.0
	draw_line(Vector2(8,y),Vector2(8,size.y-bottom_inset-8),Color(active_colour,.15),1,true)
	draw_line(Vector2(size.x-8,y),Vector2(size.x-8,size.y-bottom_inset-8),Color(GOLD,.16),1,true)

func _process(delta:float) -> void:
	if visible:visual_clock+=delta;queue_redraw()
