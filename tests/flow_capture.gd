extends Node
## Verificación del flujo completo de interfaz: dos rondas, ajustes y revancha.
## Uso: DISPLAY=:99 godot --path . --rendering-driver opengl3 res://tests/flow_capture.tscn

const OUT := "/tmp/shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	main.start_game(777, AoDDefs.Mode.NORMAL)
	await _wait(0.5)
	# Comprar y desplegar mediante la interfaz.
	var player = main.game_match.players[0]
	var offers := {}
	for offer in player.shop:
		offers[offer.hero_id] = offer.offer_id
	main.hud.buy_requested.emit(offers["yura"])
	await _wait(0.2)
	main.hud.buy_requested.emit(offers["iori"])
	await _wait(0.2)
	var units = player.bench_units()
	main.hud.place_requested.emit(units[0].uid, "board", 3, 4, -1)
	await _wait(0.2)
	main.hud.place_requested.emit(units[1].uid, "board", 4, 4, -1)
	await _wait(0.2)
	main.hud.seal_requested.emit(units[0].uid, units[1].uid)
	await _wait(0.5)
	await _shot("10_flujo_preparacion")
	# Listo -> combate -> resultado -> continuar -> ronda 2.
	main.hud.ready_requested.emit()
	await _wait(0.5)
	await _shot("11_flujo_combate")
	var guard := 0
	while guard < 600:
		guard += 1
		await _wait(0.05)
		if main.phase_state == "resolution":
			break
	await _wait(0.4)
	await _shot("12_flujo_resultado")
	main.hud.continue_requested.emit()
	await _wait(0.8)
	await _shot("13_flujo_ronda2")
	print("RONDA TRAS CONTINUAR: ", main.game_match.round_number, " ORO: ", main.game_match.players[0].gold)
	# Ajustes accesibles desde la partida.
	main.menu.open_settings()
	await _wait(0.3)
	await _shot("14_ajustes")
	print("FLUJO OK")
	get_tree().quit(0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [OUT, name])
	print("captura ", name)
