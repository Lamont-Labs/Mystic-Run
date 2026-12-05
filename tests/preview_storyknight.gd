extends SceneTree
## Renders the live Godot model with its real rig, not the menu illustration.
func _initialize()->void:
	root.size=Vector2i(720,1280)
	call_deferred("run")

func run()->void:
	var output:String=""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-dir="):output=argument.get_slice("=",1)
	if output.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
	var stage:=Node3D.new();root.add_child(stage)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("c4b2cf")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("c7d8ef");env.ambient_light_energy=.40
	var world:=WorldEnvironment.new();world.environment=env;stage.add_child(world)
	for spec in [[Vector3(-32,-33,0),Color("ffe0b0"),.72],[Vector3(-25,143,0),Color("98cafa"),.43]]:
		var e:=DirectionalLight3D.new();e.rotation_degrees=spec[0];e.light_color=spec[1];e.light_energy=spec[2];stage.add_child(e)
	var podium:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(22,22);podium.mesh=plane
	var stone:=StandardMaterial3D.new();stone.albedo_color=Color("8a789b");stone.roughness=.94
	podium.material_override=stone;stage.add_child(podium)
	var knight:Node3D=load("res://game/hero.gd").new()
	knight.configure("knight");stage.add_child(knight);knight.use_live_rig(true)
	knight.facing=0;knight.reduced_motion=true
	var cam:=Camera3D.new();cam.fov=34;stage.add_child(cam)
	for frame in range(20):
		knight.animate(1.0/60)
		await process_frame
	for view in ["front","rear"]:
		cam.position=Vector3(1.64,1.56,4.25) if view=="front" else Vector3(-1.22,1.49,-4.10)
		cam.look_at(Vector3(0,1.03,0));await process_frame
		await RenderingServer.frame_post_draw
		var saved:=root.get_texture().get_image().save_png(output.path_join("storybook-knight-"+view+".png"))
		if saved!=OK:quit(1);return
	cam.position=Vector3(.63,1.93,2.02)
	cam.look_at(Vector3(0,1.70,.04));cam.fov=36
	knight.set_expression("determined")
	for i in range(28):
		knight.animate(1.0/60)
		await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(output.path_join("storybook-knight-expression.png"))!=OK:quit(1);return
	print("STORYBOOK_KNIGHT_RENDER live_rig=",knight.live_rig," bones=",knight.skeleton.get_bone_count())
	quit(0)
