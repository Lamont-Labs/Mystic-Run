extends RefCounted
## A fixed Endless comparison that never contributes to the adventure journal.
const START := 1200.0
const SPEED := 24.0
const SECONDS := 60.0
const SPAN := SPEED * SECONDS
const FINISH := START + SPAN
const LEAD_IN := 39.0
const END_CLEARANCE := 18.0
const SEED := 846731
const FIRST_PHRASE := 12
const RUNNERS := ["knight","gargoyle"]
const CONTROLS := ["lane_swipe","thumb","tilt"]
const CONTROL_NAMES := {"lane_swipe":"SWIPE","thumb":"THUMB","tilt":"TILT"}

static func metres(absolute_distance:float) -> float:
	return clampf(absolute_distance-START,0.0,SPAN)

static func time_left(absolute_distance:float) -> int:
	return clampi(ceili((SPAN-metres(absolute_distance))/SPEED),0,int(SECONDS))
