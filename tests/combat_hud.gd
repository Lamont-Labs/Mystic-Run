extends SceneTree
var game:Node
var failures:Array[String]=[]
var count:int=0

func _initialize()->void:
	root.size=Vector2i(540,960)
	call_deferred("run")

func check(value:bool,label:String)->void:
	count+=1
	if not value:failures.append(label)

func frames(n:int)->void:
	for i in range(n):await physics_frame

func show_enemy(ahead:float)->void:
	for row in game.rows:row.node.queue_free()
	game.rows.clear()
	game.next_row=game.distance+200
	game._add_row("enemy",game.lane,game.distance+ahead)
	await frames(3)

func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.testing=true;game.profile.practice_complete=true
	root.add_child(game);await frames(4)
	game.qa=true;game._start_run();game.qa=false;await frames(4)
	var hud:Control=game.ui
	var subtitle:Label=hud.labels.combat_hint
	await show_enemy(21)
	check(hud.combat_cue()=="incoming" and subtitle.visible and subtitle.text=="ENEMY AHEAD","Incoming danger uses a distinct warning")
	check(hud.cue_card.border_color==hud.INCOMING,"Incoming border has its own token")
	await game._capture("combat-hud-incoming")
	await show_enemy(7)
	check(hud.combat_cue()=="ready" and subtitle.text=="TAP TO ATTACK","The hit window changes to the correct swipe-mode action")
	check(hud.cue_card.border_color==hud.ATTACK_NOW,"Attack-ready border has its own token")
	await game._capture("combat-hud-ready")
	hud.secret_hint="PORTAL"
	check(hud.combat_cue().is_empty(),"Combat copy does not compete with a portal instruction")
	hud.secret_hint="";hud.guide_title="JUMP"
	check(hud.combat_cue().is_empty(),"Combat copy does not compete with a training prompt")
	hud.guide_title=""
	check(subtitle.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Callout does not capture swipes or taps")
	for portrait in [Vector2i(540,960),Vector2i(720,1560)]:
		if DisplayServer.get_name()=="headless":root.size=portrait
		await frames(2)
		var size:Vector2=hud.size
		var frame:=Rect2(Vector2.ZERO,size)
		var cue_bounds:=subtitle.get_rect()
		check(frame.encloses(cue_bounds),"Cue fits on portrait viewport")
		for id in ["pause","power","strike"]:
			var button:Button=hud.game_buttons[id]
			check(frame.encloses(button.get_rect()),"Button fits "+id)
			check(button.size.x>=112 and button.size.y>=112,"Button target is at least 112 design units "+id)
			check(not button.accessibility_name.is_empty(),"Button is named for accessibility "+id)
			check(not cue_bounds.intersects(button.get_rect()),"Cue does not cover "+id)
		check(hud.game_buttons.strike.get_rect().end.x<hud.game_buttons.power.position.x,"Lower thumb actions remain separate")
	game._intent("pause");await frames(3)
	check(hud.combat_cue().is_empty() and not subtitle.visible,"Pause clears the overlay")
	print("COMBAT_HUD_QA "+JSON.stringify({"checks":count,"failures":failures,"scope":"Godot viewport fixture, not physical-device accessibility or performance"}))
	game._quit_gracefully(0 if failures.is_empty() else 1)
