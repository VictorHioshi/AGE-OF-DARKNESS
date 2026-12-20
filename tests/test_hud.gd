extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var passed := 0
	var failed := 0
	for dims in [Vector2i(1920, 1080), Vector2i(2400, 1080), Vector2i(2520, 1080)]:
		var vp := SubViewport.new()
		vp.size = dims
		root.add_child(vp)
		var hud := AoDHud.new()
		vp.add_child(hud)
		var m := AoDMatch.create_new(808)
		AoDPhases.start_match(m)
		var p: AoDPlayerState = m.players[0]
		p.level = 4
		p.xp = 3
		p.gold = 6
		hud.show_game(m, false)
		await process_frame
		await process_frame
		var checks := [
			hud.level_label.text.ends_with("4"),
			hud.xp_label.text == "3/8 XP · Faltan 5",
			is_equal_approx(hud.xp_bar.value, 3.0),
			is_equal_approx(hud.xp_bar.max_value, 8.0),
			hud.capacity_label.text == "Ejército 0/4",
			hud.gold_label.text == "Oro 6",
			not hud.button_xp.disabled,
			hud.shop_cards.size() == 5,
			hud.bench_slots.size() == 8,
		]
		for control in [hud.top_bar, hud.shop_panel, hud.bench_panel, hud.synergy_panel]:
			var rect: Rect2 = control.get_global_rect()
			var fits: bool = rect.position.x >= -0.1 and rect.position.y >= -0.1 and rect.end.x <= dims.x + 0.1 and rect.end.y <= dims.y + 0.1
			if not fits:
				print("FAIL bounds ", dims, " ", control.name, " ", rect)
			checks.append(fits)
		checks.append(not hud.shop_panel.get_global_rect().intersects(hud.bench_panel.get_global_rect()))
		p.gold = 0
		hud.update_top(m)
		checks.append(hud.button_xp.disabled)
		p.level = AoDDefs.MAX_LEVEL
		hud.update_top(m)
		checks.append(hud.xp_label.text == "Nivel máximo" and hud.button_xp.disabled)
		hud._toggle_side("rival")
		checks.append(hud.side_panel.visible and hud.rival_detail.text.contains("Vida: 100/100"))
		hud._toggle_side("equipment")
		checks.append(hud.rival_detail.text.contains("aún no está disponible"))
		for i in checks.size():
			if checks[i]:
				passed += 1
			else:
				failed += 1
				print("FAIL HUD ", dims, " check ", i)
		vp.queue_free()
		await process_frame
	print("HUD: ", passed, " aprobadas, ", failed, " fallidas")
	quit(0 if failed == 0 else 1)
