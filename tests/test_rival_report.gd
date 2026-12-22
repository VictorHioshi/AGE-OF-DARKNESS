extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", name)

func _labels(node: Node) -> String:
	var out := ""
	if node is Label: out += node.text + "\n"
	for c in node.get_children(): out += _labels(c)
	return out

func _run() -> void:
	for dims in [Vector2i(1920,1080), Vector2i(2400,1080),Vector2i(2520,1080)]:
		var vp := SubViewport.new()
		vp.size = dims
		root.add_child(vp)
		var hud := AoDHud.new()
		vp.add_child(hud)
		var m := AoDMatch.create_new(808)
		AoDPhases.start_match(m)
		m.players[1].board.clear()
		var u := AoDUnit.new(501,"yura")
		u.star=2
		u.board_pos=Vector2i(2,1)
		u.location=AoDDefs.UnitLocation.BOARD
		u.equipment=["blade"]
		m.players[1].board[u.board_pos]=u
		hud.show_game(m,false)
		await process_frame
		hud._toggle_side("rival")
		await process_frame
		await process_frame
		var preview := hud.rival_preview
		var txt := _labels(preview)
		_check(preview.visible,"scout visible")
		_check(txt.contains("Yura 2★") and txt.contains("C2"),"real formation")
		_check(txt.contains(AoDEquipment.item("blade")["name"]),"real gear")
		_check(txt.contains("Abisales 1"),"faction")
		_check(preview.panel.get_global_rect().end.x <= dims.x and preview.panel.get_global_rect().end.y <= dims.y,"scout fits")
		hud.close_for_board()
		_check(not preview.visible,"close")
		hud.show_combat_report([{"uid":1,"hero_id":"yura","star":2,"side":0,"damage":777,"healing":321,"shield":123,"control":2.3,"received":81},{"uid":2,"hero_id":"iori","star":3,"side":1,"damage":222}])
		_check(hud.combat_report_button.visible,"report available")
		hud.combat_report_button.pressed.emit()
		await process_frame
		await process_frame
		txt = _labels(preview)
		_check(preview.visible and txt.contains("777") and txt.contains("321") and txt.contains("123") and txt.contains("2.3") and txt.contains("81"),"all measured values")
		_check(not txt.contains("Iori 3★"),"correct side")
		preview.report_side=1
		preview._render_report()
		await process_frame
		await process_frame
		_check(_labels(preview).contains("Iori 3★"),"rival report")
		_check(preview.panel.get_global_rect().end.x <= dims.x and preview.panel.get_global_rect().end.y <= dims.y,"report fits")
		hud.clear_combat_report()
		_check(not preview.visible and not hud.combat_report_button.visible,"report cleared")
		vp.queue_free()
		await process_frame
	print("RESULT ", checks," checks ",failures," failures")
	quit(failures)
