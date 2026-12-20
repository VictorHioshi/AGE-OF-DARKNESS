extends Node
## Herramienta de captura para verificación visual (no forma parte del juego).
## Uso: xvfb-run godot --path . res://tests/capture.tscn

const OUT := "/tmp/shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(1.2)
	await _shot("01_menu")
	# Partida normal con tienda y dos piezas desplegadas.
	main.start_game(4242, AoDDefs.Mode.NORMAL)
	await _wait(0.8)
	var player = main.game_match.players[0]
	var yura_offer = -1
	var iori_offer = -1
	for offer in player.shop:
		if offer.hero_id == "yura":
			yura_offer = offer.offer_id
		if offer.hero_id == "iori":
			iori_offer = offer.offer_id
	main._command({"type": "buy", "offer_id": yura_offer})
	main._command({"type": "buy", "offer_id": iori_offer})
	await _wait(0.3)
	var units = player.bench_units()
	main._command({"type": "place", "uid": units[0].uid, "target": "board", "x": 3, "y": 4})
	main._command({"type": "place", "uid": units[1].uid, "target": "board", "x": 4, "y": 4})
	await _wait(0.3)
	main._command({"type": "seal", "uid": units[0].uid, "partner_uid": units[1].uid})
	await _wait(0.8)
	await _shot("02_preparacion")
	# Combate.
	main._finish_prep()
	await _wait(1.6)
	await _shot("03_combate")
	await _wait(2.2)
	await _shot("04_combate_tardio")
	# Escenario de entrenamiento y despertar.
	main.start_game(808, AoDDefs.Mode.TRAINING)
	await _wait(0.6)
	await _shot("05_entrenamiento")
	main._finish_prep()
	var guard := 0
	while guard < 400:
		guard += 1
		await _wait(0.05)
		if main.battle != null and main.battle.finished:
			break
		var awakened := false
		if main.battle != null:
			for ev in main.battle.events:
				if str(ev.get("type", "")) == "awaken":
					awakened = true
		if awakened:
			break
	await _wait(0.25)
	await _shot("06_despertar")
	# Resultado.
	while main.battle != null and not main.battle.finished:
		await _wait(0.1)
	await _wait(0.8)
	await _shot("07_resultado")
	print("CAPTURAS OK")
	get_tree().quit(0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [OUT, name])
	print("captura ", name)
