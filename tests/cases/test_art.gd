extends RefCounted
var suite_name := "Recursos artísticos y Yura 3D 0.7"

func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []
	for id in AoDHeroData.HEROES:
		var sprite_path := "res://assets/sprites/yura_atlas.webp" if id == "yura" else "res://assets/sprites/%s.webp" % id
		var portrait_path := "res://assets/portraits/%s.webp" % id
		for path in [sprite_path, portrait_path]:
			var texture := load(path) as Texture2D
			if texture != null and texture.get_width() >= 192:
				passed += 1
			else:
				failed += 1
				messages.append("Textura no válida: " + path)
	AoDHeroView.use_yura_3d = true
	var piece := AoDHeroView.new()
	piece.setup("yura", 1, 0)
	piece.play_state("death")
	piece._process(1.5)
	piece.reset_for_preparation()
	if not piece.dead and piece.yura_rig != null and piece.model_root.visible and piece.hp_bar_fill.visible and piece.anim_state == "idle":
		passed += 1
	else:
		failed += 1
		messages.append("Yura no recuperó su vista al empezar otra ronda")
	var checks := []
	var rig := piece.yura_rig
	checks.append(rig != null and piece.anime_sprite == null)
	if rig != null:
		checks.append(rig.skeleton.get_bone_count() == 19)
		checks.append(rig.mesh_instance.skin.get_bind_count() == 19)
		checks.append(rig.triangle_count > 2000 and rig.triangle_count < 15000)
		var before := rig.skeleton.get_bone_pose_rotation(3)
		rig.pose("attack",.21,1.0,false,0)
		checks.append(not before.is_equal_approx(rig.skeleton.get_bone_pose_rotation(3)))
		var leg_before := rig.skeleton.get_bone_pose_rotation(9)
		rig.pose("walk",.2,.16,true,0)
		checks.append(not leg_before.is_equal_approx(rig.skeleton.get_bone_pose_rotation(9)))
		var base_mesh := rig.mesh_instance.mesh
		piece.set_star(3)
		checks.append(piece.yura_rig.mesh_instance.mesh != base_mesh and piece.yura_rig.rank == 3)
		piece.set_awakened(true)
		checks.append(piece.yura_rig.eclipse and piece.yura_rig.mesh_instance.mesh != base_mesh)
		AoDHeroView.use_yura_3d = false
		piece.refresh_visual_mode()
		checks.append(piece.yura_rig == null and piece.anime_sprite != null)
		AoDHeroView.use_yura_3d = true
		piece.refresh_visual_mode()
		checks.append(piece.yura_rig != null and piece.anime_sprite == null)
	for i in checks.size():
		if checks[i]:
			passed += 1
		else:
			failed += 1
			messages.append("Yura 3D: comprobación %d fallida" % i)
	AoDHeroView.use_yura_3d = false
	piece.free()
	return {"passed": passed, "failed": failed, "messages": messages}
