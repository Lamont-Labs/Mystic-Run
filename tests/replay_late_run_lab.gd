extends SceneTree
## Automated full-course proof. The player-facing comparison is still hands-on.
const Lab=preload("res://core/late_run_lab.gd")
var game:Node

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var hero:String="knight"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--character="):hero=arg.get_slice("=",1)
	if hero not in Lab.RUNNERS:quit(2);return
	game=load("res://scenes/main.tscn").instantiate()
	game.testing=true
	root.add_child(game)
	await physics_frame
	Engine.max_fps=0
	game._open_screen("routes",true)
	game._intent("lab_setup")
	game._intent("lab_runner",hero)
	game._intent("lab_controls","lane_swipe")
	game._intent("lab_start")
	game.countdown_left=.001
	var ticks:int=0
	while game.ui.mode!="late_lab_results" and ticks<3700:
		if game.ui.mode=="game":game._qa_control()
		ticks+=1
		await physics_frame
	var result:Dictionary=game.ui.result_data
	var complete:bool=game.ui.mode=="late_lab_results" and result.get("outcome")=="clear" and result.get("elapsed")==Lab.SECONDS
	print("LATE_LAB_REPLAY ",JSON.stringify({"hero":hero,"attempted_ticks":ticks,"distance":result.get("distance",0),"elapsed":result.get("elapsed",0),"hits":result.get("hits",game.run_damage),"outcome":result.get("outcome","timeout"),"detail":result.get("detail",""),"scope":"Automated desktop scene actions, not a phone playtest"}))
	game._quit_gracefully(0 if complete else 1)
