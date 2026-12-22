extends SceneTree
## Direct Godot rendering-data validation for all 36 commander crests.
## Run: godot --headless --path . --script res://tests/test_captain_visuals.gd
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var unique_mesh := {}
	var unique_badge := {}
	for id in AoDCaptainData.ids():
		var cap := AoDCaptainData.get_captain(id)
		var mesh := AoDCaptainFX.mesh(str(cap["fx"]))
		var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var hash := var_to_str(verts).sha256_text()
		if verts.is_empty() or unique_mesh.has(hash) or mesh!=AoDCaptainFX.mesh(str(cap["fx"])):
			print("FAIL duplicate or invalid captain crest mesh: ",id)
			quit(1)
			return
		unique_mesh[hash]=id
		var badge := AoDCaptainFX.badge(id)
		var rgba := badge.get_image().get_data().hex_encode().sha256_text()
		if badge.get_size()!=Vector2(96,96) or unique_badge.has(rgba) or badge!=AoDCaptainFX.badge(id):
			print("FAIL duplicate or invalid captain badge: ",id)
			quit(1)
			return
		unique_badge[rgba]=id
	var panel := AoDCaptainSelect.new()
	root.add_child(panel)
	await process_frame
	panel.show_selector("ysendra")
	if panel.roster_list.item_count!=36 or panel.selected_id!="ysendra" or panel.details.text.find("Santuario de auroras")<0:
		print("FAIL captain selection/detail")
		quit(1)
		return
	panel.dismiss()
	var vfx := AoDVFX.new()
	root.add_child(vfx)
	vfx.visual_speed = 5.0
	var animations := 0
	for id in AoDCaptainData.ids():
		AoDCaptainFX.play(vfx,id,Vector3.ZERO,[Vector3.LEFT,Vector3.RIGHT],true)
		if vfx.get_child_count() < 2 or vfx.get_child_count() > 6:
			print("FAIL captain FX node budget: ",id)
			quit(1)
			return
		var crest := vfx.get_child(0) as MeshInstance3D
		var initial := crest.scale.x
		await create_timer(.055).timeout
		await process_frame
		if not is_instance_valid(crest) or crest.scale.x <= initial:
			print("FAIL captain FX animation did not scale: ",id," initial ",initial," valid ",is_instance_valid(crest)," now ",crest.scale if is_instance_valid(crest) else null)
			quit(1)
			return
		await create_timer(.22).timeout
		if vfx.get_child_count() != 0:
			print("FAIL captain FX retained nodes: ",id)
			quit(1)
			return
		animations += 1
	print("PASS ",unique_mesh.size()," unique meshes; ",unique_badge.size()," unique badges; UI 36 choices and details; ",animations," EX tweens scaled, released, budgeted")
	quit(0)
