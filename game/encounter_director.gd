extends RefCounted
## Authored, seeded encounter phrases. Every wave leaves a navigable option.
const PHRASE_LENGTH := 96.0
var course: String="citadel"
var random:=RandomNumberGenerator.new()
var bag:Array[String]=[]
var last_pattern:String=""

func _draw_pattern() -> String:
	if bag.is_empty():
		bag.assign(["weave","vault","combat","duck","split_path","switchback","gauntlet"])
		if course in ["spires","rift","endless"]:bag.append("fractures")
		for i in range(bag.size()-1,0,-1):
			var j:=random.randi_range(0,i)
			var temporary:String=bag[i]
			bag[i]=bag[j];bag[j]=temporary
		if bag.back()==last_pattern:
			var swap:String=bag[0];bag[0]=bag[-1];bag[-1]=swap
	last_pattern=bag.pop_back()
	return last_pattern

func configure(id: String, seed_value: int) -> void:
	course=id
	random.seed=seed_value
	bag.clear();last_pattern=""

func phrase(index: int, start: float) -> Array[Dictionary]:
	var rows: Array[Dictionary]=[]
	var pattern:String
	if index<4:
		pattern=["weave","vault","combat","duck"][index]
		last_pattern=pattern
	else:
		pattern=_draw_pattern()
	var shift:=0 if index==0 else random.randi_range(0,2)
	match pattern:
		"weave":
			_add(rows,"barrier",0,0,start,shift)
			_trail(rows,1,4,start,shift)
			_add(rows,"barrier",2,29,start,shift)
			_trail(rows,1,36,start,shift)
			_add(rows,"enemy",1,66,start,shift)
		"vault":
			_add(rows,"barrier",1,0,start,shift)
			_trail(rows,1,9,start,shift)
			_add(rows,"beam",2,36,start,shift)
			_trail(rows,0,44,start,shift)
			_add(rows,"enemy",0,70,start,shift)
		"duck":
			_add(rows,"beam",1,0,start,shift)
			_trail(rows,1,8,start,shift)
			_add(rows,"barrier",0,33,start,shift)
			_add(rows,"beam",2,60,start,shift)
			_trail(rows,1,67,start,shift)
		"combat":
			_add(rows,"enemy",1,0,start,shift)
			_trail(rows,1,8,start,shift)
			_add(rows,"enemy",2,36,start,shift)
			_trail(rows,2,44,start,shift)
			_add(rows,"barrier",0,70,start,shift)
		"split_path":
			# Take the clean outside lane or vault the middle for the relic line.
			_add(rows,"barrier",1,0,start,shift)
			_add(rows,"beam",0,0,start,shift)
			_trail(rows,1,5,start,shift)
			_add(rows,"enemy",0,23,start,shift)
			_add(rows,"barrier",2,45,start,shift)
			_trail(rows,0,47,start,shift)
			_add(rows,"beam",1,65,start,shift)
		"switchback":
			# Two alternating openings separated by enough road to change lanes.
			_add(rows,"beam",0,0,start,shift)
			_add(rows,"barrier",2,0,start,shift)
			_trail(rows,1,5,start,shift)
			_add(rows,"barrier",1,23,start,shift)
			_add(rows,"beam",2,23,start,shift)
			_trail(rows,0,28,start,shift)
			_add(rows,"enemy",0,45,start,shift)
			_add(rows,"beam",1,65,start,shift)
		"gauntlet":
			# Chain combat for relics or take the unobstructed lane.
			_add(rows,"enemy",1,0,start,shift)
			_add(rows,"beam",0,0,start,shift)
			_trail(rows,1,5,start,shift)
			_add(rows,"drone",1,24,start,shift)
			_add(rows,"barrier",2,24,start,shift)
			_trail(rows,1,29,start,shift)
			_add(rows,"enemy",2,48,start,shift)
			_add(rows,"barrier",0,66,start,shift)
		"fractures":
			_add(rows,"gap",0,0,start,shift)
			_add(rows,"gap",2,0,start,shift)
			_trail(rows,1,5,start,shift)
			_add(rows,"gap",1,35,start,shift)
			_trail(rows,2,43,start,shift)
			_add(rows,"beam",2,70,start,shift)
	# Add a readable second beat rather than filling all three lanes at once.
	# The first two phrases stay unchanged for new players.
	if index>=2 and course!="training":
		var beat_kind:String=["enemy","beam","barrier","drone"][posmod(index*3+shift,4)]
		_add(rows,beat_kind,0,82,start,shift)
		for i in range(3):_add(rows,"shard",2,81.0+i*2.6,start,shift)
	rows.sort_custom(func(a,b):
		if float(a.at)!=float(b.at):return float(a.at)<float(b.at)
		return int(a.lane)<int(b.lane))
	return rows

func _add(rows: Array[Dictionary], kind: String, lane: int, offset: float, start: float, shift: int) -> void:
	rows.append({"kind":kind,"lane":(lane+shift)%3,"at":start+offset})

func _trail(rows: Array[Dictionary], lane: int, offset: float, start: float, shift: int) -> void:
	for i in range(4): _add(rows,"shard",lane,offset+i*2.7,start,shift)
