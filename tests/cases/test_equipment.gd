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
	var messages := []
	for i in checks.size():
		if not checks[i]:
			messages.append("Fallo equipo %d" % i)
	return {"passed": checks.size() - messages.size(), "failed": messages.size(), "messages": messages}
