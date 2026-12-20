extends RefCounted
## Economía: compras, actualización, bloqueo, experiencia, ingresos e interés.

const Kit = preload("res://tests/cases/test_helpers.gd")

var suite_name := "Economía y tienda"


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []

	# --- Comprar Yura e Iori con 6 de oro deja 4.
	var m := AoDMatch.create_new(12345, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(m)
	var player: AoDPlayerState = m.players[0]
	var r1 := Kit.cmd(m, 0, "buy", {"offer_id": player.shop[0].offer_id})
	var r2 := Kit.cmd(m, 0, "buy", {"offer_id": player.shop[1].offer_id})
	if r1["ok"] and r2["ok"] and player.gold == 4 and AoDBoard.bench_count(player.bench) == 2:
		passed += 1
	else:
		failed += 1
		messages.append("Comprar Yura e Iori: oro %d (esperado 4), reserva %d" % [player.gold, AoDBoard.bench_count(player.bench)])

	# --- Actualizar cuesta 2 y deja 2.
	var r3 := Kit.cmd(m, 0, "reroll")
	if r3["ok"] and player.gold == 2:
		passed += 1
	else:
		failed += 1
		messages.append("Actualizar: oro %d (esperado 2)" % player.gold)

	# --- Comprar experiencia falla sin fondos y no altera nada.
	var gold_before := player.gold
	var level_before := player.level
	var offers_before := JSON.stringify(_shop_json(player))
	var r4 := Kit.cmd(m, 0, "buy_xp")
	if not r4["ok"] and player.gold == gold_before and player.level == level_before and JSON.stringify(_shop_json(player)) == offers_before:
		passed += 1
	else:
		failed += 1
		messages.append("Comprar XP sin fondos alteró el estado")

	# --- Ganar la ronda con 2 de oro inicia la siguiente con 8.
	m.last_round_winner = 0
	AoDPhases.open_next_round(m)
	if m.round_number == 2 and player.gold == 8 and player.xp == 2:
		passed += 1
	else:
		failed += 1
		messages.append("Ingresos tras victoria: oro %d (esperado 8), xp %d" % [player.gold, player.xp])

	# --- Tienda bloqueada conserva los huecos comprados vacíos.
	var match2 := AoDMatch.create_new(777, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match2)
	var p2: AoDPlayerState = match2.players[0]
	Kit.cmd(match2, 0, "buy", {"offer_id": p2.shop[2].offer_id})
	var locked_snapshot := JSON.stringify(_shop_json(p2))
	var r_lock := Kit.cmd(match2, 0, "lock")
	AoDPhases.open_next_round(match2)
	if r_lock["ok"] and not p2.shop_locked and JSON.stringify(_shop_json(p2)) == locked_snapshot and p2.shop[2].sold:
		passed += 1
	else:
		failed += 1
		messages.append("El bloqueo no conservó exactamente las ofertas")

	# --- Un intento de actualización sin fondos conserva oro, ofertas, bloqueo y RNG.
	var match3 := AoDMatch.create_new(4242, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match3)
	var p3: AoDPlayerState = match3.players[0]
	p3.gold = 1
	Kit.cmd(match3, 0, "lock")
	var rng_before := p3.shop_seed_state
	var shop_before := JSON.stringify(_shop_json(p3))
	var r5 := Kit.cmd(match3, 0, "reroll")
	if not r5["ok"] and p3.gold == 1 and p3.shop_locked and p3.shop_seed_state == rng_before and JSON.stringify(_shop_json(p3)) == shop_before:
		passed += 1
	else:
		failed += 1
		messages.append("Actualizar sin fondos no conservó el estado previo")

	# --- Una actualización manual exitosa cancela el bloqueo.
	p3.gold = 10
	var r6 := Kit.cmd(match3, 0, "reroll")
	if r6["ok"] and not p3.shop_locked and p3.gold == 8:
		passed += 1
	else:
		failed += 1
		messages.append("Actualizar no canceló el bloqueo correctamente")

	# --- Comprar experiencia conserva el excedente y permite varias subidas.
	var match4 := AoDMatch.create_new(99, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match4)
	var p4: AoDPlayerState = match4.players[0]
	p4.gold = 12
	Kit.cmd(match4, 0, "buy_xp")  # nivel 2 -> 3, xp 0
	Kit.cmd(match4, 0, "buy_xp")  # nivel 3, xp 4
	Kit.cmd(match4, 0, "buy_xp")  # nivel 4, xp 2
	if p4.level == 4 and p4.xp == 2 and p4.gold == 0:
		passed += 1
	else:
		failed += 1
		messages.append("Cadena de subidas: nivel %d, xp %d, oro %d" % [p4.level, p4.xp, p4.gold])

	# --- La compra de experiencia se desactiva en el nivel 8.
	var match5 := AoDMatch.create_new(5, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match5)
	var p5: AoDPlayerState = match5.players[0]
	p5.level = 8
	p5.gold = 20
	var r7 := Kit.cmd(match5, 0, "buy_xp")
	if not r7["ok"] and r7.get("error", "") == "nivel_maximo" and p5.gold == 20:
		passed += 1
	else:
		failed += 1
		messages.append("Comprar XP en nivel 8 debería rechazarse")

	# --- El interés se calcula antes de pagar ingresos.
	var match6 := AoDMatch.create_new(6, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match6)
	var p6: AoDPlayerState = match6.players[0]
	p6.gold = 47
	match6.last_round_winner = 1  # el bot gana: el jugador no recibe bono
	AoDPhases.open_next_round(match6)
	# interés = min(5, floor(47/10)) = 4; ingresos = 5 + 4 = 9
	if p6.gold == 56:
		passed += 1
	else:
		failed += 1
		messages.append("Interés: oro %d (esperado 56)" % p6.gold)

	return {"passed": passed, "failed": failed, "messages": messages}


func _shop_json(player: AoDPlayerState) -> Array:
	var out: Array = []
	for o in player.shop:
		out.append([o.offer_id, o.hero_id, o.cost, o.sold])
	return out
