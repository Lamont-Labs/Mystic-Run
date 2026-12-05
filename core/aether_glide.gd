extends RefCounted
## Pure station-space traversal contract shared by the runner and scenery.
## Gameplay decides which courses may use it; this helper never touches profiles.

const FIRST_START := 315.0
const LENGTH := 72.0
const PERIOD := 640.0
const GUARD := 8.0
const RAMP := 21.0
const MAX_HEIGHT := 4.8
const REWARD_OFFSETS := [11.0,17.0,23.0,29.0,43.0,49.0,55.0,61.0]


static func _record(index: int) -> Dictionary:
	var start := FIRST_START+float(index)*PERIOD
	return {"start":start,"end":start+LENGTH}


static func window_at(distance: float) -> Dictionary:
	if not is_finite(distance) or distance<FIRST_START:
		return {}
	var slot := floori((distance-FIRST_START)/PERIOD)
	var section := _record(slot)
	return section if distance<float(section.end) else {}


static func active_at(distance: float) -> bool:
	return not window_at(distance).is_empty()


static func height_at(distance: float) -> float:
	var section := window_at(distance)
	if section.is_empty():
		return 0.0
	var edge := minf(distance-float(section.start),float(section.end)-distance)
	return MAX_HEIGHT*smoothstep(0.0,RAMP,edge)


static func blocks_hazard(marker: float) -> bool:
	if not is_finite(marker) or marker<FIRST_START-GUARD:
		return false
	var slot := floori((marker-(FIRST_START-GUARD))/PERIOD)
	var section := _record(slot)
	return marker<=float(section.end)+GUARD


static func upcoming_windows(distance: float, lookahead: float) -> Array[Dictionary]:
	var windows: Array[Dictionary]=[]
	if not is_finite(distance) or not is_finite(lookahead) or lookahead<0.0:
		return windows
	var first := maxi(0,floori((distance-FIRST_START-LENGTH)/PERIOD)+1)
	var last := floori((distance+lookahead-FIRST_START)/PERIOD)
	for index in range(first,last+1):
		windows.append(_record(index))
	return windows


static func rewards_for(start: float) -> Array[Dictionary]:
	var rows: Array[Dictionary]=[]
	var section := window_at(start)
	if section.is_empty() or not is_equal_approx(start,float(section.start)):
		return rows
	var slot := floori((start-FIRST_START)/PERIOD)
	var near_edge: int=0 if slot%2==0 else 2
	# Lead in and return down the centre; the wider second change has twice the time.
	var trail := [1,1,near_edge,near_edge,2-near_edge,2-near_edge,1,1]
	for i in range(REWARD_OFFSETS.size()):
		rows.append({"station":start+float(REWARD_OFFSETS[i]),"lane":trail[i]})
	return rows
