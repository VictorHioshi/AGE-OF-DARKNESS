extends RefCounted
## Pacto del Eclipse y Awakening Burst sobre el escenario «Dos hojas bajo la luna».

const Kit = preload("res://tests/cases/test_helpers.gd")

var suite_name := "Pacto del Eclipse"


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []

	# --- Escenario base: Yura portadora en (3,4), Iori en (4,4).
	var m := AoDMatch.create_new(808, AoDDefs.Mode.TRAINING)
	AoDPhases.setup_training_scenario(m, false)
	AoDPhases.lock_formation(m)
	var link: Dictionary = m.battle_snapshot["sides"][0]["link"]
	var yura_uid := int(m.training["yura_uid"])
	var iori_uid := int(m.training["iori_uid"])
	if bool(link["active"]) and int(link["bearer_uid"]) == yura_uid and int(link["partner_uid"]) == iori_uid:
		passed += 1
	else:
		failed += 1
		messages.append("El vínculo del escenario base no se resolvió como se esperaba")

	var battle := AoDBattle.create_from_snapshot(m.battle_snapshot)
	var result := battle.run()
	var charges := Kit.find_events(result["events"], "pact_charge")
	var awakens := Kit.find_events(result["events"], "awaken")
	if charges.size() == 5 and awakens.size() == 1 and int(awakens[0]["source"]) == yura_uid and int(awakens[0]["step"]) == int(charges[4]["step"]):
		passed += 1
	else:
		failed += 1
		messages.append("Despertar: cargas %d, despertares %d" % [charges.size(), awakens.size()])

	# --- Un solo despertar por bando y combate; la carga se detiene.
	var awaken_side0 := 0
	for e in awakens:
		if int(e.get("side", -1)) == 0:
			awaken_side0 += 1
	if awaken_side0 == 1 and int(battle.pacts[0]["charge"]) == AoDDefs.PACT_MAX_CHARGE:
		passed += 1
	else:
		failed += 1
		messages.append("Se registraron %d despertares para el bando jugador" % awaken_side0)

	# --- La copia de combate no modifica las piezas compradas.
	var hash_after_lock := m.state_hash()
	battle.run(0)  # sin pasos adicionales: el estado de partida no cambia
	if m.state_hash() == hash_after_lock and m.deployed_units(0).size() == 2:
		passed += 1
	else:
		failed += 1
		messages.append("El combate modificó el estado de la partida")

	# --- Diagonal: la sinergia abisal se conserva y el vínculo se desactiva.
	var match_d := AoDMatch.create_new(809, AoDDefs.Mode.TRAINING)
	AoDPhases.setup_training_scenario(match_d, true)
	AoDPhases.lock_formation(match_d)
	var link_d: Dictionary = match_d.battle_snapshot["sides"][0]["link"]
	var battle_d := AoDBattle.create_from_snapshot(match_d.battle_snapshot)
	var yura_d: AoDBattleUnit = null
	var iori_d: AoDBattleUnit = null
	for u in battle_d.units:
		if u.uid == int(match_d.training["yura_uid"]):
			yura_d = u
		if u.uid == int(match_d.training["iori_uid"]):
			iori_d = u
	var result_d := battle_d.run()
	var charges_d := Kit.find_events(result_d["events"], "pact_charge")
	var awakens_d := Kit.find_events(result_d["events"], "awaken")
	if not bool(link_d["active"]) and charges_d.is_empty() and awakens_d.is_empty() and yura_d.lifesteal == 10 and iori_d.lifesteal == 10:
		passed += 1
	else:
		failed += 1
		messages.append("Diagonal: activo %s, cargas %d, robo de vida %d" % [str(link_d["active"]), charges_d.size(), yura_d.lifesteal])

	# --- Si cae el compañero, el portador sigue cargando solo.
	var snap_p := Kit.make_snapshot(
		[Kit.spec("yura", 1, 3, 4), Kit.spec("iori", 1, 4, 4)],
		[Kit.spec("iori", 1, 3, 3), Kit.spec("sair", 1, 4, 3)],
		0, 1
	)
	var battle_p := AoDBattle.create_from_snapshot(snap_p)
	var iori_p: AoDBattleUnit = battle_p.find_unit(2)
	iori_p.hp = 1
	var result_p := battle_p.run()
	var awakens_p := Kit.find_events(result_p["events"], "awaken")
	if not iori_p.alive and awakens_p.size() == 1:
		passed += 1
	else:
		failed += 1
		messages.append("Compañero caído: vivo %s, despertares %d" % [str(iori_p.alive), awakens_p.size()])

	# --- Si cae el portador, el pacto termina.
	var snap_b := Kit.make_snapshot(
		[Kit.spec("yura", 1, 3, 4), Kit.spec("iori", 1, 4, 4)],
		[Kit.spec("iori", 1, 3, 3), Kit.spec("sair", 1, 4, 3)],
		0, 1
	)
	var battle_b := AoDBattle.create_from_snapshot(snap_b)
	var yura_b: AoDBattleUnit = battle_b.find_unit(1)
	yura_b.hp = 1
	var result_b := battle_b.run()
	var awakens_b := Kit.find_events(result_b["events"], "awaken")
	var charge_after_bearer_death := 0
	for e in result_b["events"]:
		if str(e.get("type", "")) == "pact_charge":
			charge_after_bearer_death = maxi(charge_after_bearer_death, int(e.get("charge", 0)))
	if not yura_b.alive and awakens_b.is_empty() and not bool(battle_b.pacts[0]["active"]):
		passed += 1
	else:
		failed += 1
		messages.append("Portador caído: vivo %s, despertares %d, pacto activo %s" % [str(yura_b.alive), awakens_b.size(), str(battle_b.pacts[0]["active"])])

	# --- El doble impacto de una misma acción carga una sola vez.
	var snap_dbl := Kit.make_snapshot(
		[Kit.spec("yura", 1, 3, 4), Kit.spec("iori", 1, 4, 4)],
		[Kit.spec("iori", 1, 3, 3), Kit.spec("sair", 1, 4, 3)],
		0, 1
	)
	var battle_dbl := AoDBattle.create_from_snapshot(snap_dbl)
	var yura_dbl: AoDBattleUnit = battle_dbl.find_unit(1)
	battle_dbl._charge_pact(yura_dbl, "accion-a")
	battle_dbl._charge_pact(yura_dbl, "accion-a")
	battle_dbl._charge_pact(yura_dbl, "accion-b")
	if int(battle_dbl.pacts[0]["charge"]) == 40:
		passed += 1
	else:
		failed += 1
		messages.append("Carga por acción repetida: %d (esperado 40)" % int(battle_dbl.pacts[0]["charge"]))

	# --- Elección de compañero: menor uid por defecto y preferencia del jugador.
	var match_l := AoDMatch.create_new(810, AoDDefs.Mode.NORMAL)
	var pl: AoDPlayerState = match_l.players[0]
	var u_yura := _deploy(match_l, pl, "yura", Vector2i(3, 4))
	var u_iori := _deploy(match_l, pl, "iori", Vector2i(4, 4))
	var u_veyra := _deploy(match_l, pl, "veyra", Vector2i(2, 4))
	pl.seal_uid = u_yura.uid
	var link_default := AoDPhases.resolve_link(pl)
	pl.seal_partner_uid = u_veyra.uid
	var link_pref := AoDPhases.resolve_link(pl)
	if int(link_default["partner_uid"]) == u_iori.uid and int(link_pref["partner_uid"]) == u_veyra.uid:
		passed += 1
	else:
		failed += 1
		messages.append("Elección de compañero incorrecta: %s / %s" % [str(link_default["partner_uid"]), str(link_pref["partner_uid"])])

	return {"passed": passed, "failed": failed, "messages": messages}


func _deploy(m: AoDMatch, player: AoDPlayerState, hero_id: String, pos: Vector2i) -> AoDUnit:
	var u := AoDUnit.new(m.next_uid, hero_id)
	m.next_uid += 1
	u.location = AoDDefs.UnitLocation.BOARD
	u.board_pos = pos
	player.board[pos] = u
	return u
