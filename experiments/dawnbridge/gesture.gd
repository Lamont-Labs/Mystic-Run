extends RefCounted
## Each tracked finger commits at most one action. Release only commits an
## untouched tap or a fast between-frame swipe with no drag event.
const NONE := -2
const TAP_SLOP := 0.019
const SWIPE := 0.046
const DOMINANCE := 1.20
const TAP_LIMIT := 0.24
var pointer := NONE
var origin := Vector2.ZERO
var began := 0.0
var furthest := 0.0
var consumed := false

func begin(id:int, pos:Vector2, now:float)->void:
	if pointer != NONE: return
	pointer=id
	origin=pos
	began=now
	furthest=0.0
	consumed=false

func reset()->void:
	pointer=NONE

func move(id:int, pos:Vector2, width:float)->String:
	if id != pointer or consumed: return ""
	var d:Vector2=(pos-origin)/maxf(1.0,width)
	furthest=maxf(furthest,d.length())
	var ax:=absf(d.x)
	var ay:=absf(d.y)
	var major:=maxf(ax,ay)
	var minor:=minf(ax,ay)
	if major<SWIPE or major<minor*DOMINANCE: return ""
	consumed=true
	if ax>ay: return "right" if d.x>0.0 else "left"
	return "down" if d.y>0.0 else "up"

func end(id:int, pos:Vector2, width:float, now:float, canceled:bool)->String:
	if id!=pointer: return ""
	var result:=""
	if not canceled and not consumed:
		result=move(id,pos,width)
		if result.is_empty() and furthest<=TAP_SLOP and now-began<=TAP_LIMIT:
			result="strike"
	reset()
	return result
