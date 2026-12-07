extends RefCounted
## Absolute route is finite for this prototype. Preserve this schema when
## composing timed chunks for seeded endless generation after the slice.
const MAX_SPEED := 22.0
const LOOKAHEAD := 114.0
const FINISH := 1815.0
const CHAPTER_NAMES := ["Dawnbridge","The Lower Gate","Sentinel Walk","The Ramparts","Ember Court","Broken Keep","The Last Watch","Sunrise Gate"]
const START_AT := [0,205,427,654,885,1112,1345,1575]
# Each row is offset, three authored hazard cells, intended lane, and correction.
# 0 clear, 1 hop, 2 slide, 3 strike, 4 full-height obstruction.
const PASSAGES := [
	[[27,[0,1,0],1,"up"],[56,[0,2,0],1,"down"],[85,[0,3,0],1,"strike"],[116,[0,4,4],0,"lane"],[145,[0,1,0],0,""],[177,[0,0,4],1,"lane"]],
	[[25,[4,0,0],1,""],[56,[0,2,4],1,"down"],[83,[1,4,4],0,"up"],[120,[0,0,3],1,"lane"],[153,[4,3,4],1,"strike"],[188,[4,0,0],2,"lane"]],
	[[25,[4,0,2],2,"down"],[60,[4,3,4],1,"strike"],[90,[4,4,0],2,"lane"],[121,[1,0,4],1,"lane"],[147,[4,1,4],1,"up"],[176,[0,2,4],1,"down"],[205,[4,0,0],1,""]],
	[[26,[0,4,4],0,"lane"],[54,[1,4,2],0,"up"],[91,[4,3,4],1,"strike"],[114,[4,2,0],1,"down"],[151,[4,4,0],2,"lane"],[179,[4,0,1],2,"up"],[212,[0,0,4],1,"lane"]],
	[[25,[4,3,4],1,"strike"],[55,[1,4,0],2,"lane"],[84,[4,0,2],2,"down"],[108,[0,1,4],1,"up"],[144,[4,3,0],1,"strike"],[171,[0,4,4],0,"lane"],[199,[2,0,4],0,"down"]],
	[[24,[0,4,4],0,""],[52,[3,4,4],0,"strike"],[76,[1,0,4],0,"up"],[109,[4,0,0],1,"lane"],[140,[4,2,4],1,"down"],[163,[4,3,0],1,"strike"],[194,[4,4,0],2,"lane"],[218,[4,0,1],2,"up"]],
	[[23,[4,4,3],2,"strike"],[48,[4,0,2],2,"down"],[80,[4,0,4],1,"lane"],[103,[4,1,0],1,"up"],[135,[4,3,4],1,"strike"],[161,[0,4,4],0,"lane"],[188,[2,0,4],0,"down"],[213,[0,0,4],1,"lane"]],
	[[25,[0,1,4],1,"up"],[50,[4,2,4],1,"down"],[73,[4,3,0],1,"strike"],[102,[4,4,0],2,"lane"],[127,[4,0,1],2,"up"],[159,[4,3,4],1,"strike"],[184,[0,0,4],1,""],[208,[0,0,0],1,""]],
]

static func schedule()->Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	for idx in range(PASSAGES.size()):
		for event in PASSAGES[idx]:
			var d:float=float(START_AT[idx]+event[0])
			rows.append({"at":d,"kind":event[1],"open":event[2],"cue":event[3],"chapter":idx,"reward":false})
			# Reward follows the obstacle instead of overlapping it, and shares
			# the recommended exit lane. Each row stays local and reproducible.
			rows.append({"at":d+9.0,"kind":[0,0,0],"open":event[2],"cue":"","chapter":idx,"reward":true})
	return rows

static func chapter_at(distance:float)->int:
	for i in range(START_AT.size()-1,-1,-1):
		if distance>=START_AT[i]: return i
	return 0
