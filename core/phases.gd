class_name AoDPhases
## Reglas de fase: apertura de ronda, bloqueo de formación, resolución de daño
## y transición a la ronda siguiente. Aplica la resolución una sola vez.

static func start_match(m: AoDMatch) -> void:
	m.phase = AoDDefs.Phase.PREP
	if m.is_training():
		AoDShop.roll(m, m.players[0])
	elif m.mode == AoDDefs.Mode.EXPANSION:
		var commons := AoDHeroData.heroes_of_cost(1,true,m.expansion_factions)
		var rares := AoDHeroData.heroes_of_cost(2,true,m.expansion_factions)
		var starter := "yura" if rares.has("yura") else str(rares[0])
		AoDShop.roll(m, m.players[0], [str(commons[0]),str(commons[1]),starter])
	else:
		# La primera tienda ofrece a Yura e Iori junto a tres ofertas aleatorias.
		AoDShop.roll(m, m.players[0], ["yura", "iori"])
	AoDShop.roll(m, m.players[1])
	_open_card_drafts(m)
	m.emit_event("round_start", {"round": m.round_number})


## Congela la formación, calcula sinergias y vínculos y crea una copia
## independiente para la pelea. La copia jamás modifica las piezas compradas.
static func lock_formation(m: AoDMatch) -> void:
	if m.pending_card(0) or m.pending_card(1) or m.pending_armory(0) or m.pending_armory(1):
		return
	m.phase = AoDDefs.Phase.LOCK
	var snapshot := {"round": m.round_number, "sides": []}
	if m.mode in [AoDDefs.Mode.EXPANSION,AoDDefs.Mode.EXPANSION_PRACTICE]:
		snapshot["expanded_kits"] = true
	if m.mode == AoDDefs.Mode.EXPANSION:
		snapshot["captain_ids"] = m.captain_ids.duplicate()
	for side in 2:
		var player: AoDPlayerState = m.players[side]
		var units: Array = []
		for pos in player.board:
			var u: AoDUnit = player.board[pos]
			units.append({
				"uid": u.uid,
				"hero_id": u.hero_id,
				"star": u.star,
				"equipment": u.equipment.duplicate(),
				"pos": [pos.x, pos.y],
				"bearer": u.uid == player.seal_uid,
			})
		units.sort_custom(func(a, b): return int(a["uid"]) < int(b["uid"]))
		var syn := AoDSynergy.compute(player.deployed_units())
		var link := resolve_link(player)
		snapshot["sides"].append({"units": units, "synergies": syn, "link": link})
	m.battle_snapshot = snapshot
	m.phase = AoDDefs.Phase.COMBAT
	m.emit_event("lock", {"round": m.round_number})


## Vincula al portador con un héroe distinto de su misma facción situado justo
## arriba, abajo, a la izquierda o a la derecha. Con varias opciones se usa el
## menor uid estable como predeterminado.
static func resolve_link(player: AoDPlayerState) -> Dictionary:
	var bearer: AoDUnit = null
	for u in player.deployed_units():
		if u.uid == player.seal_uid:
			bearer = u
			break
	if bearer == null:
		return {"bearer_uid": -1, "partner_uid": -1, "active": false}
	var candidates: Array = []
	for u in player.deployed_units():
		if u.uid == bearer.uid:
			continue
		if AoDHeroData.faction_of(u.hero_id) != AoDHeroData.faction_of(bearer.hero_id):
			continue
		if AoDDefs.manhattan(u.board_pos, bearer.board_pos) != 1:
			continue
		candidates.append(u)
	if candidates.is_empty():
		return {"bearer_uid": bearer.uid, "partner_uid": -1, "active": false}
	candidates.sort_custom(func(a, b): return a.uid < b.uid)
	var chosen: AoDUnit = candidates[0]
	if player.seal_partner_uid != -1:
		for c in candidates:
			if c.uid == player.seal_partner_uid:
				chosen = c
				break
	return {"bearer_uid": bearer.uid, "partner_uid": chosen.uid, "active": true}


## Aplica el daño de resolución una sola vez y comprueba el final de partida.
static func resolve_round(m: AoDMatch, battle_result: Dictionary) -> Dictionary:
	if m.resolution_applied:
		return {"applied": false}
	m.resolution_applied = true
	var battle_winner := int(battle_result.get("winner", 2))
	var survivors: Array = battle_result.get("survivors", [0, 0])
	var dmg_to_player := 0
	var dmg_to_enemy := 0
	if battle_winner == AoDDefs.Side.PLAYER:
		dmg_to_enemy = AoDDefs.expansion_damage(m.round_number,int(survivors[0])) if m.mode == AoDDefs.Mode.EXPANSION else AoDDefs.BASE_ROUND_DAMAGE + m.round_number + AoDDefs.SURVIVOR_DAMAGE * int(survivors[0])
	elif battle_winner == AoDDefs.Side.ENEMY:
		dmg_to_player = AoDDefs.expansion_damage(m.round_number,int(survivors[1])) if m.mode == AoDDefs.Mode.EXPANSION else AoDDefs.BASE_ROUND_DAMAGE + m.round_number + AoDDefs.SURVIVOR_DAMAGE * int(survivors[1])
	else:
		dmg_to_player = AoDDefs.DRAW_ROUND_DAMAGE + m.round_number
		dmg_to_enemy = AoDDefs.DRAW_ROUND_DAMAGE + m.round_number
	var p0: AoDPlayerState = m.players[0]
	var p1: AoDPlayerState = m.players[1]
	p0.hp = maxi(0, p0.hp - dmg_to_player)
	p1.hp = maxi(0, p1.hp - dmg_to_enemy)
	p0.stats["damage_taken"] = int(p0.stats.get("damage_taken", 0)) + dmg_to_player
	p1.stats["damage_taken"] = int(p1.stats.get("damage_taken", 0)) + dmg_to_enemy
	m.last_round_winner = battle_winner
	var summary := {
		"round": m.round_number,
		"winner": battle_winner,
		"player_damage": dmg_to_player,
		"enemy_damage": dmg_to_enemy,
		"player_hp": p0.hp,
		"enemy_hp": p1.hp,
		"survivors": survivors,
	}
	_check_match_end(m)
	summary["match_over"] = m.match_over
	summary["match_winner"] = m.winner
	m.emit_event("resolution", summary)
	return {"applied": true, "summary": summary}


static func _check_match_end(m: AoDMatch) -> void:
	var p0: AoDPlayerState = m.players[0]
	var p1: AoDPlayerState = m.players[1]
	if p0.hp <= 0 and p1.hp <= 0:
		m.match_over = true
		m.winner = 2
	elif p0.hp <= 0:
		m.match_over = true
		m.winner = 1
	elif p1.hp <= 0:
		m.match_over = true
		m.winner = 0
	elif m.round_number >= (AoDDefs.EXPANSION_MAX_ROUNDS if m.mode == AoDDefs.Mode.EXPANSION else AoDDefs.MAX_ROUNDS):
		m.match_over = true
		if p0.hp > p1.hp:
			m.winner = 0
		elif p1.hp > p0.hp:
			m.winner = 1
		else:
			m.winner = 2


## Ronda siguiente: ingresos, interés, experiencia, formación restaurada y tienda.
static func open_next_round(m: AoDMatch) -> void:
	m.round_number += 1
	m.resolution_applied = false
	for side in 2:
		var p: AoDPlayerState = m.players[side]
		# El interés se calcula con el oro guardado antes de pagar ingresos.
		var interest := mini(AoDDefs.MAX_INTEREST, int(p.gold / 10))
		var income := AoDDefs.BASE_INCOME + interest
		if side == m.last_round_winner:
			income += AoDDefs.WIN_BONUS
		if m.mode == AoDDefs.Mode.EXPANSION:
			income = AoDDefs.expansion_income(m.round_number,p.gold,side == m.last_round_winner,maxi(p.win_streak,p.loss_streak))
		p.gold += income
		p.xp += AoDDefs.expansion_round_xp(m.round_number) if m.mode == AoDDefs.Mode.EXPANSION else AoDDefs.ROUND_XP
		AoDCommands.apply_level_ups(p,AoDDefs.expanded(m.mode))
		AoDShop.open_for_round(m, p)
		p.ready = false
	m.phase = AoDDefs.Phase.PREP
	_open_card_drafts(m)
	_open_armory_drafts(m)
	m.emit_event("round_start", {"round": m.round_number, "interest": true})


## Escenario de entrenamiento «Dos hojas bajo la luna».
## Yura portadora en (3,4); Iori aliado en (4,4) o en diagonal (4,5).
## Enemigos: Iori (3,3) y Sair (4,3). El rival no lleva sello.
static func setup_training_scenario(m: AoDMatch, diagonal: bool = false) -> void:
	var p: AoDPlayerState = m.players[0]
	var e: AoDPlayerState = m.players[1]
	p.board = {}
	p.bench = []
	p.bench.resize(AoDDefs.BENCH_SIZE)
	p.seal_uid = -1
	p.seal_partner_uid = -1
	p.gold = 0
	p.level = 4
	e.board = {}
	e.bench = []
	e.bench.resize(AoDDefs.BENCH_SIZE)
	e.seal_uid = -1
	e.seal_partner_uid = -1
	var yura := _add_unit(m, p, "yura", Vector2i(3, 4))
	var iori_pos := Vector2i(4, 5) if diagonal else Vector2i(4, 4)
	var iori := _add_unit(m, p, "iori", iori_pos)
	_add_unit(m, e, "iori", Vector2i(3, 3))
	_add_unit(m, e, "sair", Vector2i(4, 3))
	p.seal_uid = yura.uid
	p.seal_partner_uid = -1 if diagonal else iori.uid
	m.training = {"scenario": "dos_hojas_bajo_la_luna", "diagonal": diagonal, "yura_uid": yura.uid, "iori_uid": iori.uid}


static func _add_unit(m: AoDMatch, player: AoDPlayerState, hero_id: String, pos: Vector2i) -> AoDUnit:
	var u := AoDUnit.new(m.next_uid, hero_id)
	m.next_uid += 1
	u.location = AoDDefs.UnitLocation.BOARD
	u.board_pos = pos
	player.board[pos] = u
	return u

static func setup_expansion_practice(m: AoDMatch, id: String, star: int, diagonal: bool = false) -> void:
	var p: AoDPlayerState = m.players[0]
	var e: AoDPlayerState = m.players[1]
	for player in [p,e]:
		player.board.clear()
		player.bench = []
		player.bench.resize(AoDDefs.BENCH_SIZE)
		player.shop.clear()
		player.armory = ["blade","plate","gem"] if player.index==0 else []
		player.gold = 0
		player.hp = 100
		player.level = 4
		player.seal_uid = -1
		player.seal_partner_uid = -1
		player.ready = false
	var hero := _add_unit(m,p,id,Vector2i(3,4))
	hero.star = clampi(star,1,3)
	hero.copies = AoDDefs.STAR_COPIES[hero.star-1]
	var partner_id := ""
	for candidate in AoDHeroData.expansion_ids_for_faction(AoDHeroData.faction_of(id)):
		if candidate != id:
			partner_id = candidate
			break
	var partner := _add_unit(m,p,partner_id,Vector2i(4,5) if diagonal else Vector2i(4,4))
	p.seal_uid = hero.uid
	p.seal_partner_uid = -1 if diagonal else partner.uid
	for i in 2:
		var foe := _add_unit(m,e,"iori" if i==0 else "orien",Vector2i(3+i,3))
		foe.star = hero.star
		foe.copies = AoDDefs.STAR_COPIES[foe.star-1]
	m.training = {"scenario":"coleccion","hero_id":id,"star":hero.star,"diagonal":diagonal}
	m.phase = AoDDefs.Phase.PREP
	m.resolution_applied = false
	m.match_over = false

static func _open_card_drafts(m: AoDMatch) -> void:
	if m.mode != AoDDefs.Mode.EXPANSION or AoDDefs.wave(m.round_number) != 1:
		return
	for side in 2:
		m.card_drafts[side] = AoDCardSystem.open(m,side,AoDDefs.stage(m.round_number))

static func _open_armory_drafts(m: AoDMatch) -> void:
	if m.mode != AoDDefs.Mode.EXPANSION or m.round_number % 2 != 0:
		return
	for side in 2:
		m.armory_drafts[side] = AoDArmorySystem.open(m,side)
