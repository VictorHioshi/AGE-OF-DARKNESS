class_name AoDArmorySystem
## Five free choices every even round. All selected gear enters a persistent
## personal inventory and cannot be redeemed for gold or duplicated.
const OFFER_COUNT := 5

static func pending(draft: Dictionary) -> bool:
	return not draft.is_empty() and str(draft.get("picked","")).is_empty() and not draft.get("offers",[]).is_empty()

static func open(m: AoDMatch,actor: int) -> Dictionary:
	if m.mode != AoDDefs.Mode.EXPANSION or m.round_number % 2 != 0 or actor < 0 or actor >= 2:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("age-of-darkness:armory:%d:%d:%d" % [m.base_seed,actor,m.round_number])
	var weights := AoDArmoryData.odds(m.round_number)
	var roles := ["Defensa","Ofensiva","Apoyo","",""]
	var offers := []
	var seen := []
	for group in roles:
		var pools := []
		var total := 0
		for tier in range(6):
			var pool := AoDArmoryData.all_items().filter(func(id):
				return int(AoDArmoryData.ITEM_TIERS[id])==tier and id not in seen and (group.is_empty() or AoDArmoryData.role(id)==group))
			pool.sort()
			var weight := int(weights[tier]) if not pool.is_empty() else 0
			pools.append({"pool":pool,"weight":weight})
			total += weight
		if total <= 0:
			for id in AoDArmoryData.all_items():
				if id not in seen and int(weights[int(AoDArmoryData.ITEM_TIERS[id])])>0:
					seen.append(id)
					offers.append(_offer(id))
					break
			continue
		var roll := rng.randi_range(1,total)
		var selected: Array = []
		for p in pools:
			roll -= int(p["weight"])
			if roll <= 0:
				selected = p["pool"]
				break
		var id := str(selected[rng.randi_range(0,selected.size()-1)])
		seen.append(id)
		offers.append(_offer(id))
	return {"actor":actor,"round":m.round_number,"offers":offers,"picked":""}

static func _offer(id: String) -> Dictionary:
	var item := AoDEquipment.item(id)
	return {"id":id,"name":item["name"],"desc":item["desc"],"rarity":AoDArmoryData.rarity(id),"role":AoDArmoryData.role(id),"icon":AoDEquipment.icon(id)}

static func pick(m: AoDMatch,actor: int,draft: Dictionary,id: String) -> Dictionary:
	if actor < 0 or actor >= m.players.size() or m.mode != AoDDefs.Mode.EXPANSION or m.phase != AoDDefs.Phase.PREP or m.round_number != int(draft.get("round",-1)) or actor != int(draft.get("actor",-1)) or not pending(draft):
		return {"ok":false,"error":"armeria_no_disponible"}
	for offer in draft["offers"]:
		if offer["id"] == id:
			m.players[actor].armory.append(id)
			draft["picked"] = id
			m.emit_event("armory_pick",{"actor":actor,"item":id,"round":m.round_number,"rarity":offer["rarity"]})
			return {"ok":true}
	return {"ok":false,"error":"objeto_invalido"}

static func choose_bot(m: AoDMatch,actor: int,draft: Dictionary) -> String:
	var best := ""
	var best_score := -1
	for offer in draft.get("offers",[]):
		var id := str(offer["id"])
		var score := int(AoDArmoryData.ITEM_TIERS[id])*4
		for u in m.players[actor].deployed_units():
			if u.equipment.size() < AoDEquipment.MAX_COMPONENTS:
				var role := AoDHeroData.class_of(u.hero_id)
				if (role=="guardian" and offer["role"]=="Defensa") or (role=="mistico" and offer["role"]=="Apoyo") or (role in ["duelista","tirador"] and offer["role"]=="Ofensiva"):
					score += 2
					break
		if score > best_score:
			best_score=score
			best=id
	return best
