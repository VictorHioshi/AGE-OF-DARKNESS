extends RefCounted
## Utilidades compartidas por las suites de pruebas.
## Uso: const Kit = preload("res://tests/cases/test_helpers.gd")


static func cmd(m: AoDMatch, actor: int, type: String, extra: Dictionary = {}) -> Dictionary:
	var c := {"id": m.new_command_id(), "round": m.round_number, "type": type}
	for k in extra:
		c[k] = extra[k]
	return AoDCommands.apply(m, actor, c)


static func spec(hero: String, star: int, x: int, y: int) -> Dictionary:
	return {"hero": hero, "star": star, "x": x, "y": y}


## Construye una foto de combate con uids estables. bearer_index y partner_index
## son índices dentro de la lista de cada bando (-1 si no hay).
static func make_snapshot(side0: Array, side1: Array, bearer0: int = -1, partner0: int = -1) -> Dictionary:
	var sides: Array = []
	var next_uid := 1
	for side in 2:
		var specs: Array = side0 if side == 0 else side1
		var deployed: Array = []
		var units: Array = []
		var uids: Array = []
		for s in specs:
			var u := AoDUnit.new(next_uid, str(s["hero"]))
			u.star = int(s.get("star", 1))
			u.copies = AoDDefs.STAR_COPIES[u.star - 1]
			u.location = AoDDefs.UnitLocation.BOARD
			u.board_pos = Vector2i(int(s["x"]), int(s["y"]))
			deployed.append(u)
			uids.append(u.uid)
			units.append({"uid": u.uid, "hero_id": u.hero_id, "star": u.star, "pos": [u.board_pos.x, u.board_pos.y], "bearer": false})
			next_uid += 1
		var syn := AoDSynergy.compute(deployed)
		var link := {"bearer_uid": -1, "partner_uid": -1, "active": false}
		if side == 0 and bearer0 >= 0 and bearer0 < uids.size():
			link["bearer_uid"] = uids[bearer0]
			if partner0 >= 0 and partner0 < uids.size():
				link["partner_uid"] = uids[partner0]
				link["active"] = true
			for entry in units:
				entry["bearer"] = int(entry["uid"]) == int(link["bearer_uid"])
		sides.append({"units": units, "synergies": syn, "link": link})
	return {"round": 1, "sides": sides}


static func find_events(events: Array, type: String, source_uid: int = -1) -> Array:
	var out: Array = []
	for e in events:
		if str(e.get("type", "")) != type:
			continue
		if source_uid != -1 and int(e.get("source", -1)) != source_uid:
			continue
		out.append(e)
	return out


static func total_damage(events: Array, target_uid: int) -> int:
	var total := 0
	for e in events:
		if str(e.get("type", "")) != "damage":
			continue
		if int(e.get("target", -1)) != target_uid:
			continue
		total += int(e.get("hp_removed", 0))
	return total


## Ejecuta la simulación hasta que el lanzador ejecute su habilidad.
static func run_until_ability(battle: AoDBattle, caster_uid: int, max_steps: int = 120) -> void:
	for u in battle.units:
		if u.uid == caster_uid:
			u.mana = AoDDefs.MANA_MAX
	for i in max_steps:
		if battle.finished:
			return
		battle.step_once()
		for e in battle.events:
			if str(e.get("type", "")) == "ability" and int(e.get("source", -1)) == caster_uid:
				return


static func add_gold_shop(m: AoDMatch, player: AoDPlayerState, hero_id: String, cost: int) -> AoDShopOffer:
	var offer := AoDShopOffer.new()
	offer.offer_id = m.next_offer_id
	m.next_offer_id += 1
	offer.hero_id = hero_id
	offer.cost = cost
	player.shop = [offer]
	return offer
