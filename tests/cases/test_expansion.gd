extends RefCounted
var suite_name := "Expansión experimental: 120 héroes"
const Kit = preload("res://tests/cases/test_helpers.gd")
func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages := []
	var costs := [15,30,30,30,15]
	for n in range(1,6):
		if AoDHeroData.heroes_of_cost(n,true).size() == costs[n-1]:
			passed += 1
		else:
			failed += 1
			messages.append("Grupo de coste "+str(n))
	var unique := {}
	for entry in AoDHeroData.expansion_roster():
		var id := str(entry["id"])
		var h := AoDHeroData.hero(id)
		var model := AoDHeroData.model_id(id)
		var valid := not h.is_empty() and not unique.has(id) and AoDHeroData.cost_of(id,true) == int(entry["coste_propuesto"])
		valid = valid and ResourceLoader.exists("res://assets/models/%s.glb" % model) and not AoDHeroData.faction_data(AoDHeroData.faction_of(id)).is_empty()
		unique[id] = true
		if not valid:
			failed += 1
			messages.append("Datos incompletos: "+id)
			continue
		passed += 1
		if not AoDHeroData.is_new_hero(id):
			continue
		# Every new ability must produce an actual damage/healing/barrier event.
		var b := AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec(id,1,3,4),Kit.spec("iori",1,4,4)],[Kit.spec("iori",1,3,3),Kit.spec("yura",1,4,3)]))
		var caster: AoDBattleUnit = b.units[0]
		var ally: AoDBattleUnit = b.units[1]
		ally.hp = 1
		var skill: Dictionary = h["habilidad"]
		var target: AoDBattleUnit = ally if skill["tipo"] == 3 else b.units[2]
		AoDAbilities.execute(b,caster,target,"expansion-test")
		var effective := not Kit.find_events(b.events,"damage").is_empty() or not Kit.find_events(b.events,"heal").is_empty() or not Kit.find_events(b.events,"barrier").is_empty()
		if effective:
			passed += 1
		else:
			failed += 1
			messages.append("Habilidad sin efecto: "+id)
		var rig := AoDHeroRig.new()
		rig.setup(id,1,false)
		if rig.skeleton != null and rig.player.has_animation("attack"):
			passed += 1
		else:
			failed += 1
			messages.append("Rig inválido: "+id)
		rig.free()
	var m := AoDMatch.create_new(1234,AoDDefs.Mode.EXPANSION)
	AoDPhases.start_match(m)
	var p: AoDPlayerState = m.players[0]
	var checks := [p.shop[0].hero_id == "draven",p.shop[1].hero_id == "gaia"]
	var buy := Kit.cmd(m,0,"buy",{"offer_id":p.shop[0].offer_id})
	checks.append(buy.ok and p.gold == 5)
	var u: AoDUnit = p.bench_units()[0]
	checks.append(u.hero_id == "draven" and u.base_cost() == 1)
	checks.append(Kit.cmd(m,0,"place",{"uid":u.uid,"target":"board","x":3,"y":4}).ok)
	AoDBot.new(777,1).act(m)
	AoDPhases.lock_formation(m)
	var battle := AoDBattle.create_from_snapshot(m.battle_snapshot)
	checks.append(battle.units.size() >= 1)
	for i in 900:
		if battle.finished: break
		battle.step_once()
	checks.append(battle.finished)
	# All five rarities can actually appear at top level.
	var seen := {}
	m.phase = AoDDefs.Phase.PREP
	p.level = 8
	for roll in 200:
		AoDShop.roll(m,p)
		for offer in p.shop:
			seen[offer.cost] = true
	checks.append(seen.size() == 5)
	# Original economy remains unchanged.
	checks.append(AoDHeroData.cost_of("yura") == 1 and AoDHeroData.cost_of("yura",true) == 2)
	var original := AoDMatch.create_new(1234)
	AoDPhases.start_match(original)
	checks.append(original.players[0].shop[0].hero_id == "yura" and original.players[0].shop[0].cost == 1)
	for i in checks.size():
		if checks[i]:
			passed += 1
		else:
			failed += 1
			messages.append("Flujo: "+str(i))
	return {"passed":passed,"failed":failed,"messages":messages}
