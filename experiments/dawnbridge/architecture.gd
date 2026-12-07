extends RefCounted
## Cut-stone art around the existing obstacle envelope; no collision is authored here.

static func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var pts: Array[Vector3] = [a,b,c,a,c,d]
	# Godot's front faces wind clockwise. Keep a deterministic outward-facing surface.
	if (b-a).cross(c-a).dot(normal) > 0.0:
		pts = [a,c,b,a,d,c]
	for p in pts:
		s.set_normal(normal.normalized())
		s.add_vertex(p)

static func cut(parent: Node3D, pos: Vector3, dimensions: Vector3, chamfer: float, dye: Material) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := dimensions * .5
	var q := minf(chamfer, minf(h.x,minf(h.y,h.z))*.62)
	var layers: Array = []
	for j in range(4):
		var outside := j == 0 or j == 3
		var x := h.x-q if outside else h.x
		var y := h.y-q if outside else h.y
		var z := [-h.z,-h.z+q,h.z-q,h.z][j] as float
		var t := q * (.52 if outside else 1.0)
		layers.append([Vector3(-x+t,-y,z),Vector3(x-t,-y,z),Vector3(x,-y+t,z),Vector3(x,y-t,z),
			Vector3(x-t,y,z),Vector3(-x+t,y,z),Vector3(-x,y-t,z),Vector3(-x,-y+t,z)])
	for j in range(3):
		for i in range(8):
			var a:Vector3=layers[j][i]
			var b:Vector3=layers[j][(i+1)%8]
			var c:Vector3=layers[j+1][(i+1)%8]
			var d:Vector3=layers[j+1][i]
			var n:=Vector3(a.x+b.x+c.x+d.x,a.y+b.y+c.y+d.y,0).normalized()
			if j==0: n=(n+Vector3(0,0,-.68)).normalized()
			if j==2: n=(n+Vector3(0,0,.68)).normalized()
			_quad(s,a,b,c,d,n)
	for side in [0,3]:
		var layer:Array=layers[side]
		var n:=Vector3(0,0,-1.0 if side==0 else 1.0)
		for k in range(1,7):
			var a:Vector3=layer[0]
			var b:Vector3=layer[k]
			var c:Vector3=layer[k+1]
			if (b-a).cross(c-a).dot(n)>0:
				var swap:=b;b=c;c=swap
			for p in [a,b,c]:
				s.set_normal(n);s.add_vertex(p)
	var model:=MeshInstance3D.new()
	model.mesh=s.commit();model.material_override=dye;model.position=pos
	parent.add_child(model)
	return model

static func _ring_point(t:float, width:float, rise:float, datum:float, z:float)->Vector3:
	return Vector3(width*cos(t),datum+rise*sin(t),z)

static func block_of_arch(parent:Node3D,a:float,b:float,rise:float,datum:float,width:float,back:float,depth:float,outer:float,inset:float,m:Material)->void:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in range(4):
		var lo:=lerpf(a,b,float(part)/4.0)
		var hi:=lerpf(a,b,float(part+1)/4.0)
		var f:=back+depth
		var i0:=_ring_point(lo,width+inset,rise+inset,datum,f)
		var i1:=_ring_point(hi,width+inset,rise+inset,datum,f)
		var o0:=_ring_point(lo,width+outer,rise+outer,datum,f)
		var o1:=_ring_point(hi,width+outer,rise+outer,datum,f)
		var j0:=_ring_point(lo,width+inset,rise+inset,datum,back)
		var j1:=_ring_point(hi,width+inset,rise+inset,datum,back)
		var p0:=_ring_point(lo,width+outer,rise+outer,datum,back)
		var p1:=_ring_point(hi,width+outer,rise+outer,datum,back)
		var mid:=(lo+hi)*.5
		var ray:=Vector3(cos(mid),sin(mid)*1.3,0)
		_quad(s,i0,o0,o1,i1,Vector3.BACK)
		_quad(s,j0,j1,p1,p0,Vector3.FORWARD)
		_quad(s,j0,i0,i1,j1,-ray)
		_quad(s,o0,p0,p1,o1,ray)
		if part==0: _quad(s,i0,j0,p0,o0,Vector3(sin(lo),-cos(lo),0))
		if part==3: _quad(s,i1,o1,p1,j1,Vector3(-sin(hi),cos(hi),0))
	var mesh:=MeshInstance3D.new()
	mesh.mesh=s.commit();mesh.material_override=m;parent.add_child(mesh)

static func portal(parent:Node3D,chapter:int,shadow:Material,stone:Material,cut_trim:Material,metal:Material)->void:
	var rise:=1.68+.26*float(chapter%3)
	for sign in [-1.0,1.0]:
		var x:float=sign*3.96
		cut(parent,Vector3(x,.35,0),Vector3(1.14,.70,1.08),.096,shadow)
		cut(parent,Vector3(x,.78,0),Vector3(.96,.21,.97),.078,cut_trim)
		for course in range(8):
			var z:float=.022*sin(float(course)*2.281)
			cut(parent,Vector3(x,1.08+.426*course,z),Vector3(.74,.405,.74),.052,stone)
		cut(parent,Vector3(x,4.43,0),Vector3(.91,.26,.90),.059,cut_trim)
		cut(parent,Vector3(x,2.80,.399),Vector3(.33,2.19,.08),.032,shadow)
		cut(parent,Vector3(x,2.82,.451),Vector3(.106,1.70,.064),.026,metal)
	for step in range(15):
		var a:=PI*step/15.0+.004
		var b:=PI*(step+1)/15.0-.004
		block_of_arch(parent,a,b,rise,4.53,3.55,-.46,.92,.68,.018,stone)
	block_of_arch(parent,0.,PI,rise,4.53,3.55,.463,.082,.096,.014,cut_trim)
	block_of_arch(parent,0.,PI,rise,4.53,3.55,.463,.067,.667,.578,cut_trim)
	var key:=cut(parent,Vector3(0,4.88+rise,.565),Vector3(.45,.43,.20),.063,metal)
	key.rotation.z=PI*.25
