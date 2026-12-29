extends SceneTree
func _initialize():
	var n=3072
	var vp=SubViewport.new()
	vp.size=Vector2i(n,n)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.msaa_3d=Viewport.MSAA_4X
	root.add_child(vp)
	vp.add_child(StudioEnv.new())
	var m=EngineModel.new()
	vp.add_child(m)
	var cam=Camera3D.new()
	cam.near=.003
	cam.fov=32
	vp.add_child(cam)
	await process_frame
	var st=EngineState.new()
	st.crank_deg=38
	for a in [
		["Open",22,155,0,.58,.42,1,1410,"block covers intercooler intake exhaust turbo airbox solenoids wiring sensors ac_lines ac_cores engine_mount",0],
		["Core",-11,160,0,.48,.25,1,1190,"block covers intercooler intake exhaust turbo belt airbox solenoids wiring sensors ac_lines ac_cores engine_mount",0],
		["Exploded",-27,56,-135,.85,.45,-1,2950,"covers",.8],
		["Top",0,315,-55,.23,1,-.62,1170,"intercooler",0],
		["Valve",0,328,0,.57,1,-.64,920,"covers intake turbo exhaust intercooler",0],
		["Full",-53,117,0,.52,.49,1,3150,"",.70],
	]:
		for g in m.GROUPS:m.set_group_visible(g,not str(g) in a[8].split(" ") and not str(g) in ["body","shields","heater","recovery"])
		m.set_exploded(a[9])
		m.apply_state(st)
		var target=Vector3(a[1],a[2],a[3])*.001
		cam.position=target+Vector3(a[4],a[5],a[6]).normalized()*a[7]*.001
		cam.look_at(target,Vector3.UP)
		for j in 5:await RenderingServer.frame_post_draw
		var img=vp.get_texture().get_image()
		if n>3000:img.resize(1800,1800,Image.INTERPOLATE_LANCZOS)
		if img.save_png("export/social/"+a[0]+".png") != OK:
			quit(1)
			return
		print(a[0],img.get_size())
	quit()
