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
			hud.xp_label.text == "3/8 EXP" and hud.xp_label.tooltip_text == "Faltan 5 EXP",
			is_equal_approx(hud.xp_bar.value, 3.0),
			is_equal_approx(hud.xp_bar.max_value, 8.0),
			hud.capacity_label.text == "0/4",
			hud.gold_label.text == "6",
			not hud.button_xp.disabled,
			hud.shop_cards.size() == 5,
			hud.bench_slots.size() == 8,
		]
		for control in [hud.top_bar, hud.shop_panel, hud.bench_panel, hud.synergy_panel, hud.dock]:
			var rect: Rect2 = control.get_global_rect()
			var fits: bool = rect.position.x >= -0.1 and rect.position.y >= -0.1 and rect.end.x <= dims.x + 0.1 and rect.end.y <= dims.y + 0.1
			if not fits:
				print("FAIL bounds ", dims, " ", control.name, " ", rect)
			checks.append(fits)
		checks.append(not hud.shop_panel.get_global_rect().intersects(hud.bench_panel.get_global_rect()))
		checks.append(hud.shop_panel.visible and hud.synergy_collapsed and not hud.synergy_list.visible)
		checks.append(hud.shop_panel.position.x > 0 and absf(hud.shop_panel.get_rect().get_center().x - dims.x / 2.0) < 1.0)
		# Every offer uses a full-body texture, not a small portrait.
		for card in hud.shop_cards:
			checks.append(card is AoDPedestal and ResourceLoader.exists("res://assets/models/%s.glb" % card.hero_id) and card.preview_bank != null and card.size.y >= 474 and card.get_theme_stylebox("normal") is StyleBoxEmpty)
		checks.append(hud.shop_panel.get_theme_stylebox("panel") is StyleBoxEmpty)
		checks.append(hud.bench_panel.get_theme_stylebox("panel") is StyleBoxEmpty)
		hud.close_for_board()
		checks.append(not hud.shop_panel.visible and not hud.unit_panel.visible and not hud.side_panel.visible and not hud.synergy_list.visible)
		checks.append(hud.bench_panel.visible and hud.dock.visible and hud.bench_index_at(hud.bench_slots[0].get_global_rect().get_center()) == 0)
		var unit := AoDUnit.new(901, "yura")
		unit.bench_index = 0
		p.bench[0] = unit
		hud.update_bench(m)
		checks.append(hud.bench_slots[0].preview_bank != null and ResourceLoader.exists("res://assets/models/yura.glb") and hud.bench_slots[0].hero_id == "yura")
		var bought := [-1]
		hud.buy_requested.connect(func(id): bought[0] = id)
		hud._on_shop_card_pressed(0)
		checks.append(bought[0] == p.shop[0].offer_id)
		var inspected := [false]
		hud.unit_inspect_requested.connect(func(uid): inspected[0] = uid == unit.uid; hud.show_unit_panel(unit, m))
		hud._bench_down(0)
		hud._process(0.46)
		checks.append(inspected[0] and hud.unit_panel.visible and not hud.shop_panel.visible)
		hud._bench_hold_index = -1
		hud._process(8.0)
		checks.append(not hud.unit_panel.visible)
		hud.show_unit_panel(unit, m)
		hud.close_for_board()
		checks.append(not hud.unit_panel.visible)
		hud.set_combat(true)
		checks.append(not hud.shop_panel.visible and not hud.bench_panel.visible and not hud.dock.visible)
		hud.set_combat(false)
		hud.set_shop_open(true)
		checks.append(hud.shop_panel.visible and hud.dock.visible)
		p.gold = 0
		hud.update_top(m)
		checks.append(hud.button_xp.disabled)
		p.level = AoDDefs.MAX_LEVEL
		hud.update_top(m)
		checks.append(hud.xp_label.text == "EXP MAX" and hud.button_xp.disabled and is_equal_approx(hud.xp_bar.value, hud.xp_bar.max_value))
		hud._toggle_side("rival")
		checks.append(hud.rival_preview.visible and hud.rival_preview.subtitle.text.contains("Vida 100/100"))
		hud._toggle_side("equipment")
		checks.append(hud.rival_detail.text.contains("Selecciona un héroe") or hud.rival_detail.text.contains("3 objetos"))
		checks.append(hud.phase_panel.size.y < 90)
		checks.append(hud.top_bar.size.y <= 180)
		checks.append(not hud.xp_label.get_global_rect().intersects(hud.level_label.get_global_rect()))
		checks.append(not hud.capacity_label.get_global_rect().intersects(hud.gold_label.get_global_rect()))
		checks.append(hud.hp_label_player.text == "Vida 100" and hud.hp_bar_player.value == 100 and hud.hp_label_enemy.text == "Rival 100" and hud.hp_bar_enemy.value == 100)
		checks.append(hud.speed_button.text == "×1")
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
