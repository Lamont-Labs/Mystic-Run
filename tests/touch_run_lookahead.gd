extends SceneTree
const Director=preload("res://game/encounter_director.gd")
const World=preload("res://game/world.gd")
var errors:Array[String]=[]
var checks:int=0

func _initialize()->void:call_deferred("run")

func check(value:bool, label:String)->void:
	checks+=1
	if not value:errors.append(label)

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.configure()
	world.biome_progression=true
	for boundary in [24.0,120.0,648.0,1200.0,2568.0]:
		world.update(boundary-.05,0)
		var previous:Dictionary={}
		for mesh in world.chunks:previous[mesh.get_meta("station_piece")]=mesh
		world.update(boundary+.05,0)
		var moved:=0
		for mesh in world.chunks:
			var station:int=mesh.get_meta("station_piece")
			if previous.has(station):
				check(mesh==previous[station],"Visible station retains its mesh slot at %s"%boundary)
				check(absf(mesh.position.z-(boundary+.05-station*World.CHUNK))<.002,"Station movement stays continuous")
			else:moved+=1
		check(moved==1,"Only one offscreen chunk is recycled")
	var course:=Director.new()
	course.configure("endless",7321)
	var earlier:=course.phrase(0,0.0)
	check(earlier.filter(func(r):return r.at>=81.0).is_empty(),"Intro remains unchanged")
	for i in range(2,100):
		var phrase:Array[Dictionary]=course.phrase(i,0)
		var beats:=phrase.filter(func(row):return row.at>=81 and row.kind!="shard")
		var rewards:=phrase.filter(func(row):return row.at>=81 and row.kind=="shard")
		check(beats.size()==1 and rewards.size()==3,"One extra readable beat and a short alternative reward trail")
		if not beats.is_empty() and not rewards.is_empty():
			check(beats[0].lane!=rewards[0].lane,"Extra beat leaves the reward lane clear")
			check(96.0-float(beats[0].at)>=14.0,"At max speed the next phrase leaves time to move")
	root.remove_child(world)
	world.free()
	print("TOUCH_LOOKAHEAD_QA ",JSON.stringify({"checks":checks,"failures":errors}))
	quit(0 if errors.is_empty() else 1)
