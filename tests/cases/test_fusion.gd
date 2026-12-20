extends RefCounted
## Fusiones: nueve copias, cadena de dos fusiones, reserva llena y sello.

const Kit = preload("res://tests/cases/test_helpers.gd")

var suite_name := "Fusiones"


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []

	# --- Nueve copias de Yura forman exactamente una unidad de tres estrellas.
	var m := AoDMatch.create_new(2024, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(m)
	var player: AoDPlayerState = m.players[0]
	player.gold = 99
	var buys_ok := true
	for i in 9:
		var offer := Kit.add_gold_shop(m, player, "yura", 1)
		var res := Kit.cmd(m, 0, "buy", {"offer_id": offer.offer_id})
		if not res["ok"]:
			buys_ok = false
			messages.append("La compra %d de Yura falló: %s" % [i + 1, str(res.get("error", ""))])
			break
	var units := player.all_units()
	if buys_ok and units.size() == 1 and units[0].star == 3 and units[0].copies == 9:
		passed += 1
	else:
		failed += 1
		messages.append("Nueve Yuras: %d unidades, estrella %d" % [units.size(), units[0].star if units.size() > 0 else -1])

	# --- Tres estrellas: 1800 de vida y 188 de ATQ antes de sinergias.
	if units.size() == 1:
		var snap := Kit.make_snapshot([Kit.spec("yura", 3, 3, 4)], [])
		var battle := AoDBattle.create_from_snapshot(snap)
		var bu: AoDBattleUnit = battle.units[0]
		if bu.max_hp == 1800 and bu.atk == 188:
			passed += 1
		else:
			failed += 1
			messages.append("Yura 3s: vida %d (esperado 1800), ATQ %d (esperado 188)" % [bu.max_hp, bu.atk])

	# --- Vender la pieza evolucionada exige confirmación y devuelve 9 de oro.
	var gold_before := player.gold
	var r_sell := Kit.cmd(m, 0, "sell", {"uid": units[0].uid})
	var r_sell2 := Kit.cmd(m, 0, "sell", {"uid": units[0].uid, "confirm": true})
	if not r_sell["ok"] and r_sell2["ok"] and player.gold == gold_before + 9 and player.all_units().is_empty():
		passed += 1
	else:
		failed += 1
		messages.append("Venta de 3s: oro %d (esperado %d)" % [player.gold, gold_before + 9])

	# --- Reserva llena con fusión posible: la compra cabe y deja hueco.
	var match2 := AoDMatch.create_new(31, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match2)
	var p2: AoDPlayerState = match2.players[0]
	p2.gold = 50
	p2.bench = []
	p2.bench.resize(AoDDefs.BENCH_SIZE)
	# Dos Yuras 1s y seis piezas distintas.
	for i in 2:
		p2.bench[i] = _bench_unit(match2, "yura")
		p2.bench[i].bench_index = i
	var others := ["iori", "sena", "nami", "ruen", "sair", "eiden"]
	for i in others.size():
		p2.bench[2 + i] = _bench_unit(match2, others[i])
		p2.bench[2 + i].bench_index = 2 + i
	var offer2 := Kit.add_gold_shop(match2, p2, "yura", 1)
	var r_full := Kit.cmd(match2, 0, "buy", {"offer_id": offer2.offer_id})
	var fused := p2.all_units()
	if r_full["ok"] and AoDBoard.bench_count(p2.bench) == 7 and fused.size() == 7:
		var yuras := 0
		var two_star := 0
		for u in fused:
			if u.hero_id == "yura":
				yuras += 1
				if u.star == 2:
					two_star += 1
		if yuras == 1 and two_star == 1:
			passed += 1
		else:
			failed += 1
			messages.append("Fusión con reserva llena: Yuras %d, 2s %d" % [yuras, two_star])
	else:
		failed += 1
		messages.append("Compra con reserva llena y fusión posible falló: %s" % str(r_full.get("error", "")))

	# --- Reserva llena sin fusión posible: la operación falla y revierte todo.
	var match3 := AoDMatch.create_new(32, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match3)
	var p3: AoDPlayerState = match3.players[0]
	p3.gold = 50
	p3.bench = []
	p3.bench.resize(AoDDefs.BENCH_SIZE)
	var distinct := ["yura", "iori", "veyra", "kael", "sena", "ruen", "airi", "orien"]
	for i in distinct.size():
		p3.bench[i] = _bench_unit(match3, distinct[i])
		p3.bench[i].bench_index = i
	var offer3 := Kit.add_gold_shop(match3, p3, "nami", 1)
	var hash_before := match3.state_hash()
	var r_blocked := Kit.cmd(match3, 0, "buy", {"offer_id": offer3.offer_id})
	if not r_blocked["ok"] and match3.state_hash() == hash_before and not offer3.sold:
		passed += 1
	else:
		failed += 1
		messages.append("Compra con reserva llena sin fusión no revirtió el estado")

	# --- Conservación del sello al fusionar sobre el portador desplegado.
	var match4 := AoDMatch.create_new(33, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match4)
	var p4: AoDPlayerState = match4.players[0]
	p4.gold = 50
	var bearer := AoDUnit.new(match4.next_uid, "yura")
	match4.next_uid += 1
	bearer.location = AoDDefs.UnitLocation.BOARD
	bearer.board_pos = Vector2i(3, 4)
	p4.board[Vector2i(3, 4)] = bearer
	p4.seal_uid = bearer.uid
	for i in 2:
		p4.bench[i] = _bench_unit(match4, "yura")
		p4.bench[i].bench_index = i
	var offer4 := Kit.add_gold_shop(match4, p4, "yura", 1)
	var r_seal := Kit.cmd(match4, 0, "buy", {"offer_id": offer4.offer_id})
	var deployed := p4.deployed_units()
	if r_seal["ok"] and deployed.size() == 1 and deployed[0].star == 2 and p4.seal_uid == deployed[0].uid and deployed[0].board_pos == Vector2i(3, 4):
		passed += 1
	else:
		failed += 1
		messages.append("El sello no se conservó al fusionar sobre el portador")

	# --- La venta o el movimiento a reserva libera el sello.
	var bearer2: AoDUnit = deployed[0]
	var r_move := Kit.cmd(match4, 0, "place", {"uid": bearer2.uid, "target": "bench", "bench_index": 5})
	if r_move["ok"] and p4.seal_uid == -1:
		passed += 1
	else:
		failed += 1
		messages.append("Mover el portador a reserva no liberó el sello")

	return {"passed": passed, "failed": failed, "messages": messages}


func _bench_unit(m: AoDMatch, hero_id: String) -> AoDUnit:
	var u := AoDUnit.new(m.next_uid, hero_id)
	m.next_uid += 1
	u.location = AoDDefs.UnitLocation.BENCH
	return u
