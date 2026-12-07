extends SceneTree
const Course=preload("res://castle_route.gd")
const Gesture=preload("res://gesture.gd")
const DT:=1.0/60.0
var failed:=0
var checked:=0
var game
var played:Array[String]=[]
var actual_chapters:Dictionary={}
var reached:Array[String]=[]
var rows:Array[Dictionary]=[]
var plans:PackedStringArray=["tick,time,distance,chapter,lane,height,shields,breaks,active_rows,event"]
var idx:=0
var action_sent:=false
var previous_tiles:Array[float]=[]
var previous_towers:Array[float]=[]
var wraps:=0
var near_wraps:=0
var stance_samples:=0
var stance_peak_error:=0.0
var foot_rows:PackedStringArray=["tick,side,phase,duty,meters,speed,lane_settled,height,vertical_speed,crouch,world_x,world_y,world_z,road_z"]
var foot_bones:=PackedInt32Array()
var foot_skeleton:Skeleton3D

func probe_boots()->void:
	if not foot_skeleton: return
	for side in range(2):
		var phase:float=fposmod(game.actor.stride+float(side)*.5,1.0)
		var marker:=foot_skeleton.global_transform * foot_skeleton.get_bone_global_pose(foot_bones[side]).origin
		# Dawnbridge keeps the runner at z=0 and translates the road by +meters.
		# Undo that translation to compare the boot pivot with a fixed road marker.
		foot_rows.append("%d,%d,%.6f,%.6f,%.6f,%.6f,%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f" % [
			game.physics_tick,side,phase,game.actor.plant_duty,game.meters,game.speed,int(game.turn_age>=.999),game.height,game.v_up,game.crouch,marker.x,marker.y,marker.z,marker.z-game.meters])


func _initialize()->void:
	call_deferred("run")

func check(condition:bool, name:String)->void:
	checked+=1
	if not condition:
		failed+=1
		printerr("FAIL: ",name)

func e_touch(down:bool,pos:Vector2,id:=0,canceled:=false)->InputEventScreenTouch:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=pos
	e.pressed=down
	e.canceled=canceled
	return e

func dispatch(e:InputEvent)->void:
	root.push_input(e,true)

func e_drag(pos:Vector2,id:=0)->InputEventScreenDrag:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=pos
	return e

func step(n:=1)->void:
	for i in range(n):
		game._physics_process(DT)

func send_word(word:String)->void:
	var start:=Vector2(240,620)
	var delta:Dictionary={"up":Vector2(0,-85),"down":Vector2(0,85),"left":Vector2(-85,0),"right":Vector2(85,0),"strike":Vector2.ZERO}
	dispatch(e_touch(true,start))
	if word!="strike": dispatch(e_drag(start+delta[word]))
	dispatch(e_touch(false,start+delta[word]))

func record(event:String)->void:
	plans.append("%d,%.3f,%.3f,%d,%d,%.3f,%d,%d,%d,%s" % [game.physics_tick,float(game.physics_tick)*DT,game.meters,game.current_chapter,game.lane,game.height,game.shields,game.strikes,game.rows.size(),event])

func wire_visual_slots()->void:
	for pos in game.cuts: previous_tiles.append(pos.position.z)
	for pos in game.looming: previous_towers.append(pos.position.z)

func check_wraps(nodes:Array,history:Array[float],step_distance:float,front:float)->void:
	for i in range(nodes.size()):
		var z:float=nodes[i].position.z
		var dz:=history[i]-z
		if dz>step_distance:
			wraps+=1
			# Camera is at +7 facing into -Z, with far plane 195. At these
			# centerline depths the retired slot is well behind the camera.
			if history[i]<front or z>-196.0: near_wraps+=1
		history[i]=z

func director()->void:
	if idx>=rows.size(): return
	var info:Dictionary=rows[idx]
	var gap:float=info.at-game.meters
	if gap<-.85:
		reached.append(info.cue)
		record("passed_"+info.cue)
		idx+=1
		action_sent=false
		return
	if gap<16.0 and gap>6.9 and game.lane!=info.open and game.turn_age>.99:
		var shift:="right" if game.lane<info.open else "left"
		send_word(shift)
		record("intent_"+shift)
	var activation:float={"up":.245,"down":.195,"strike":.215}.get(info.cue,-1.0)
	if not action_sent and activation>0.0 and gap/game.speed<activation and gap>0.0:
		send_word(info.cue)
		played.append(info.cue)
		action_sent=true
		record("intent_"+info.cue)

func save_frame(out:String, name:String)->void:
	if out.is_empty(): return
	var im:=root.get_texture().get_image()
	if im: im.save_png(out.path_join(name+".png"))

func run()->void:
	var record_clip:=OS.get_environment("CASTLE_RENDER")=="1"
	var out:=OS.get_environment("CASTLE_EVIDENCE")
	game=load("res://skybreak.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	if record_clip:
		await render_demo(out)
		return
	check(game.mode=="ready" and game.hero_id==0,"actual main scene opens with Knight")
	var wants_skin:=OS.get_environment("DAWN_RECONSTRUCTION")=="1"
	if wants_skin:
		check(game.actor.reference_skin!=null,"reconstructed skin loaded instead of fallback")
		check(game.actor.reference_skin!=null and game.actor.reference_skin.bindings.size()==17,"seventeen bones bound on real gameplay actor")
	game.start_btn.pressed.emit()
	check(game.mode=="run","actual start button")
	var origin:=Vector2(240,620)
	dispatch(e_touch(true,origin))
	dispatch(e_drag(origin+Vector2(-88,0)))
	check(game.lane==1 and game.touch_queue==["left"],"clear drag queues action while thumb is still down")
	step()
	check(game.lane==0 and game.gestures.pointer==0,"next physics tick applies swiped lane before release")
	dispatch(e_drag(origin+Vector2(-110,0)))
	dispatch(e_touch(false,origin+Vector2(-110,0)))
	step(2)
	if wants_skin and game.actor.reference_skin:
		var skin=game.actor.reference_skin
		var knee:int=skin.skeleton.find_bone("LowerLegL")
		var animated:Transform3D=skin.skeleton.get_bone_global_pose(knee)
		var rest:Transform3D=skin.skeleton.get_bone_global_rest(knee)
		check(animated.origin.is_finite() and not animated.is_equal_approx(rest),"gameplay motion deforms the new rig")
	check(game.swing==0 and game.touch_queue.is_empty(),"release does not become an extra attack")
	check(game.input_trace.size()>1 and game.input_trace[1].tick-game.input_trace[0].tick==1,"instrumentation shows one simulation tick")
	dispatch(e_touch(true,origin))
	dispatch(e_drag(origin+Vector2(46,44)))
	dispatch(e_touch(false,origin+Vector2(46,44)))
	step()
	check(game.swing==0 and game.lane==0,"ambiguous diagonal is not a lane or attack")
	dispatch(e_touch(true,origin))
	dispatch(e_drag(origin+Vector2(3,1),1))
	dispatch(e_touch(false,origin,0,true))
	step()
	check(game.swing==0 and game.touch_queue.is_empty(),"canceled tracked touch / unrelated drag does not strike")
	dispatch(e_touch(true,origin))
	game.toggle_pause()
	game.toggle_pause()
	dispatch(e_touch(false,origin))
	step()
	check(game.swing==0 and game.gestures.pointer==Gesture.NONE,"pause and resume clear active finger")
	send_word("strike")
	step(2)
	check(game.swing>0 and not game.sweep_mesh.visible,"active strike cannot start during wind-up")
	step(4)
	check(game.sweep_mesh.visible,"visible arc starts inside active strike span")
	step(11)
	check(not game.sweep_mesh.visible,"stops drawing the attack outside active span")
	game.start_run()
	check(game.mode=="run" and game.hit_count==0 and game.strikes==0,"fresh run resets action instrumentation")
	for r in Course.schedule():
		if r.kind!=[0,0,0]: rows.append(r)
	for row in rows:
		var intended:Dictionary={"":0,"lane":0,"up":1,"down":2,"strike":3}
		check(row.kind[row.open]==intended[row.cue], "authored lane matches " + str(row))
	var longest_forced_move:=0
	for i in range(1,rows.size()):
		var gap:float=rows[i].at-rows[i-1].at
		check(gap/Course.MAX_SPEED>=.98,"authored hazard gap at top speed")
		longest_forced_move=maxi(longest_forced_move,absi(rows[i].open-rows[i-1].open))
	check(longest_forced_move<=1,"recommended path moves at most one lane per hazard")
	step()
	wire_visual_slots()
	if OS.get_environment("CASTLE_FOOT_PROBE")=="1" and game.actor.reference_skin:
		foot_skeleton=game.actor.reference_skin.skeleton
		for name in ["FootL","FootR"]:
			foot_bones.append(foot_skeleton.find_bone(name))
		check(foot_bones.size()==2 and foot_bones[0]>=0 and foot_bones[1]>=0,"calibrated probe reads real skeleton foot pivots")
	for i in range(6600):
		if game.mode!="run": break
		director()
		step()
		probe_boots()
		actual_chapters[game.current_chapter]=true
		if game.height<=.025 and game.v_up<=.7 and game.crouch<=0.0:
			for side in range(2):
				var phase:float=fposmod(game.actor.stride+float(side)*.5,1.0)
				if phase>=game.actor.plant_duty: continue
				stance_samples+=1
				var sole_target:float=.095*game.actor.scale.y+game.height
				stance_peak_error=maxf(stance_peak_error,absf(game.actor.ankles[side].global_position.y-sole_target))
		check_wraps(game.cuts,previous_tiles,20.0,20.0)
		check_wraps(game.looming,previous_towers,100.0,20.0)
	record("finish_"+game.mode)
	check(game.mode=="complete" and game.meters==Course.FINISH,"actual full course reaches completed screen")
	check(game.hit_count==0 and game.shields==2,"recommended route traverses all hazards without damage")
	check(game.strikes==played.count("strike") and game.strikes>=8,"all replay taps hit exactly once")
	check(played.count("up")>=8 and played.count("down")>=8 and reached.has("lane"),"replay exercises all traversal verbs")
	check(idx==rows.size() and actual_chapters.size()==8,"all hazards and eight chapter identities reached")
	check(game.physics_tick*DT>=85.0 and game.physics_tick*DT<=95.0,"full route duration is about ninety seconds")
	check(game.trail_row_limit<=14,"at most 14 active authored rows")
	check(near_wraps==0 and wraps>100,"no bridge or skyline slot teleports at near-camera depth")
	check(game.header.text=="Sunrise Gate","clear state shows the finish name")
	check(stance_samples>(600 if game.actor.stride_plant else 3000) and stance_peak_error<.04,"stance ankle stays within vertical band, not a skating test")
	var receipt:Dictionary={"simulation_seconds":game.physics_tick*DT,"meters":int(game.meters),"strikes":game.strikes,"hits":game.hit_count,"max_rows":game.trail_row_limit,"wraps":wraps,"near_wraps":near_wraps,"chapters":actual_chapters.size(),"stance_samples":stance_samples,"stance_peak_error":stance_peak_error}
	game.start_btn.pressed.emit()
	check(game.mode=="run" and game.meters==0 and game.shields==2,"real retry resets the course")
	for i in range(400):
		if game.mode!="run": break
		step()
	check(game.mode=="lost" and game.hit_count==2,"player can actually lose when ignoring hazards")
	game.start_btn.pressed.emit()
	check(game.mode=="run" and game.hit_count==0 and game.shields==2,"retry from failure returns to a clean run")
	print("CASTLE: %d checks, %d failed. %s" % [checked,failed,JSON.stringify(receipt)])
	if not out.is_empty():
		var f:=FileAccess.open(out.path_join("run-trace.csv"),FileAccess.WRITE)
		if f: f.store_string("\n".join(plans)+"\n")
		if foot_skeleton:
			var probe:=FileAccess.open(out.path_join("foot-probe.csv"),FileAccess.WRITE)
			if probe: probe.store_string("\n".join(foot_rows)+"\n")
	quit(1 if failed else 0)

func render_demo(out:String)->void:
	for r in Course.schedule():
		if r.kind!=[0,0,0]: rows.append(r)
	for i in range(30): await process_frame
	save_frame(out,"01-opening")
	if OS.get_environment("CASTLE_FACE_RENDER")=="1":
		var eye:Camera3D=game.camera
		game.ui.hide()
		var k:Skeleton3D=game.actor.reference_skin.skeleton
		var h:=k.global_transform * k.get_bone_global_pose(k.find_bone("Head")).origin
		var target:=h+Vector3(0,.27,0)
		if OS.get_environment("CASTLE_ARMOR_PORTRAIT")=="1":
			target=h+Vector3(0,-.03,0)
			eye.position=target+Vector3(-.35,.09,2.51)
		else:
			eye.position=target+Vector3(-.64,.08,1.92)
		eye.look_at(target,Vector3.UP)
		eye.fov=34.0 if OS.get_environment("CASTLE_ARMOR_PORTRAIT")=="1" else 32.0
		await process_frame
		await process_frame
		save_frame(out,"00-portrait")
		quit()
		return
	game.start_btn.pressed.emit()
	var frames:=0
	# Draw the press→jump→landing sequence and a separate sentry example.
	while frames<(439 if OS.get_environment("CASTLE_GAIT_RENDER")=="1" else 229):
		for tick in range(2):
			director()
			step()
		var face_action:=OS.get_environment("CASTLE_FACE_ACTION")=="1"
		if face_action:
			var eye:Camera3D=game.camera
			var k:Skeleton3D=game.actor.reference_skin.skeleton
			var h:=k.global_transform*k.get_bone_global_pose(k.find_bone("Head")).origin
			var target:=h+Vector3(0,-.04,0)
			eye.position=target+Vector3(-1.04,.12,-2.14)
			eye.look_at(target,Vector3.UP)
			eye.fov=44.0
			game.ui.hide()
		await process_frame
		frames+=1
		if frames==47: save_frame(out,"02-chase")
		if frames==76: save_frame(out,"03-jump")
		if frames==151: save_frame(out,"04-under-arch")
		if frames==204: save_frame(out,"05-strike")
	record("render_end")
	print("Rendered actual Godot run: %.2fs %dm %d strikes." % [game.physics_tick*DT,int(game.meters),game.strikes])
	quit()
