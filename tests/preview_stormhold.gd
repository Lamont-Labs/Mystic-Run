extends SceneTree
const Course=preload("res://core/course_profile.gd")
var game:Node
func _initialize()->void:
	root.size=Vector2i(720,1280)
	call_deferred("run")
func frames(t:int)->void:
	for i in range(t):await physics_frame
func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.testing=true;game.profile.practice_complete=true
	root.add_child(game)
	await frames(6)
	game.qa=true;game._start_run();game.qa=false
	game._clear_course_rows()
	var station:=55.0
	game.distance=station;game.core.distance_mm=roundi(station*1000.0);game.ground_y=Course.height_at(station)
	game.floor_body.position.y=game.ground_y;game.floor_body.force_update_transform()
	game.motor.position=Vector3(0,game.ground_y,0)
	game.camera.position=Vector3(0,game.ground_y+3.2,5.55)
	game.next_row=game.distance+200.0
	game._add_row("barrier",0,station+28.5)
	game._add_row("beam",1,station+34.5)
	game._add_row("shard",2,station+26.5)
	game._add_row("shard",2,station+31.0)
	game._add_row("shard",2,station+35.5)
	await frames(27)
	await game._capture("castle-approach")
	print("STORMHOLD_CAPTURE ",JSON.stringify({"station":game.distance,"mode":game.ui.mode,"runner":game.selected,"steering":game.ui.session.steering,"hazards":game.ui.session.get("hazards",[]).size()}))
	game._quit_gracefully(0)
