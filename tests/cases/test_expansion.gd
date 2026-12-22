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
	var checks := [m.expansion_factions.size() == 6,p.shop[0].cost == 1,p.shop[1].cost == 1,p.shop[2].cost == 2]
	checks.append(m.pending_card(0) and m.pending_card(1))
	checks.append(not Kit.cmd(m,0,"buy",{"offer_id":p.shop[0].offer_id}).ok)
	var draft: Dictionary = m.card_drafts[0]
	var card := str(draft["offers"][0]["id"])
	checks.append(Kit.cmd(m,0,"card_pick",{"card_id":card}).ok)
	checks.append(not m.pending_card(0))
	var first_id: String = p.shop[0].hero_id
	var first_cost: int = p.shop[0].cost
	var prior_gold := p.gold
	var pool_counts := [6,12,12,12,6]
	for cost in range(1,6):
		checks.append(AoDHeroData.heroes_of_cost(cost,true,m.expansion_factions).size() == pool_counts[cost-1])
	var pool_coverage := {}
	for seed in 40:
		var rotated := AoDMatch.pick_factions(seed)
		for faction in rotated: pool_coverage[faction] = true
	checks.append(pool_coverage.size() == 15)
	checks.append(AoDMatch.pick_factions(1234)==m.expansion_factions)
	checks.append(AoDMatch.from_dict(m.to_dict()).expansion_factions==m.expansion_factions)
	var buy := Kit.cmd(m,0,"buy",{"offer_id":p.shop[0].offer_id})
	checks.append(buy.ok and p.gold == prior_gold-first_cost)
	var u: AoDUnit = p.bench_units()[-1]
	checks.append(u.hero_id == first_id and u.base_cost() == first_cost)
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
	var only_pool := true
	m.phase = AoDDefs.Phase.PREP
	p.level = 8
	for roll in 200:
		AoDShop.roll(m,p)
		for offer in p.shop:
			seen[offer.cost] = true
			only_pool = only_pool and m.expansion_factions.has(AoDHeroData.faction_of(offer.hero_id))
	checks.append(seen.size() == 5)
	checks.append(only_pool)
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
