extends RefCounted
var suite_name := "Resonancia elemental y estadísticas"
const Kit = preload("res://tests/cases/test_helpers.gd")

func run() -> Dictionary:
	var checks := []
	var cases := [
		["nami","airi","agua+trueno"],["yura","ruen","fuego+viento"],
		["nami","sair","agua+hielo"],["yura","kael","fuego+oscuridad"],
		["sena","orien","agua+luz"],["airi","ruen","trueno+viento"],
		["yura","iori","fuego+tierra"],["orien","veyra","luz+oscuridad"],
		["sair","rika","hielo+trueno"]]
	for row in cases:
		var snap := Kit.make_snapshot([Kit.spec(row[0],1,3,4),Kit.spec(row[1],1,4,4)],[Kit.spec("iori",3,3,3),Kit.spec("nami",3,4,3),Kit.spec("kael",3,2,3)])
		var battle := AoDBattle.create_from_snapshot(snap)
		var a := battle.find_unit(1)
		var b := battle.find_unit(2)
		var e := battle.find_unit(3)
		a.hp -= 80
		b.hp -= 80
		checks.append(battle.links.size() >= 1 and battle.links[0]["key"] == row[2])
		battle._charge_link(a)
		battle._charge_link(a)
		battle._process_links()
		checks.append(battle.link_count[0] == 0 and battle.links[0]["energy"] == 50)
		battle._charge_link(b)
		battle._charge_link(b)
		battle._process_links()
		checks.append(battle.link_count[0] == 1 and battle.links[0]["used"])
		var events := Kit.find_events(battle.events,"link_skill")
		checks.append(events.size() == 1 and events[0]["key"] == row[2] and events[0]["partner"] == 2)
		match row[2]:
			"agua+trueno": checks.append(e.wet_until > 0 and e.damage_taken > 0)
			"fuego+viento": checks.append(not e.burns.is_empty())
			"agua+hielo": checks.append(e.frozen_until > 0 and e.is_stunned(0))
			"fuego+oscuridad": checks.append(not e.burns.is_empty() and not e.atk_debuffs.is_empty())
			"agua+luz": checks.append(a.healing_done > 0 and a.has_barrier() and b.hp > b.max_hp-80)
			"trueno+viento","fuego+tierra": checks.append(e.is_stunned(0))
			"luz+oscuridad": checks.append(e.damage_taken > 0)
			"hielo+trueno": checks.append(not e.armor_debuffs.is_empty())
		battle._process_links()
		checks.append(battle.link_count[0] == 1)
		var stats := battle.stats_for(0)
		checks.append(stats["damage"] == a.damage_done+b.damage_done and stats["healing"] == a.healing_done+b.healing_done and not stats["mvp"].is_empty())
	var diagonal := Kit.make_snapshot([Kit.spec("nami",1,3,4),Kit.spec("airi",1,4,5)],[Kit.spec("iori",1,3,3)])
	checks.append(AoDBattle.create_from_snapshot(diagonal).links.is_empty())
	var death := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("nami",1,3,4),Kit.spec("airi",1,4,4)],[Kit.spec("iori",1,3,3)]))
	for id in [1,2]:
		death._charge_link(death.find_unit(id))
		death._charge_link(death.find_unit(id))
	death.find_unit(2).hp = 0
	death._process_links()
	checks.append(death.link_count[0]==0)
	var messages := []
	for i in checks.size():
		if not checks[i]: messages.append("Fallo resonancia %d" % i)
	return {"passed":checks.size()-messages.size(),"failed":messages.size(),"messages":messages}
