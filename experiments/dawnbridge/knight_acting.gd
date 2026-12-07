extends RefCounted
## Hand-set silhouette keys for a full run cycle:
## plant, absorb, pass, push, other plant, absorb, pass, push.
## Angles are local radians: thigh, knee, upper arm. Visual only.
const KEYS := [
	Vector3(.78,.22,-.55),Vector3(.40,.58,-.33),
	Vector3(-.05,.27,.09),Vector3(-.49,.49,.48),
	Vector3(-.60,1.32,.59),Vector3(-.31,1.41,.35),
	Vector3(.37,1.03,-.14),Vector3(.82,.39,-.52),
]
const HEIGHT := [.857,.823,.845,.889,.857,.823,.845,.889]

static func key_at(phase:float, side:int)->Vector3:
	var p:=fposmod(phase+float(side)*.5,1.0)*KEYS.size()
	var i:=floori(p)
	return KEYS[i].lerp(KEYS[(i+1)%KEYS.size()],smoothstep(0.0,1.0,p-float(i)))

static func hip_at(phase:float)->float:
	var p:=fposmod(phase,1.0)*HEIGHT.size()
	var i:=floori(p)
	return lerpf(HEIGHT[i],HEIGHT[(i+1)%HEIGHT.size()],smoothstep(0.0,1.0,p-float(i)))
