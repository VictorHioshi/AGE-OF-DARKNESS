class_name AoDCardSystem
## Deterministic, replay-safe draft. The owning match persists the JSON-safe
## dictionary per actor; only the command layer should call refresh/pick.
const OFFER_COUNT := 4
const MAX_REFRESHES := 4

static func pending(draft: Dictionary) -> bool:
	return not draft.is_empty() and str(draft.get("picked","")).is_empty() and not draft.get("offers",[]).is_empty()

static func open(m: AoDMatch, actor: int, stage: int) -> Dictionary:
	if actor < 0 or actor >= m.players.size() or m.mode != AoDDefs.Mode.EXPANSION or stage < 1:
		return {}
	return {
		"stage": stage, "actor": actor, "refreshes": 0,
		"offers": _offers(m, actor, stage, 0, []), "picked": "",
	}

static func _offers(m: AoDMatch, actor: int, stage: int, refreshes: int, excluded: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("age-of-darkness:cartas:%d:%d:%d:%d" % [m.base_seed, actor, stage, refreshes])
	var result := []
	var seen: Array = excluded.duplicate()
	for i in OFFER_COUNT:
		var rarity := AoDCardData.roll_rarity(rng, stage)
		var pool := AoDCardData.pool(rarity, seen)
		# An exhausted rarity cannot bypass its stage restrictions (especially EX).
		if pool.is_empty():
			var weights := AoDCardData.odds(stage)
			for tier in AoDCardData.RARITIES.size():
				if int(weights[tier]) > 0:
					pool.append_array(AoDCardData.pool(AoDCardData.RARITIES[tier],seen))
			pool.sort()
		var id := str(pool[rng.randi_range(0,pool.size()-1)])
		seen.append(id)
		var offer: Dictionary = AoDCardData.CARDS[id].duplicate(true)
		offer["id"] = id
		match str(offer["kind"]):
			"hero":
				var heroes := AoDHeroData.heroes_of_cost(int(offer["cost"]),true,m.expansion_factions)
				if heroes.is_empty():
					offer["kind"] = "gold"
					offer["gold"] = int(offer["cost"]) * int(offer["stars"])
				else:
					offer["hero_id"] = str(heroes[rng.randi_range(0,heroes.size()-1)])
					offer["fallback"] = int(offer["cost"]) * int(offer["stars"])
			"equip", "upgrade":
				var items: Array = offer["items"]
				offer["item_id"] = str(items[rng.randi_range(0,items.size()-1)])
		offer["description"] = AoDCardData.description(offer)
		result.append(offer)
	return result

static func _valid(m: AoDMatch, actor: int, draft: Dictionary) -> bool:
	return (actor >= 0 and actor < m.players.size() and
		m.mode == AoDDefs.Mode.EXPANSION and m.phase == AoDDefs.Phase.PREP and
		int(draft.get("actor",-1)) == actor and
		int(draft.get("stage",0)) == int((m.round_number - 1) / 6) + 1 and pending(draft))

static func refresh(m: AoDMatch, actor: int, draft: Dictionary) -> Dictionary:
	if not _valid(m,actor,draft):
		return {"ok":false,"error":"borrador_no_disponible"}
	var used := int(draft.get("refreshes",0))
	if used >= MAX_REFRESHES:
		return {"ok":false,"error":"renovaciones_agotadas"}
	var old_ids := []
	for offer in draft["offers"]:
		old_ids.append(str(offer["id"]))
	used += 1
	draft["refreshes"] = used
	draft["offers"] = _offers(m,actor,int(draft["stage"]),used,old_ids)
	m.emit_event("card_refresh", {"actor":actor,"stage":draft["stage"],"refreshes":used})
	return {"ok":true,"refreshes":used}

static func pick(m: AoDMatch, actor: int, draft: Dictionary, card_id: String) -> Dictionary:
	if not _valid(m,actor,draft):
		return {"ok":false,"error":"borrador_no_disponible"}
	var offer: Dictionary = {}
	for candidate in draft["offers"]:
		if str(candidate["id"]) == card_id:
			offer = candidate
			break
	if offer.is_empty():
		return {"ok":false,"error":"carta_invalida"}
	var p: AoDPlayerState = m.players[actor]
	var reward := _apply(m,p,offer)
	draft["picked"] = card_id
	draft["reward"] = reward
	m.emit_event("card_pick", {"actor":actor,"stage":draft["stage"],"card_id":card_id,"rarity":offer["rarity"],"reward":reward})
	return {"ok":true,"card_id":card_id,"reward":reward}

static func _apply(m: AoDMatch, p: AoDPlayerState, offer: Dictionary) -> Dictionary:
	var reward := {"title":str(offer["title"]),"gold":0,"xp":0,"hp":0}
	var gold_before := p.gold
	var kind := str(offer["kind"])
	var fallback := int(offer.get("fallback",0))
	match kind:
		"gold":
			p.gold += int(offer["gold"])
		"xp":
			reward["xp"] = _grant_xp(p,int(offer["xp"]))
		"heal":
			var hp_before := p.hp
			p.hp = mini(AoDDefs.START_HP,p.hp+int(offer["hp"]))
			reward["hp"] = p.hp - hp_before
			p.gold += int(offer.get("gold",0))
			if reward["hp"] == 0:
				p.gold += fallback
		"bundle":
			p.gold += int(offer["gold"])
			reward["xp"] = _grant_xp(p,int(offer["xp"]))
		"shop":
			p.gold += int(offer["gold"])
			AoDShop.roll(m,p)
			reward["shop_refreshed"] = true
		"hero":
			var id := str(offer["hero_id"])
			var stars := int(offer["stars"])
			if _grant_hero(m,p,id,stars):
				reward["hero_id"] = id
				reward["stars"] = stars
			else:
				p.gold += fallback
		"equip", "upgrade":
			var result := _gear(p,str(offer["item_id"]),kind == "upgrade")
			if result.is_empty():
				p.armory.append(str(offer["item_id"]))
				reward["armory_item"] = str(offer["item_id"])
			else:
				reward.merge(result,true)
	reward["gold"] = p.gold - gold_before
	return reward

# One unused XP unit converts to one gold only after reaching max level.
static func _grant_xp(p: AoDPlayerState, amount: int) -> int:
	var used := 0
	for i in amount:
		if p.level >= AoDDefs.level_cap(AoDDefs.Mode.EXPANSION):
			p.gold += 1
			continue
		p.xp += 1
		used += 1
		AoDCommands.apply_level_ups(p,true)
	return used

static func _grant_hero(m: AoDMatch, p: AoDPlayerState, id: String, stars: int) -> bool:
	if AoDHeroData.faction_of(id) not in m.expansion_factions:
		return false
	var slot := AoDBoard.first_free_bench(p.bench)
	if slot == -1:
		var matches := 0
		for own in p.all_units():
			if own.hero_id == id and own.star == stars:
				matches += 1
		if matches < 2:
			return false
		slot = p.bench.size()
		p.bench.append(null)
	var unit := AoDUnit.new(m.next_uid,id)
	m.next_uid += 1
	unit.star = stars
	unit.copies = AoDDefs.STAR_COPIES[stars-1]
	unit.purchase_cost = AoDHeroData.cost_of(id,true)
	unit.bench_index = slot
	p.bench[slot] = unit
	var counter := [m.next_uid]
	var merges := AoDFusion.run(m,p,counter)
	m.next_uid = int(counter[0])
	AoDCommands._compact_bench(p)
	for entry in merges:
		var event: Dictionary = entry.duplicate(true)
		event["actor"] = p.index
		m.emit_event("fusion",event)
	return true

static func _gear(p: AoDPlayerState, item_id: String, upgrade: bool) -> Dictionary:
	# Domain lists are sorted by stable uid; deployed units are always considered first.
	var units := p.all_units()
	if upgrade:
		var improvements := {"blade":"thunder","gem":"abyss","plate":"infernal"}
		for u in units:
			for i in u.equipment.size():
				var old := str(u.equipment[i])
				if improvements.has(old):
					var better := str(improvements[old])
					u.equipment[i] = better
					return {"unit_uid":u.uid,"item_id":better,"replaced":old}
	for u in units:
		if u.equipment.size() < AoDEquipment.MAX_COMPONENTS:
			u.equipment.append(item_id)
			return {"unit_uid":u.uid,"item_id":item_id}
	return {}

static func choose_bot(m: AoDMatch, actor: int, draft: Dictionary) -> String:
	if not _valid(m,actor,draft):
		return ""
	var p: AoDPlayerState = m.players[actor]
	var best_id := ""
	var best_score := -1.0
	for offer in draft["offers"]:
		var score := float(int(offer.get("gold",0)))
		match str(offer["kind"]):
			"xp","bundle": score += float(offer["xp"]) * (1.1 if p.level < AoDDefs.level_cap(AoDDefs.Mode.EXPANSION) else 1.0)
			"heal": score += minf(float(AoDDefs.START_HP-p.hp),float(offer["hp"])) * 0.55 if p.hp < AoDDefs.START_HP else float(offer["fallback"])
			"hero": score += float(offer["cost"] * AoDDefs.STAR_COPIES[int(offer["stars"])-1]) if p.free_bench_slots() > 0 else float(offer["fallback"])
			"equip","upgrade": score += float(AoDEquipment.price(str(offer["item_id"]))) + (2.0 if not p.all_units().is_empty() else 0.0)
			"shop": score += 1.5
		if score > best_score:
			best_score = score
			best_id = str(offer["id"])
	return best_id
