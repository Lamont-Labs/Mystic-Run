extends SceneTree
const Director=preload("res://game/encounter_director.gd")
const PHRASES:=84
const FIRST_SEED:=100
const SEEDS:=64
const TOP_SPEED:=24.0
const REACTION:=.25
const LANE_SEC:=.19
var failures:Array[String]=[]
var count:int=0

func _initialize()->void:call_deferred("run")

func check(ok:bool, label:String)->void:
	count+=1
	if not ok and failures.size()<20:failures.append(label)

func signature(rows:Array[Dictionary])->String:return JSON.stringify(rows)

func run()->void:
	var totals:Dictionary={}
	for course in ["citadel","spires","rift","endless"]:
		var pattern_ids:Dictionary={}
		var seeds_hazard:=0
		var seeds_choices:=0
		for seed in range(FIRST_SEED,FIRST_SEED+SEEDS):
			var director:=Director.new();director.configure(course,seed)
			var repeat:=Director.new();repeat.configure(course,seed)
			var previous:=""
			var previous_station:=-100.0
			var reachable:=[0,1,2]
			for i in range(PHRASES):
				var start:float=i*Director.PHRASE_LENGTH+64
				var rows:=director.phrase(i,start)
				check(signature(rows)==signature(repeat.phrase(i,start)),"Same course, seed, and phrase must replay identically")
				check(previous!=director.last_pattern,"Adjacent phrases must differ, including bag boundaries")
				previous=director.last_pattern;pattern_ids[previous]=true
				var hazards:Dictionary={}
				for row in rows:
					if row.kind!="shard":
						var at:float=row.at
						hazards.get_or_add(at,[]).append(int(row.lane))
						seeds_hazard+=1
				var stations:Array=hazards.keys()
				stations.sort()
				for station in stations:
					var blocked:Array=hazards[station]
					if blocked.size()==2:seeds_choices+=1
					check(blocked.size()<3,"At least one lane stays open")
					var time_budget:=maxf(0,float(station-previous_station)/TOP_SPEED-REACTION)
					var next:Array=[]
					for lane in range(3):
						if blocked.has(lane):continue
						for from in reachable:
							if absf(lane-from)*LANE_SEC<=time_budget:
								next.append(lane)
								break
					check(not next.is_empty(),"A sting-free path exists without attacks or jumps")
					reachable=next;previous_station=station
		var total_minutes:float=SEEDS*PHRASES*Director.PHRASE_LENGTH/TOP_SPEED/60
		var pattern_names:=pattern_ids.keys();pattern_names.sort()
		totals[course]={"patterns":pattern_names,"hazards_per_min_at_24_mps":snappedf(seeds_hazard/total_minutes,.1),"two_lane_choice_gates_per_min":snappedf(seeds_choices/total_minutes,.1)}
	print("RHYTHM_QA "+JSON.stringify({"checks":count,"failures":failures,"metrics":totals,"scope":"Generated layout solver, no phone or third-party timing claims"}))
	quit(0 if failures.is_empty() else 1)
