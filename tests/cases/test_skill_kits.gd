extends RefCounted
var suite_name := "Kits de cinco poderes y EX"
const Kit = preload("res://tests/cases/test_helpers.gd")
func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages := []
	for entry in AoDHeroData.expansion_roster():
		var id := str(entry["id"])
		var hero_kit := AoDSkillKit.kit(id)
		var checks := [hero_kit["active"].size() == 2,hero_kit["passive"].size() == 2,not str(hero_kit["ex"]["desc"]).is_empty()]
		# Test all kit steps through the battle's actual ability resolver, not only descriptors.
		var snapshot := Kit.make_snapshot([Kit.spec(id,3,3,4),Kit.spec("iori",3,4,4)],[Kit.spec("iori",3,3,3),Kit.spec("yura",3,4,3)])
		snapshot["expanded_kits"] = true
		var b := AoDBattle.create_from_snapshot(snapshot)
		var u: AoDBattleUnit = b.units[0]
		var ally: AoDBattleUnit = b.units[1]
		var enemy: AoDBattleUnit = b.units[2]
		checks.append(u.kit_enabled)
		for i in 4:
			for v in b.units:
				v.hp = maxi(1,v.max_hp/2)
				v.alive = true
			var wanted: int = [0,1,2,0][i]
			checks.append(u.active_slot() == wanted)
			u.mana = 100
			var target := ally if AoDSkillKit.active_target_is_ally(u) else enemy
			b._resolve_ability(u,target,{"action_key":"kit:%d" % i})
			checks.append(u.mana < 100)
		checks.append(u.ex_used and u.active_casts == 3 and u.active_slot() == 1)
		var abilities := Kit.find_events(b.events,"ability",u.uid)
		checks.append(abilities.size() == 4)
		checks.append(abilities[0]["slot"] == 0 and abilities[1]["slot"] == 1 and abilities[2]["slot"] == 2 and abilities[3]["slot"] == 0)
		u.basic_count = 3
		u.hp = maxi(1,u.max_hp/2)
		enemy.hp = enemy.max_hp
		AoDSkillKit.on_basic(b,u,enemy,"passive-test")
		checks.append(Kit.find_events(b.events,"passive",u.uid).size() == 1)
		u.star = 2
		u.ex_used = false
		u.active_casts = 6
		checks.append(u.active_slot() != 2)
		for i in checks.size():
			if checks[i]: passed += 1
			else:
				failed += 1
				messages.append("%s · prueba %d" % [id,i])
	return {"passed":passed,"failed":failed,"messages":messages}
