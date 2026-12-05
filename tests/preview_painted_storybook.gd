extends SceneTree
## Runs normal gameplay rendering, without loading or saving a user profile.
const Course=preload("res://core/course_profile.gd")
var game:Node
var motion_sample:=false

func _initialize()->void:
	motion_sample=OS.get_environment("MYSTIC_PAINT_MOTION")=="1"
	for arg in OS.get_cmdline_user_args():
		if arg=="--motion-sample":motion_sample=true
	root.size=Vector2i(540,960) if motion_sample else Vector2i(720,1280)
	call_deferred("run")

func frames(n:int)->void:
	for i in range(n):await physics_frame

func setup_runner(character:String)->void:
	game.course_id="endless";game._select_character(character)
	game.qa=true;game._start_run();game.qa=false
	game._clear_course_rows()
	var station:=53.0
	game.distance=station;game.core.distance_mm=roundi(station*1000.0)
	game.ground_y=Course.height_at(station)
	game.floor_body.position.y=game.ground_y
	game.floor_body.force_update_transform()
	game.motor.position=Vector3(0,game.ground_y,0)
	game.camera.position=Vector3(0,game.ground_y+3.2,5.55)
	game.next_row=game.distance+200.0
	game._add_row("barrier",0,station+32.5)
	game._add_row("beam",1,station+40.0)
	for distance in [22.0,25.0,28.0,31.0,34.0,37.0]:
		game._add_row("shard",2,station+distance)

func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.testing=true;game.profile.practice_complete=true
	root.add_child(game);await frames(6)
	for character in (["knight"] if motion_sample else ["knight","gargoyle","witch"]):
		setup_runner(character);await frames(26)
		await game._capture("painted-"+character)
		var rig:bool=game.heroes[character].live_rig
		print("PAINTED_RUNTIME ",JSON.stringify({"id":character,"distance":game.distance,"live_rig":rig,"active_scene":game.ui.mode}))
		if not rig or game.ui.mode!="game":game._quit_gracefully(1);return
		if motion_sample:
			game._move_lane(1)
			await frames(41)
			game._jump()
			await frames(60)
	game._quit_gracefully(0)
