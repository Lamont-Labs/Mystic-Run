extends SceneTree
const Lab=preload("res://core/late_run_lab.gd")
var game:Node
var checks:=0
var failures:Array[String]=[]
var profile_path:String
var profile_hash:String
var profile_before:Dictionary

func _initialize() -> void:
	root.size=Vector2i(720,1560)
	call_deferred("run")

func expect(value:bool,description:String) -> void:
	checks+=1
	if not value:
		failures.append(description)
		push_error(description)

func frames(count:int) -> void:
	for i in range(count):await physics_frame

func click(id:String) -> void:
	var button:Button=game.ui.buttons.get(id)
	expect(is_instance_valid(button),"Button exists: "+id)
	if not is_instance_valid(button):return
	if game.ui.front.visible and game.ui.front.scroll.is_ancestor_of(button):
		game.ui.front.scroll.ensure_control_visible(button)
		await frames(3)
	var at:=button.get_global_rect().get_center()
	for pressed in [true,false]:
		var input:=InputEventMouseButton.new()
		input.button_index=MOUSE_BUTTON_LEFT;input.position=at;input.global_position=at;input.pressed=pressed
		root.push_input(input,true)
		await frames(1)
	await frames(5)

func layout() -> Array:
	var signature:Array=[]
	for row in game.rows:
		signature.append([row.kind,row.lane,row.at])
	return signature

func unchanged() -> bool:
	return game.profile==profile_before and FileAccess.get_sha256(profile_path)==profile_hash

func run() -> void:
	# The test directory is unique and never points at the ordinary profile.
	var fixture:="user://late-lab-test-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fixture))
	profile_path=fixture+"/profile-v1.json"
	game=load("res://scenes/main.tscn").instantiate()
	game.testing=true
	root.add_child(game);await frames(5)
	Engine.max_fps=0
	game.profile.best=777
	game.profile.runs=9
	game.profile.practice_complete=false
	game.profile.selected_course="citadel";game.course_id="citadel"
	game.profile.selected_character="witch";game._select_character("witch")
	game.profile.settings.control_mode="tilt"
	game.test_profile_root=ProjectSettings.globalize_path(fixture)
	expect(game._save_profile(),"Created synthetic baseline profile")
	profile_hash=FileAccess.get_sha256(profile_path)
	profile_before=game.profile.duplicate(true)
	await frames(6)
	await click("nav_routes")
	await click("late_lab")
	expect(game.ui.mode=="late_lab","Late Run Lab opens from Courses")
	await click("lab_knight")
	await click("lab_lane_swipe")
	await game._capture("late-run-lab-setup")
	await click("lab_start")
	expect(game.ui.mode=="countdown" and is_equal_approx(game.distance,Lab.START),"Ready screen starts exactly 1,200 m into Endless")
	expect(int(game.world.biome_state.chapter)==int(game.world.Biomes.sample(Lab.START).chapter),"Countdown initializes scenery at the actual test start")
	expect(not game.guided_intro and not game.rows.is_empty(),"No onboarding obstructs late encounters")
	var first:Array=layout()
	var distinct_sites:Dictionary={}
	for row in first:
		expect(row[0]!="secret_gate","Lab does not create progression portals")
		if row[0]!="shard":distinct_sites[row[2]]=true
	expect(not distinct_sites.is_empty() and float(distinct_sites.keys().min())>=Lab.START+Lab.LEAD_IN,"First hazard waits for the fixed read-in")
	game.countdown_left=.001
	await frames(12)
	expect(game.run_speed==Lab.SPEED and game.ui.session.steering=="SWIPE","Full speed and Swipe are active on the real HUD")
	expect(str(game.ui.labels.objective.text).contains("60 s LEFT"),"HUD shows the lab clock")
	await game._capture("late-run-lab-play")
	await click("pause")
	expect(game.core.phase=="paused" and game.ui.result_data.lab,"Pause recognizes an isolated trial")
	var paused:float=game.distance
	await frames(8)
	expect(game.distance==paused,"Pause does not advance the test clock")
	await click("abandon")
	expect(game.ui.mode=="late_lab_results" and unchanged(),"Ending a test creates no profile or file changes")
	await click("lab_retry")
	expect(game.ui.mode=="countdown" and layout()==first and game.selected=="knight","Retry restores the identical obstacle plan")
	game.countdown_left=.001
	await frames(3)
	# Exercise the terminal tick of a successful run without a 60-second sleep.
	# The separate scripted full-route replay exercises every planned row.
	game.core.distance_mm=roundi(Lab.FINISH*1000-Lab.SPEED*1000/60)
	game.distance=game.core.distance_mm/1000.0
	for row in game.rows:row.node.queue_free()
	game.rows.clear();game.next_row=Lab.FINISH+150.0
	await frames(3)
	expect(game.ui.mode=="late_lab_results" and game.ui.result_data.outcome=="clear","The finish stops on the 60-second course boundary")
	expect(is_equal_approx(game.ui.result_data.elapsed,Lab.SECONDS) and unchanged(),"Completion has an accurate clock and no saved rewards")
	await game._capture("late-run-lab-results")
	await click("lab_setup")
	await click("lab_gargoyle")
	await click("lab_thumb")
	await click("lab_start")
	expect(game.selected=="gargoyle" and game._control_mode()=="thumb","Test-only selection switches character and steering")
	expect(layout()==first and game.core.seed_value==Lab.SEED,"Other runner and controls get the same seeded hazards")
	game.countdown_left=.001
	await frames(3)
	await click("pause")
	await click("abandon")
	await click("lab_exit")
	expect(not game.lab_active and game.course_id=="citadel" and game.selected=="witch","Exit restores the normal course and selected runner")
	expect(game.profile.settings.control_mode=="tilt" and unchanged(),"Normal steering, progress and profile file are intact")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
	print("LATE_LAB_QA ",JSON.stringify({"checks":checks,"failed":failures.size(),"failures":failures,"scope":"Actual menu input and seeded test scene; no physical Android claim."}))
	game._quit_gracefully(0 if failures.is_empty() else 1)
