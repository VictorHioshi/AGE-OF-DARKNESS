extends RefCounted
var suite_name := "Forja del Eclipse"
const Kit = preload("res://tests/cases/test_helpers.gd")

func run() -> Dictionary:
	var m := AoDMatch.create_new(664)
	AoDPhases.start_match(m)
	var p: AoDPlayerState = m.players[0]
	var u := AoDUnit.new(m.next_uid, "yura")
	m.next_uid += 1
	u.location = AoDDefs.UnitLocation.BOARD
	u.board_pos = Vector2i(3, 4)
	p.board[u.board_pos] = u
	p.gold = 8
	var checks := []
	checks.append(not Kit.cmd(m, 0, "equip", {"uid": -1, "part": "blade"})["ok"] and p.gold == 8)
	checks.append(not Kit.cmd(m, 0, "equip", {"uid": u.uid, "part": "bad"})["ok"])
	checks.append(Kit.cmd(m, 0, "equip", {"uid": u.uid, "part": "blade"})["ok"])
	checks.append(Kit.cmd(m, 0, "equip", {"uid": u.uid, "part": "blade"})["ok"] and p.gold == 4)
	checks.append(AoDEquipment.recipe(u.equipment)["name"] == "Filo del Ocaso")
	checks.append(Kit.cmd(m, 0, "equip", {"uid": u.uid, "part": "gem"})["ok"] and p.gold == 2)
	checks.append(not Kit.cmd(m,0,"equip",{"uid":u.uid,"part":"blade"})["ok"] and p.gold == 2)
	checks.append(AoDUnit.from_dict(u.to_dict()).equipment == u.equipment)
	for a in AoDEquipment.PARTS:
		for b in AoDEquipment.PARTS:
			checks.append(not AoDEquipment.recipe([a,b]).is_empty())
	AoDPhases.lock_formation(m)
	var battle := AoDBattle.create_from_snapshot(m.battle_snapshot)
	var bu := battle.find_unit(u.uid)
	checks.append(bu.atk == 99 and bu.critical_every == 4)
	checks.append(not Kit.cmd(m, 0, "unequip", {"uid": u.uid})["ok"])
	var target := AoDBattleUnit.new()
	target.uid = 99
	target.side = 1
	target.max_hp = 10000
	target.hp = 10000
	battle.units.append(target)
	for i in 4:
		battle._resolve_basic(bu, target, {"action_key": "gear:%d" % i})
	var damage := Kit.find_events(battle.events, "damage", bu.uid)
	checks.append(damage.size() == 4 and not damage[0]["critical"] and damage[3]["critical"] and damage[3]["amount"] > damage[0]["amount"])
	m.phase = AoDDefs.Phase.PREP
	checks.append(Kit.cmd(m, 0, "unequip", {"uid": u.uid})["ok"] and p.gold == 5 and u.equipment.is_empty())
	p.gold = 0
	checks.append(not Kit.cmd(m, 0, "equip", {"uid": u.uid, "part": "gem"})["ok"])
	u.equipment = ["blade","plate"]
	for i in 2:
		var copy := AoDUnit.new(m.next_uid, "yura")
		m.next_uid += 1
		copy.bench_index = i
		copy.equipment = ["gem"]
		p.bench[i] = copy
	var counter := [m.next_uid]
	var merges := AoDFusion.run(m, p, counter)
	checks.append(merges.size() == 1 and p.deployed_units()[0].equipment.size() == 3 and p.gold == 1)
	var merged: AoDUnit = p.deployed_units()[0]
	merged.equipment = []
	p.gold = 8
	checks.append(Kit.cmd(m,0,"equip",{"uid":merged.uid,"part":"eclipse"})["ok"] and p.gold == 0)
	checks.append(AoDEquipment.bonuses(merged.equipment)["pact"] == 8)
	checks.append(Kit.cmd(m,0,"unequip",{"uid":merged.uid})["ok"] and p.gold == 4)
	checks.append(AoDEquipment.catalog().size() == 9)
	# Additional items have unique stocked IDs, real buffs and deterministic refunds.
	var expanded_catalog := AoDEquipment.catalog(true)
	checks.append(expanded_catalog.size() == 22 and AoDEquipment.keys(true).size() == 22)
	checks.append(AoDEquipment.keys() == AoDEquipment.CLASSIC_ORDER and not AoDEquipment.available("chronal_spur"))
	for key in AoDEquipment.EXPANSION_ITEMS:
		var item := AoDEquipment.item(key)
		checks.append(AoDEquipment.available(key, true) and not AoDEquipment.available(key))
		checks.append(AoDEquipment.price(key) in [3,4,5,6,7,8,9] and AoDEquipment.refund([key]) == int(AoDEquipment.price(key)/2))
		checks.append(not str(item["desc"]).is_empty() and AoDEquipment.icon(key) in ["blade","plate","gem"])
	checks.append(AoDEquipment.clean(["fake","thorn_quiver","dawn_lantern","seal_prism","gem"]) == ["thorn_quiver","dawn_lantern","seal_prism"])
	checks.append(AoDEquipment.recipe(["thorn_quiver","violet_talisman"]).is_empty())
	checks.append(AoDEquipment.recipe(["thorn_quiver","gem","gem"])["name"] == "Lágrima Astral")
	var mixed := AoDEquipment.bonuses(["thorn_quiver","violet_talisman","dawn_lantern"])
	checks.append(mixed["atk"] == 20 and mixed["crit"] == 6 and mixed["mana"] == 7 and mixed["start_mana"] == 32 and mixed["hp"] == 60)
	checks.append(AoDEquipment.bonuses(["chronal_spur","chronal_spur","chronal_spur"])["haste"] == AoDEquipment.MAX_EQUIPMENT_HASTE)
	checks.append(AoDEquipment.bonuses(["seal_prism","seal_prism","seal_prism"])["pact"] == 12)
	checks.append(AoDEquipment.bonuses(["scarlet_vow","scarlet_vow","scarlet_vow"])["lifesteal"] == 25)
	# Verify mode gating and effects in the actual simulation, not only catalogue strings.
	# Classic unit exists and has enough gold but must not buy Expansion stock.
	checks.append(not Kit.cmd(m,0,"equip",{"uid":merged.uid,"part":"thorn_quiver"})["ok"] and p.gold == 4)
	var em := AoDMatch.create_new(665,AoDDefs.Mode.EXPANSION)
	AoDPhases.start_match(em)
	if em.pending_card(0):
		Kit.cmd(em,0,"card_pick",{"card_id":em.card_drafts[0]["offers"][0]["id"]})
	if em.pending_card(1):
		Kit.cmd(em,1,"card_pick",{"card_id":em.card_drafts[1]["offers"][0]["id"]})
	var ep: AoDPlayerState = em.players[0]
	var eu := AoDUnit.new(em.next_uid,"iori")
	em.next_uid += 1
	eu.location = AoDDefs.UnitLocation.BOARD
	eu.board_pos = Vector2i(3,4)
	ep.board[eu.board_pos] = eu
	ep.gold = 13
	ep.armory = ["chronal_spur","dawn_lantern","lunar_harness"]
	checks.append(Kit.cmd(em,0,"equip",{"uid":eu.uid,"part":"chronal_spur"})["ok"] and ep.gold == 13)
	checks.append(Kit.cmd(em,0,"equip",{"uid":eu.uid,"part":"dawn_lantern"})["ok"] and ep.gold == 13)
	checks.append(Kit.cmd(em,0,"equip",{"uid":eu.uid,"part":"lunar_harness"})["ok"] and ep.gold == 13)
	checks.append(AoDUnit.from_dict(eu.to_dict()).equipment == eu.equipment)
	AoDPhases.lock_formation(em)
	em.battle_snapshot.erase("captain_ids")
	var eb := AoDBattle.create_from_snapshot(em.battle_snapshot)
	var equipped := eb.find_unit(eu.uid)
	var baseline_snapshot := em.battle_snapshot.duplicate(true)
	baseline_snapshot["sides"][0]["units"][0]["equipment"] = []
	var standard := AoDBattle.create_from_snapshot(baseline_snapshot).find_unit(eu.uid)
	checks.append(equipped != null and standard != null and equipped.atk == standard.atk + 12 and equipped.max_hp == standard.max_hp + 160 and equipped.armor == standard.armor + 16)
	checks.append(equipped.mana == mini(AoDDefs.MANA_MAX, standard.mana + 32))
	checks.append(equipped.interval == maxi(1,AoDDefs.round_half_up(standard.interval * .88)))
	em.phase = AoDDefs.Phase.PREP
	checks.append(Kit.cmd(em,0,"unequip",{"uid":eu.uid})["ok"] and ep.gold == 13 and ep.armory.size()==3)
	var messages := []
	for i in checks.size():
		if not checks[i]:
			messages.append("Fallo equipo %d" % i)
	return {"passed": checks.size() - messages.size(), "failed": messages.size(), "messages": messages}
