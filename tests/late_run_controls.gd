extends SceneTree
## Verifies actual viewport touch routing late in an Endless test run.
var game: Node
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	root.size=Vector2i(720,1280)
	call_deferred("run")


func check(value:bool, description:String) -> void:
	checks+=1
	if not value:
		failures.append(description)
		push_error(description)


func frames(count:int) -> void:
	for i in range(count):
		await physics_frame


func touch(at:Vector2,down:bool) -> void:
	var input:=InputEventScreenTouch.new()
	input.position=at;input.index=7;input.pressed=down
	root.push_input(input,true)


func drag(to:Vector2) -> void:
	var input:=InputEventScreenDrag.new()
	input.position=to;input.index=7
	root.push_input(input,true)


func swipe(direction: Vector2) -> void:
	var point:=Vector2(game.ui.size.x*.48,game.ui.size.y*.55)
	touch(point,true)
	await frames(1)
	drag(point+direction)
	drag(point+direction*1.5)
	await frames(1)
	touch(point+direction*1.5,false)
	await frames(2)


func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.testing=true
	game.profile.practice_complete=true
	game.profile.settings.control_mode="lane_swipe"
	root.add_child(game)
	await frames(5)
	game.qa=true;game._start_run();game.qa=false
	for row in game.rows: row.node.queue_free()
	game.rows.clear()
	game.distance=1200.0;game.core.distance_mm=1200000
	game.next_row=1400.0
	await frames(6)
	check(game.run_speed>22,"The test is in the fast part of Endless")
	check(game.ui.game_buttons.strike.visible and not game.ui.thumb_pad.visible,"SWIPE shows Strike instead of a thumb pad")
	var count:int=game.qa_attacks
	await swipe(Vector2(-95,0))
	await frames(14)
	check(game.lane==0 and absf(game.motor.position.x+2.6)<.16,"Left touch swipe moves precisely one lane")
	check(game.qa_attacks==count,"Sideways swipes cannot accidentally attack")
	await swipe(Vector2(95,0))
	await frames(14)
	check(game.lane==1 and absf(game.motor.position.x)<.16,"Right touch swipe returns to centre")
	await swipe(Vector2(0,-95))
	check(game.motor.velocity.y>0,"Up touch swipe jumps")
	await swipe(Vector2(0,95))
	await frames(25)
	check(game.qa_slide_count>0,"Down touch swipe converts the jump into a slide")
	var strike:Button=game.ui.game_buttons.strike
	var at:=strike.get_global_rect().get_center()
	for pressed in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT;click.position=at;click.global_position=at;click.pressed=pressed
		root.push_input(click,true)
		await frames(2)
	check(game.qa_attacks==count+1,"The visible Strike button uses the actual attack path")

	game.set_physics_process(false)
	clear_rows()
	game.ground_y=0;game.distance=1200
	game._add_row("gap",1,1201.6)
	for i in range(6):
		game.distance=1200.0+i*.4
		game.motor.position=Vector3(1.30 if i==2 else 1.20,0,0)
		game._update_rows(1.0/60)
	check(game.core.phase!="failed","Two brushes separated by leaving the edge do not stack into a fall")
	clear_rows()
	game.distance=1200
	game._add_row("gap",1,1201.6)
	for i in range(5):
		game.distance=1200.0+i*.4
		game.motor.position=Vector3(1.20,0,0)
		game._update_rows(1.0/60)
	check(game.core.phase=="failed","Continuous floor contact with a gap still causes a fall")
	print("LATE_CONTROLS_QA ",JSON.stringify({"checks":checks,"failures":failures,"scope":"Scripted desktop viewport input and gap fixtures; no physical Android claim"}))
	game._quit_gracefully(0 if failures.is_empty() else 1)


func clear_rows() -> void:
	for row in game.rows: row.node.queue_free()
	game.rows.clear()
