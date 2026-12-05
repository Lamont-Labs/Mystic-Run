extends SceneTree

const Glide=preload("res://core/aether_glide.gd")
const Visual=preload("res://game/aether_glide_visual.gd")
var checks:=0
var failures: Array[String]=[]


func _initialize() -> void:
	call_deferred("_run")


func _check(conditions: bool, label: String) -> void:
	checks+=1
	if not conditions:failures.append(label)


func _run() -> void:
	_check(Glide.window_at(NAN).is_empty(),"non-finite station is not playable")
	_check(Glide.upcoming_windows(0.0,-1.0).is_empty(),"negative lookahead is empty")
	_check(Glide.window_at(Glide.FIRST_START-.001).is_empty(),"no earlier accidental entry")
	for index in range(6):
		var start:=Glide.FIRST_START+index*Glide.PERIOD
		var finish:=start+Glide.LENGTH
		_check(Glide.window_at(start)=={"start":start,"end":finish},"entry is inclusive and canonical")
		_check(Glide.window_at(finish).is_empty(),"exit is exclusive")
		_check(is_zero_approx(Glide.height_at(start)) and is_zero_approx(Glide.height_at(finish)),"grounded at both ends")
		_check(Glide.height_at(start+.1)<.002 and Glide.height_at(finish-.1)<.002,"smooth toe and touchdown")
		_check(is_equal_approx(Glide.height_at(start+Glide.LENGTH*.5),Glide.MAX_HEIGHT),"reach level cruising height")
		_check(Glide.blocks_hazard(start-Glide.GUARD) and Glide.blocks_hazard(finish+Glide.GUARD),"guard includes both boundaries")
		_check(not Glide.blocks_hazard(start-Glide.GUARD-.001) and not Glide.blocks_hazard(finish+Glide.GUARD+.001),"guard is narrowly scoped")
		var rows:=Glide.rewards_for(start)
		_check(rows.size()==8 and rows==Glide.rewards_for(start),"repeatable, bounded reward lane")
		var last:=start
		var previous_lane:=1
		for row in rows:
			var metres:float=row.station-last
			var cost:float=abs(int(row.lane)-previous_lane)*.19
			_check(int(row.lane) in [0,1,2] and Glide.active_at(row.station),"reward remains inside playable flight lanes")
			_check(metres/24.0>=cost+.04,"reward path allows clean lane transitions at 24 m/s")
			last=row.station;previous_lane=row.lane
	_check(Glide.rewards_for(Glide.FIRST_START+1.0).is_empty(),"misaligned windows cannot spawn a second reward wave")
	_check(Glide.upcoming_windows(Glide.FIRST_START-50.0,49.0).is_empty(),"not visible prematurely")
	_check(Glide.upcoming_windows(Glide.FIRST_START-50.0,50.0).size()==1,"starts visible exactly at lookahead")
	_check(Glide.upcoming_windows(Glide.FIRST_START+30.0,0.0).size()==1,"active included without lookahead")
	_check(Glide.upcoming_windows(Glide.FIRST_START+Glide.LENGTH,0.0).is_empty(),"retire passed window")
	var view:=Visual.new()
	root.add_child(view)
	view.configure()
	view.advance(0.0,true)
	_check(not view.visible,"visuals absent outside the visibility window")
	view.advance(Glide.FIRST_START-30.0,true)
	_check(view.visible and view.links.multimesh.visible_instance_count==72 and view.gates[0].visible,
		"launch gate and rail preview appear before arrival")
	view.advance(Glide.FIRST_START+30.0,true,true)
	_check(view.visible and view.links.multimesh.visible_instance_count<72 and view.gates[-1].visible,
		"passed rails are culled while landing gate remains")
	view.advance(Glide.FIRST_START+30.0,false)
	_check(not view.visible,"non-Endless mode can hide stage geometry")
	view.queue_free()
	print("AETHER_GLIDE_QA ",JSON.stringify({"checks":checks,"failures":failures}))
	quit(1 if not failures.is_empty() else 0)
