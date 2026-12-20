extends RefCounted
## Formación: filas válidas, límite de nivel, ventas repetidas, movimiento en
## combate, identidades para sinergias e intercambios.

const Kit = preload("res://tests/cases/test_helpers.gd")

var suite_name := "Formación"


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []

	var m := AoDMatch.create_new(555, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(m)
	var player: AoDPlayerState = m.players[0]
	# Comprar dos piezas para tener unidades en reserva.
	player.gold = 20
	for hero_id in ["yura", "iori", "sena"]:
		var offer := Kit.add_gold_shop(m, player, hero_id, 1)
		Kit.cmd(m, 0, "buy", {"offer_id": offer.offer_id})
	var bench_units := player.bench_units()

	# --- Rechaza despliegue en la mitad rival.
	var r1 := Kit.cmd(m, 0, "place", {"uid": bench_units[0].uid, "target": "board", "x": 0, "y": 0})
	if not r1["ok"] and player.board.is_empty():
		passed += 1
	else:
		failed += 1
		messages.append("Se permitió desplegar en la mitad rival")

	# --- Despliegue válido en fila propia.
	var r2 := Kit.cmd(m, 0, "place", {"uid": bench_units[0].uid, "target": "board", "x": 3, "y": 4})
	if r2["ok"] and player.board.has(Vector2i(3, 4)):
		passed += 1
	else:
		failed += 1
		messages.append("No se permitió un despliegue válido en fila propia")

	# --- Nivel 2 limita a dos unidades desplegadas.
	var r3 := Kit.cmd(m, 0, "place", {"uid": bench_units[1].uid, "target": "board", "x": 4, "y": 4})
	var r4 := Kit.cmd(m, 0, "place", {"uid": bench_units[2].uid, "target": "board", "x": 5, "y": 4})
	if r3["ok"] and not r4["ok"] and player.board.size() == 2:
		passed += 1
	else:
		failed += 1
		messages.append("El límite de nivel no se respetó (tablero %d)" % player.board.size())

	# --- Venta repetida de la misma unidad.
	var r5 := Kit.cmd(m, 0, "sell", {"uid": bench_units[2].uid})
	var r6 := Kit.cmd(m, 0, "sell", {"uid": bench_units[2].uid})
	if r5["ok"] and not r6["ok"]:
		passed += 1
	else:
		failed += 1
		messages.append("Una venta repetida no fue rechazada")

	# --- Movimiento cuando ya empezó la pelea.
	m.phase = AoDDefs.Phase.COMBAT
	var r7 := Kit.cmd(m, 0, "place", {"uid": bench_units[0].uid, "target": "board", "x": 6, "y": 4})
	if not r7["ok"]:
		passed += 1
	else:
		failed += 1
		messages.append("Se permitió mover tras empezar el combate")
	m.phase = AoDDefs.Phase.PREP

	# --- Intercambio válido: ambas piezas se conservan.
	var a: AoDUnit = null
	var b: AoDUnit = null
	for u in player.deployed_units():
		if a == null:
			a = u
		else:
			b = u
	var pos_a := a.board_pos
	var pos_b := b.board_pos
	var r8 := Kit.cmd(m, 0, "place", {"uid": a.uid, "target": "board", "x": pos_b.x, "y": pos_b.y})
	if r8["ok"] and a.board_pos == pos_b and b.board_pos == pos_a and player.board.size() == 2:
		passed += 1
	else:
		failed += 1
		messages.append("El intercambio no conservó ambas piezas")

	# --- Movimiento inválido conserva exactamente el estado previo.
	var hash_before := m.state_hash()
	var r9 := Kit.cmd(m, 0, "place", {"uid": a.uid, "target": "board", "x": 7, "y": 0})
	if not r9["ok"] and m.state_hash() == hash_before:
		passed += 1
	else:
		failed += 1
		messages.append("Un movimiento inválido mutó el estado")

	# --- Dos Yuras cuentan como una identidad; Yura e Iori cuentan como dos.
	var syn_two_yuras := AoDSynergy.compute([
		_make_deployed("yura", Vector2i(3, 4)),
		_make_deployed("yura", Vector2i(4, 4)),
	])
	var syn_pair := AoDSynergy.compute([
		_make_deployed("yura", Vector2i(3, 4)),
		_make_deployed("iori", Vector2i(4, 4)),
	])
	if int(syn_two_yuras["factions"]["abisal"]["count"]) == 1 and int(syn_pair["factions"]["abisal"]["count"]) == 2:
		passed += 1
	else:
		failed += 1
		messages.append("El conteo de identidades de facción es incorrecto")

	# --- Sinergia de clase con dos Yuras: una sola identidad de duelista.
	if int(syn_two_yuras["classes"]["duelista"]["count"]) == 1:
		passed += 1
	else:
		failed += 1
		messages.append("Dos copias del mismo héroe aumentaron el contador de clase")

	return {"passed": passed, "failed": failed, "messages": messages}


func _make_deployed(hero_id: String, pos: Vector2i) -> AoDUnit:
	var u := AoDUnit.new(0, hero_id)
	u.location = AoDDefs.UnitLocation.BOARD
	u.board_pos = pos
	return u
