class_name AoDBot
## Política de preparación del rival. Usa los mismos comandos, costes y límites
## que el jugador: no recibe oro extra ni lee futuras ofertas. Sus decisiones
## están limitadas por ronda y registra los motivos en depuración.

var side: int = AoDDefs.Side.ENEMY
var rng: RandomNumberGenerator
var debug_log: Array = []
var max_buys_per_round := 3


func _init(seed_value: int, p_side: int = AoDDefs.Side.ENEMY) -> void:
	side = p_side
	rng = RandomNumberGenerator.new()
	rng.seed = seed_value


## Prepara el bando antes del combate: experiencia, compras, colocación, sello y listo.
func act(m: AoDMatch) -> void:
	debug_log.clear()
	if m.match_over:
		return
	var player: AoDPlayerState = m.players[side]
	if m.pending_card(side):
		# Use the same four free renewals when no offer is useful, not hidden information.
		for attempt in 2:
			var has_quality := false
			for offer in m.card_drafts[side]["offers"]:
				if offer["rarity"] != "Raro" or offer["kind"] == "xp":
					has_quality = true
					break
			if has_quality: break
			if not _issue(m,{"type":"card_refresh"}).ok: break
		var card := AoDCardSystem.choose_bot(m,side,m.card_drafts[side])
		if not card.is_empty(): _issue(m,{"type":"card_pick","card_id":card})
	if m.pending_armory(side):
		var item := AoDArmorySystem.choose_bot(m,side,m.armory_drafts[side])
		if not item.is_empty(): _issue(m,{"type":"armory_pick","item_id":item})
	# 1. Subir de nivel si sobra oro.
	if player.level < AoDDefs.level_cap(m.mode) and player.gold >= 8:
		if _issue(m, {"type": "buy_xp"}).ok:
			debug_log.append("Ronda %d: compra experiencia con oro de sobra." % m.round_number)
	# 2. Compras limitadas por ronda.
	var buys := 0
	for offer in player.shop.duplicate():
		if buys >= max_buys_per_round:
			break
		if offer.sold:
			continue
		if player.gold < offer.cost + _reserve(m):
			continue
		if _wants_hero(m, player, offer.hero_id):
			if _issue(m, {"type": "buy", "offer_id": offer.offer_id}).ok:
				buys += 1
				debug_log.append("Ronda %d: compra %s." % [m.round_number, offer.hero_id])
	# 3. Actualizar la tienda si todavía sobra oro.
	if player.gold >= 10 and player.free_bench_slots() >= 2:
		if _issue(m, {"type": "reroll"}).ok:
			debug_log.append("Ronda %d: actualiza la tienda con oro de sobra." % m.round_number)
			for offer in player.shop.duplicate():
				if player.gold < offer.cost + _reserve(m):
					continue
				if _wants_hero(m, player, offer.hero_id):
					if _issue(m, {"type": "buy", "offer_id": offer.offer_id}).ok:
						debug_log.append("Ronda %d: compra %s tras actualizar." % [m.round_number, offer.hero_id])
	# 4. Colocación: guardianes delante, tiradores detrás.
	_deploy_units(m, player)
	# 5. Sello del pacto sobre una pieza con compañero adyacente.
	_set_seal(m, player)
	# Spend only spare gold, at most one item per round; same commands as humans.
	if AoDDefs.expanded(m.mode):
		_equip_free_gear(m,player)
	elif m.round_number >= 3 and player.gold >= 6:
		for u in player.deployed_units():
			if u.equipment.size() < AoDEquipment.MAX_COMPONENTS:
				var part := "plate" if AoDHeroData.class_of(u.hero_id) == "guardian" else "blade"
				if _issue(m,{"type":"equip","uid":u.uid,"part":part}).ok:
					debug_log.append("Compra equipo para %s." % u.hero_id)
				break
	# 6. Confirmar preparación.
	_issue(m, {"type": "ready"})


func _issue(m: AoDMatch, cmd: Dictionary) -> Dictionary:
	cmd["id"] = m.new_command_id()
	cmd["round"] = m.round_number
	return AoDCommands.apply(m, side, cmd)


func _reserve(m: AoDMatch) -> int:
	return 0 if m.round_number <= 3 else 2


func _wants_hero(m: AoDMatch, player: AoDPlayerState, hero_id: String) -> bool:
	var owned := 0
	for u in player.all_units():
		if u.hero_id == hero_id:
			owned += 1
	# Completa un trío.
	if owned % 3 == 2:
		return true
	var cls := AoDHeroData.class_of(hero_id)
	var deployed := player.deployed_units()
	# Cubre roles.
	var role_count := 0
	for u in deployed:
		if AoDHeroData.class_of(u.hero_id) == cls:
			role_count += 1
	if cls == "guardian" and role_count < 2:
		return true
	if cls == "tirador" and role_count < 2:
		return true
	# Busca segunda identidad de facción para la sinergia.
	var fac := AoDHeroData.faction_of(hero_id)
	var fac_count := 0
	for u in deployed:
		if AoDHeroData.faction_of(u.hero_id) == fac:
			fac_count += 1
	if fac_count == 1:
		return true
	# Compra oportunista moderada.
	return rng.randf() < 0.35


func _deploy_units(m: AoDMatch, player: AoDPlayerState) -> void:
	var row_for_class := {"guardian": 3, "duelista": 2, "mistico": 1, "tirador": 0}
	var bench_units := player.bench_units()
	bench_units.sort_custom(func(a, b):
		var ra: int = row_for_class.get(AoDHeroData.class_of(a.hero_id), 1)
		var rb: int = row_for_class.get(AoDHeroData.class_of(b.hero_id), 1)
		if ra != rb:
			return ra > rb
		return a.uid < b.uid)
	for u in bench_units:
		if player.board.size() >= player.level:
			break
		var preferred: int = row_for_class.get(AoDHeroData.class_of(u.hero_id), 1)
		if side == AoDDefs.Side.PLAYER: preferred = 7-preferred
		var pos := _find_free_tile(player, preferred, u)
		if pos == Vector2i(-1, -1):
			continue
		if _issue(m, {"type": "place", "uid": u.uid, "target": "board", "x": pos.x, "y": pos.y}).ok:
			debug_log.append("Ronda %d: despliega %s en (%d,%d)." % [m.round_number, u.hero_id, pos.x, pos.y])


func _find_free_tile(player: AoDPlayerState, preferred_row: int, unit: AoDUnit) -> Vector2i:
	var faction := AoDHeroData.faction_of(unit.hero_id)
	var best := Vector2i(-1, -1)
	var best_score := -999999
	var cols := [3, 4, 2, 5, 1, 6, 0, 7]
	for row_offset in [0, -1, 1, -2, 2, -3, 3]:
		var row: int = preferred_row + row_offset
		if not AoDDefs.row_for_side(side,row):
			continue
		for col in cols:
			var pos := Vector2i(col, row)
			if not AoDBoard.is_free(player.board, pos):
				continue
			# Prefiere casillas adyacentes a un aliado de la misma facción.
			var score: int = -absi(row_offset) * 10
			for other in player.deployed_units():
				if other.uid == unit.uid:
					continue
				if AoDHeroData.faction_of(other.hero_id) == faction and AoDDefs.manhattan(other.board_pos, pos) == 1:
					score += 25
				if AoDDefs.manhattan(other.board_pos,pos) == 1 and not AoDResonance.recipe_for(other.hero_id,unit.hero_id).is_empty(): score += 12
			if score > best_score:
				best_score = score
				best = pos
	return best


func _set_seal(m: AoDMatch, player: AoDPlayerState) -> void:
	var best: AoDUnit = null
	for u in player.deployed_units():
		var has_partner := false
		for v in player.deployed_units():
			if v.uid == u.uid:
				continue
			if AoDHeroData.faction_of(v.hero_id) != AoDHeroData.faction_of(u.hero_id):
				continue
			if AoDDefs.manhattan(u.board_pos, v.board_pos) == 1:
				has_partner = true
				break
		if not has_partner:
			continue
		if best == null or u.star > best.star or (u.star == best.star and u.uid < best.uid):
			best = u
	if best != null and player.seal_uid != best.uid:
		if _issue(m, {"type": "seal", "uid": best.uid}).ok:
			debug_log.append("Ronda %d: marca el pacto en %s." % [m.round_number, best.hero_id])

func _equip_free_gear(m: AoDMatch,player: AoDPlayerState) -> void:
	for id in player.armory.duplicate():
		var best: AoDUnit = null
		var best_score := -1
		for u in player.deployed_units():
			if u.equipment.size() >= AoDEquipment.MAX_COMPONENTS: continue
			var role := AoDHeroData.class_of(u.hero_id)
			var item_role := AoDArmoryData.role(str(id))
			var score: int = 3-u.equipment.size()
			if (role=="guardian" and item_role=="Defensa") or (role=="mistico" and item_role=="Apoyo") or (role in ["duelista","tirador"] and item_role=="Ofensiva"): score+=3
			if score>best_score: best_score=score;best=u
		if best != null: _issue(m,{"type":"equip","uid":best.uid,"part":id})
