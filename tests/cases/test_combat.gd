extends RefCounted
## Combate: fórmula de daño, barreras, las doce habilidades, navegación,
## aturdimiento, expiraciones, muertes simultáneas y límite de pasos.

const Kit = preload("res://tests/cases/test_helpers.gd")

var suite_name := "Combate"


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []

	# --- 150 de daño bruto contra 50 de armadura causan 100.
	var b1 := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("yura", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3)]))
	var yura1: AoDBattleUnit = b1.find_unit(1)
	var iori1: AoDBattleUnit = b1.find_unit(2)
	iori1.armor = 50
	iori1.hp = 1000
	var removed := b1.apply_damage(yura1, iori1, 150, "t1", "test")
	if removed == 100 and iori1.hp == 900:
		passed += 1
	else:
		failed += 1
		messages.append("Fórmula de daño: quitó %d (esperado 100)" % removed)

	# --- Una barrera de 40 deja pasar 60 de un golpe de 100.
	var b2 := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("yura", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3)]))
	var y2: AoDBattleUnit = b2.find_unit(1)
	var i2: AoDBattleUnit = b2.find_unit(2)
	i2.armor = 0
	i2.hp = 1000
	b2.add_barrier(i2, 40, 80, 99, "prueba")
	var removed2 := b2.apply_damage(y2, i2, 100, "t2", "test")
	if removed2 == 60 and i2.hp == 940 and i2.barrier_total() == 0:
		passed += 1
	else:
		failed += 1
		messages.append("Barrera: pasó %d (esperado 60), vida %d" % [removed2, i2.hp])

	# --- Habilidad 1: Luna cercenada (Yura).
	var snap_y := Kit.make_snapshot([Kit.spec("yura", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3), Kit.spec("nami", 1, 4, 3)])
	var by := AoDBattle.create_from_snapshot(snap_y)
	Kit.run_until_ability(by, 1)
	var dmg_y := Kit.total_damage(by.events, 2)
	var dmg_y2 := Kit.total_damage(by.events, 3)
	if dmg_y == 93 and dmg_y2 == 53:
		passed += 1
	else:
		failed += 1
		messages.append("Luna cercenada: %d y %d (esperado 93 y 53)" % [dmg_y, dmg_y2])

	# --- Habilidad 2: Puerta de ceniza (Iori).
	var snap_i := Kit.make_snapshot([Kit.spec("iori", 1, 3, 4), Kit.spec("yura", 1, 4, 4)], [Kit.spec("sair", 1, 3, 3), Kit.spec("nami", 1, 5, 4)])
	var bi := AoDBattle.create_from_snapshot(snap_i)
	Kit.run_until_ability(bi, 1)
	var bio: AoDBattleUnit = bi.find_unit(1)
	var byu: AoDBattleUnit = bi.find_unit(2)
	if bio.barrier_total() == 78 and byu.barrier_total() == 78:
		passed += 1
	else:
		failed += 1
		messages.append("Puerta de ceniza: barreras %d y %d (esperado 78)" % [bio.barrier_total(), byu.barrier_total()])

	# --- Habilidad 3: Hilo de sangre (Veyra).
	var snap_v := Kit.make_snapshot([Kit.spec("veyra", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3), Kit.spec("nami", 1, 4, 3)])
	var bv := AoDBattle.create_from_snapshot(snap_v)
	Kit.run_until_ability(bv, 1)
	if Kit.total_damage(bv.events, 2) == 79 and Kit.total_damage(bv.events, 3) == 48:
		passed += 1
	else:
		failed += 1
		messages.append("Hilo de sangre: %d y %d (esperado 79 y 48)" % [Kit.total_damage(bv.events, 2), Kit.total_damage(bv.events, 3)])

	# --- Habilidad 4: Campana del vacío (Kael) con curación.
	var snap_k := Kit.make_snapshot([Kit.spec("kael", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3), Kit.spec("sair", 1, 4, 4)])
	var bk := AoDBattle.create_from_snapshot(snap_k)
	var kael: AoDBattleUnit = bk.find_unit(1)
	kael.hp = 460
	Kit.run_until_ability(bk, 1)
	var removed_k := Kit.total_damage(bk.events, 2) + Kit.total_damage(bk.events, 3)
	if removed_k == 130 and kael.hp == 396:
		passed += 1
	else:
		failed += 1
		messages.append("Campana del vacío: daño %d (esperado 130), vida %d (esperado 396)" % [removed_k, kael.hp])

	# --- Habilidad 5: Aurora (Sena) cura al aliado más herido.
	var snap_s := Kit.make_snapshot([Kit.spec("sena", 1, 3, 4), Kit.spec("yura", 1, 4, 4)], [Kit.spec("iori", 1, 3, 3)])
	var bs := AoDBattle.create_from_snapshot(snap_s)
	var yura_s: AoDBattleUnit = bs.find_unit(2)
	yura_s.hp = 400
	Kit.run_until_ability(bs, 1)
	if yura_s.hp == 544:
		passed += 1
	else:
		failed += 1
		messages.append("Aurora: vida del aliado %d (esperado 544)" % yura_s.hp)

	# --- Habilidad 6: Tres luceros (Ruen) no repite objetivo.
	var snap_r := Kit.make_snapshot(
		[Kit.spec("ruen", 1, 3, 4)],
		[Kit.spec("nami", 1, 3, 3), Kit.spec("iori", 1, 4, 3), Kit.spec("sair", 1, 2, 3), Kit.spec("orien", 1, 3, 0)]
	)
	var br := AoDBattle.create_from_snapshot(snap_r)
	Kit.run_until_ability(br, 1)
	var d_nami := Kit.total_damage(br.events, 2)
	var d_iori := Kit.total_damage(br.events, 3)
	var d_sair := Kit.total_damage(br.events, 4)
	var d_orien := Kit.total_damage(br.events, 5)
	if d_nami == 66 and d_iori == 40 and d_sair == 40 and d_orien == 0:
		passed += 1
	else:
		failed += 1
		messages.append("Tres luceros: %d/%d/%d/%d (esperado 66/40/40/0)" % [d_nami, d_iori, d_sair, d_orien])

	# --- Habilidad 7: Corte del alba (Airi) daña y se protege.
	var snap_a := Kit.make_snapshot([Kit.spec("airi", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3)])
	var ba := AoDBattle.create_from_snapshot(snap_a)
	Kit.run_until_ability(ba, 1)
	var airi: AoDBattleUnit = ba.find_unit(1)
	if Kit.total_damage(ba.events, 2) == 82 and airi.barrier_total() == 75:
		passed += 1
	else:
		failed += 1
		messages.append("Corte del alba: daño %d, barrera %d" % [Kit.total_damage(ba.events, 2), airi.barrier_total()])

	# --- Habilidad 8: Juicio solar (Orien) daña y aturde a los adyacentes.
	var snap_o := Kit.make_snapshot([Kit.spec("orien", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3), Kit.spec("nami", 1, 4, 4)])
	var bo := AoDBattle.create_from_snapshot(snap_o)
	Kit.run_until_ability(bo, 1)
	var o_iori: AoDBattleUnit = bo.find_unit(2)
	var o_nami: AoDBattleUnit = bo.find_unit(3)
	if Kit.total_damage(bo.events, 2) == 42 and Kit.total_damage(bo.events, 3) == 55 and o_iori.is_stunned(bo.step) and o_nami.is_stunned(bo.step):
		passed += 1
	else:
		failed += 1
		messages.append("Juicio solar: daño %d/%d, aturdidos %s/%s" % [Kit.total_damage(bo.events, 2), Kit.total_damage(bo.events, 3), str(o_iori.is_stunned(bo.step)), str(o_nami.is_stunned(bo.step))])

	# --- Habilidad 9: Aguja del ocaso (Nami) reduce la armadura.
	var snap_n := Kit.make_snapshot([Kit.spec("nami", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3)])
	var bn := AoDBattle.create_from_snapshot(snap_n)
	Kit.run_until_ability(bn, 1)
	var iori_n: AoDBattleUnit = bn.find_unit(2)
	if Kit.total_damage(bn.events, 2) == 65 and iori_n.effective_armor() == 33:
		passed += 1
	else:
		failed += 1
		messages.append("Aguja del ocaso: daño %d, armadura efectiva %d (esperado 33)" % [Kit.total_damage(bn.events, 2), iori_n.effective_armor()])

	# --- Habilidad 10: Ancla del umbral (Sair) protege y debilita.
	var snap_sa := Kit.make_snapshot([Kit.spec("sair", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3), Kit.spec("nami", 1, 4, 4)])
	var bsa := AoDBattle.create_from_snapshot(snap_sa)
	Kit.run_until_ability(bsa, 1)
	var sair: AoDBattleUnit = bsa.find_unit(1)
	var iori_sa: AoDBattleUnit = bsa.find_unit(2)
	var nami_sa: AoDBattleUnit = bsa.find_unit(3)
	if sair.barrier_total() == 124 and iori_sa.effective_atk() == 44 and nami_sa.effective_atk() == 57:
		passed += 1
	else:
		failed += 1
		messages.append("Ancla del umbral: barrera %d, ATQ %d/%d" % [sair.barrier_total(), iori_sa.effective_atk(), nami_sa.effective_atk()])

	# --- Habilidad 11: Sombra gemela (Rika) encadena dos cortes.
	var snap_ri := Kit.make_snapshot([Kit.spec("rika", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3)])
	var bri := AoDBattle.create_from_snapshot(snap_ri)
	var iori_ri: AoDBattleUnit = bri.find_unit(2)
	iori_ri.hp = 100
	Kit.run_until_ability(bri, 1)
	if not iori_ri.alive and Kit.total_damage(bri.events, 2) == 100:
		passed += 1
	else:
		failed += 1
		messages.append("Sombra gemela: vida %d, daño %d" % [iori_ri.hp, Kit.total_damage(bri.events, 2)])

	# --- El segundo golpe se pierde si la víctima cae con el primero.
	var bri2 := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("rika", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3)]))
	var iori_ri2: AoDBattleUnit = bri2.find_unit(2)
	iori_ri2.hp = 50
	Kit.run_until_ability(bri2, 1)
	var dmg_events := 0
	for e in bri2.events:
		if str(e.get("type", "")) == "damage" and int(e.get("target", -1)) == 2:
			dmg_events += 1
	if dmg_events == 1 and not iori_ri2.alive:
		passed += 1
	else:
		failed += 1
		messages.append("Sombra gemela con víctima caída: %d impactos" % dmg_events)

	# --- Habilidad 12: Teatro de tinta (Eiden) golpea al abrir y en dos pulsos.
	var snap_e := Kit.make_snapshot([Kit.spec("eiden", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3)])
	var be := AoDBattle.create_from_snapshot(snap_e)
	Kit.run_until_ability(be, 1)
	for i in 45:
		be.step_once()
	var zone_hits := 0
	var zone_damage := 0
	for e in be.events:
		if str(e.get("type", "")) == "damage" and str(e.get("kind", "")) == "zone":
			zone_hits += 1
			zone_damage += int(e.get("hp_removed", 0))
	if zone_hits == 3 and zone_damage == 117:
		passed += 1
	else:
		failed += 1
		messages.append("Teatro de tinta: %d pulsos, %d de daño (esperado 3 y 117)" % [zone_hits, zone_damage])

	# --- Navegación: ruta bloqueada que rodea el obstáculo.
	var blocker := AoDBattleUnit.new()
	blocker.pos = Vector2i(1, 4)
	var mover := AoDBattleUnit.new()
	mover.pos = Vector2i(0, 4)
	mover.range = 1
	var occupied := {Vector2i(1, 4): true}
	var first_step := AoDNavigation.next_step_toward(mover, Vector2i(2, 4), occupied)
	if first_step == Vector2i(0, 3):
		passed += 1
	else:
		failed += 1
		messages.append("Navegación: primer paso %s (esperado 0,3)" % str(first_step))

	# --- Cambio de blanco cuando el objetivo cae.
	var snap_t := Kit.make_snapshot([Kit.spec("yura", 1, 3, 4)], [Kit.spec("nami", 1, 3, 3), Kit.spec("iori", 1, 2, 4)])
	var bt := AoDBattle.create_from_snapshot(snap_t)
	var nami_t: AoDBattleUnit = bt.find_unit(2)
	nami_t.hp = 1
	bt.run()
	var dmg_to_iori := Kit.total_damage(bt.events, 3)
	if not nami_t.alive and dmg_to_iori > 0:
		passed += 1
	else:
		failed += 1
		messages.append("Cambio de blanco: daño al segundo objetivo %d" % dmg_to_iori)

	# --- El aturdimiento interrumpe anticipaciones pendientes.
	var bst := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("yura", 1, 3, 4)], [Kit.spec("orien", 1, 3, 3)]))
	var yura_st: AoDBattleUnit = bst.find_unit(1)
	var orien_st: AoDBattleUnit = bst.find_unit(2)
	bst._start_action(yura_st, "basic", orien_st)
	bst.stun(yura_st, 20, orien_st.uid)
	if yura_st.pending.is_empty() and yura_st.is_stunned(bst.step) and yura_st.next_action_step >= 20:
		passed += 1
	else:
		failed += 1
		messages.append("El aturdimiento no interrumpió la anticipación")

	# --- Expiración de barreras.
	var bexp := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("yura", 1, 3, 4)], [Kit.spec("iori", 1, 3, 3)]))
	var yexp: AoDBattleUnit = bexp.find_unit(1)
	bexp.step = 0
	bexp.add_barrier(yexp, 100, 40, 1, "prueba")
	bexp.step = 39
	bexp._expire_effects()
	var still_there := yexp.barrier_total() == 100
	bexp.step = 40
	bexp._expire_effects()
	if still_there and yexp.barrier_total() == 0:
		passed += 1
	else:
		failed += 1
		messages.append("La barrera no expiró en el paso correcto")

	# --- Muerte simultánea en el mismo paso.
	var bsim := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("yura", 1, 3, 4)], [Kit.spec("airi", 1, 3, 3)]))
	var ysim: AoDBattleUnit = bsim.find_unit(1)
	var asim: AoDBattleUnit = bsim.find_unit(2)
	ysim.hp = 1
	asim.hp = 1
	var rsim := bsim.run()
	var deaths := Kit.find_events(rsim["events"], "death")
	if deaths.size() == 2 and int(deaths[0]["step"]) == int(deaths[1]["step"]) and int(rsim["winner"]) == 2:
		passed += 1
	else:
		failed += 1
		messages.append("Muerte simultánea: %d muertes, ganador %d" % [deaths.size(), int(rsim["winner"])])

	# --- Un bando vacío pierde de inmediato.
	var bempty := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("yura", 1, 3, 4)], []))
	var rempty := bempty.run()
	if int(rempty["winner"]) == 0 and int(rempty["steps"]) == 1:
		passed += 1
	else:
		failed += 1
		messages.append("Bando vacío: ganador %d en %d pasos" % [int(rempty["winner"]), int(rempty["steps"])])

	# --- Límite de 900 pasos: empate por tiempo.
	var blimit := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("orien", 3, 3, 4)], [Kit.spec("orien", 3, 3, 3)]))
	for u in blimit.units:
		u.hp = 999999
		u.max_hp = 999999
	var rlimit := blimit.run()
	if int(rlimit["winner"]) == 2 and int(rlimit["steps"]) == AoDDefs.MAX_COMBAT_STEPS:
		passed += 1
	else:
		failed += 1
		messages.append("Límite de pasos: ganador %d en %d pasos" % [int(rlimit["winner"]), int(rlimit["steps"])])

	# --- Empate en la ronda final: ambos reciben 3 + ronda y gana quien tenga más vida.
	var m := AoDMatch.create_new(1, AoDDefs.Mode.NORMAL)
	m.round_number = 15
	var rres := AoDPhases.resolve_round(m, {"winner": 2, "survivors": [0, 0]})
	if m.players[0].hp == 82 and m.players[1].hp == 82 and m.match_over and m.winner == 2:
		passed += 1
	else:
		failed += 1
		messages.append("Empate final: vidas %d/%d, ganador %d" % [m.players[0].hp, m.players[1].hp, m.winner])

	# --- Con vidas distintas al terminar la ronda 15 gana quien conserve más.
	var match2 := AoDMatch.create_new(2, AoDDefs.Mode.NORMAL)
	match2.round_number = 15
	match2.players[0].hp = 90
	match2.players[1].hp = 50
	AoDPhases.resolve_round(match2, {"winner": 2, "survivors": [0, 0]})
	if match2.players[0].hp == 72 and match2.players[1].hp == 32 and match2.winner == 0:
		passed += 1
	else:
		failed += 1
		messages.append("Desempate final: vidas %d/%d, ganador %d" % [match2.players[0].hp, match2.players[1].hp, match2.winner])

	# --- La resolución se aplica una sola vez.
	var hp_before: int = match2.players[0].hp
	var again := AoDPhases.resolve_round(match2, {"winner": 2, "survivors": [0, 0]})
	if not bool(again["applied"]) and match2.players[0].hp == hp_before:
		passed += 1
	else:
		failed += 1
		messages.append("La resolución se aplicó dos veces")

	return {"passed": passed, "failed": failed, "messages": messages}
