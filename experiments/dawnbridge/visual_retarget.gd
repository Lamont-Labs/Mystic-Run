extends RefCounted
## Transfer only pose deltas from preserved motor visual pivots. Neither
## collision nor command handling depends on this render skin.
var skeleton:Skeleton3D
var actor:Node3D
var bindings:Array[Dictionary]=[]

func bind(root:Node3D, skel:Skeleton3D, map:Dictionary)->bool:
	actor=root
	skeleton=skel
	var base:=actor.global_transform.affine_inverse()
	for name:String in map:
		var bone:=skeleton.find_bone(name)
		if bone<0:
			bindings.clear()
			return false
		var source:Node3D=map[name]
		var neutral:=base*source.global_transform
		var center:Transform3D=skeleton.get_bone_global_rest(bone)
		bindings.append({"bone":bone,"source":source,"inv":neutral.affine_inverse(),"rest":center})
	return bindings.size()==17

func apply_pose()->void:
	var base:=actor.global_transform.affine_inverse()
	for entry:Dictionary in bindings:
		var source:Node3D=entry.source
		var current:=base*source.global_transform
		var target:Transform3D=current*entry.inv*entry.rest
		skeleton.set_bone_global_pose_override(entry.bone,target,1.0,true)
	skeleton.force_update_all_bone_transforms()
