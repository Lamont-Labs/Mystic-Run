extends SceneTree
const Glide=preload("res://core/aether_glide.gd")
const Course=preload("res://core/course_profile.gd")
var game:Node
var checks:=0
var failures:Array[String]=[]
var desktop_evidence:=false

func _initialize()->void:
	root.size=Vector2i(540,960)
	call_deferred("run")

func c(ok:bool, label:String)->void:
	checks+=1
	if not ok:failures.append(label)

func frames(n:int)->void:
	for i in range(n):await physics_frame

func clear_rows()->void:
	game._clear_course_rows()
	game.next_row=game.distance+250

func seek(mark:float)->void:
	game.distance=mark;game.core.distance_mm=roundi(mark*1000.0)
	game.ground_y=Course.height_at(mark);game.motor.position=Vector3(0,game.ground_y,0)
	game.floor_body.position.y=game.ground_y
	game.floor_body.force_update_transform()
	game.motor.velocity=Vector3.ZERO

func jump_range()->float:
	var start:float=game.distance
	var launched:=false
	game._jump()
	for tick in range(110):
		await physics_frame
		if game.motor.position.y-game.ground_y>.075:launched=true
		if launched and game.motor.is_on_floor():return float(game.distance)-start
	return INF

func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.testing=true;game.profile.practice_complete=true
	root.add_child(game);await frames(5)
	Engine.max_fps=0
	game.qa=true;game._start_run();game.qa=false
	clear_rows();await frames(7)
	var start_speed:float=game.run_speed
	var early:float=await jump_range()
	c(early>13.0 and early<19.0,"Early jump is bounded along the course")
	clear_rows()
	game._add_row("barrier",0,game.distance+23.0)
	game._add_row("beam",1,game.distance+24.0)
	game._add_row("gap",2,game.distance+25.0)
	game._add_row("barrier",1,game.distance+26.0)
	await frames(3)
	var hazard: Array=game.ui.session.get("hazards",[])
	c(hazard.size()==3,"Three lanes expose one cue each")
	if hazard.size()==3:
		c(hazard[0].kind=="barrier" and hazard[1].kind=="beam" and hazard[2].kind=="gap","The nearest hazard per lane has the correct glyph")
		c(float(hazard[0].ahead)/game.run_speed>1.0,"Cue is active more than one second ahead")
	await game._capture("moonforge-hazard-cues")
	clear_rows()
	seek(Glide.FIRST_START-18.0)
	game.next_row=game.distance+2;game.row_index=4
	await frames(2)
	c(game.ui.session.glide_soon and game.ui.combat_cue()=="glide_soon","Upcoming section is announced")
	var safe:=true
	var collectibles:=0
	for row in game.rows:
		if not Glide.blocks_hazard(float(row.at)):continue
		safe=safe and row.kind=="shard" and row.get("glide",false)
		if row.get("glide",false):collectibles+=1
	c(safe and collectibles==8,"The entire glide reservation contains only its eight relics")
	var first_lane:int=Glide.rewards_for(Glide.FIRST_START)[0].lane
	game._move_lane(first_lane-game.lane)
	for i in range(100):
		if game.glide_live:break
		await physics_frame
	c(game.glide_live and game.ui.combat_cue()=="glide","Normal Endless enters the glide")
	var old_attacks:int=game.qa_attacks
	var old_powers:int=game.qa_powers
	game._attack();game._power();game._jump();game._slide()
	c(game.qa_attacks==old_attacks and game.qa_powers==old_powers and game.jump_buffer==0 and game.slide_buffer==0,"Glide doesn't spend attack, special, jump or slide")
	await frames(36)
	c(game.motor.position.y>game.ground_y+1.0 and game.glide_live,"The actual player is raised above the ground")
	await game._capture("moonforge-glide")
	for i in range(120):
		if game.distance>Glide.FIRST_START+18.0:break
		await physics_frame
	c(game.shards>0,"A real high-altitude relic is collected")
	seek(Glide.FIRST_START+Glide.LENGTH-1)
	await frames(8)
	c(not game.glide_live and absf(game.motor.position.y-game.ground_y)<.12,"Glide landing reattaches to the road")
	game._open_screen("routes",true);game._intent("lab_setup");game._intent("lab_start");game.countdown_left=.001
	await frames(8);clear_rows();await frames(3)
	var late:float=await jump_range()
	c(game.lab_active and not game._glide_available(),"Late Run Lab has no glide")
	c(absf(early-late)<1.8 and start_speed<22 and game.run_speed==24.0,"Jump distance stays close as speed changes")
	print("MOONFORGE_INTEGRATION "+JSON.stringify({"checks":checks,"failures":failures,"early_speed":start_speed,"early_jump_metres":early,"late_jump_metres":late}))
	game._quit_gracefully(0 if failures.is_empty() else 1)
