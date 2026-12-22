extends SceneTree
## Check the real projected plane and painted plate in both landscape ratios.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var count := 0
	var errors := 0
	for dimensions in [Vector2i(1920, 1080), Vector2i(2400, 1080), Vector2i(2520, 1080)]:
		var viewport := SubViewport.new()
		viewport.size = dimensions
		viewport.own_world_3d = true
		root.add_child(viewport)
		var camera_rig := AoDCameraRig.new()
		viewport.add_child(camera_rig)
		var art := AoDArenaArt.new()
		viewport.add_child(art)
		camera_rig.zoom_changed.connect(art.set_zoom)
		var board := AoDBoardView.new()
		viewport.add_child(board)
		for active in [false, true]:
			board.set_tactical_grid(active)
			if board.tactical_grid.visible == active:
				count += 1
			else:
				errors += 1
		board.set_combat(true)
		board.set_tactical_grid(true)
		if not board.tactical_grid.visible:
			count += 1
		else:
			errors += 1
		board.set_combat(false)
		board.set_tactical_grid(true)
		board.clear_highlights()
		if not board.tactical_grid.visible:
			count += 1
		else:
			errors += 1
		for combat in [false, true]:
			camera_rig.set_combat_zoom(combat, false)
			await process_frame
			var screen_size := Vector2(dimensions)
			var plate := art.art
			var covers := plate.position.x <= 0.1 and plate.position.y <= 0.1 and plate.position.x + plate.size.x >= screen_size.x - 0.1 and plate.position.y + plate.size.y >= screen_size.y - 0.1
			if not covers:
				errors += 1
				print("FAIL plate coverage ", dimensions, " ", plate.get_rect())
			else:
				count += 1
			var camera := camera_rig.camera
			for y in 8:
				for x in 8:
					var world := board.tile_world(Vector2i(x,y))
					var pixel := camera.unproject_position(world)
					var ray_from := camera.project_ray_origin(pixel)
					var ray := camera.project_ray_normal(pixel)
					var hit := ray_from + ray * ((0.04 - ray_from.y) / ray.y)
					if not Rect2(Vector2.ZERO, screen_size).has_point(pixel) or hit.distance_to(world) > 0.015:
						errors += 1
						print("FAIL projected cell ", dimensions, " ", combat, " ", world, " ", pixel)
					else:
						count += 1
			# Compare independent calibrated reference corners with projected
			# geometry: the painted trapezoid is not stretched on ultrawide.
			var corners := [Vector3(AoDBoardView.world_x(-0.5), 0, AoDBoardView.world_z(-0.5)), Vector3(AoDBoardView.world_x(7.5), 0, AoDBoardView.world_z(-0.5)), Vector3(AoDBoardView.world_x(-0.5), 0, AoDBoardView.world_z(7.5)), Vector3(AoDBoardView.world_x(7.5), 0, AoDBoardView.world_z(7.5))]
			var pixels := [Vector2(584,259), Vector2(1096,259), Vector2(435,650), Vector2(1245,650)]
			for i in 4:
				var expected: Vector2 = plate.position + pixels[i] / Vector2(1672,941) * plate.size
				if camera.unproject_position(corners[i]).distance_to(expected) > 20.0:
					errors += 1
					print("FAIL alignment ", dimensions, " ", combat, " ", i)
				else:
					count += 1
		viewport.queue_free()
		await process_frame
	print("Viewport: ", count, " aprobadas, ", errors, " fallidas")
	quit(0 if errors == 0 else 1)
