class_name AoDCommands
## Punto único de entrada de órdenes. Los controles y el bot proponen comandos;
## el dominio valida y actualiza el estado; las vistas solo reproducen eventos.
##
## Un comando contiene: id (único), actor (0 jugador / 1 bot), round y type.
## Las órdenes repetidas, caducadas o ilegales se rechazan sin mutar el estado.

static func apply(m: AoDMatch, actor: int, cmd: Dictionary) -> Dictionary:
	var cmd_id := int(cmd.get("id", 0))
	if cmd_id != 0 and m.accepted_command_ids.has(cmd_id):
		return _fail("comando_duplicado")
	if actor < 0 or actor >= m.players.size():
		return _fail("actor_invalido")
	if m.match_over:
		return _fail("partida_terminada")
	if int(cmd.get("round", -1)) != m.round_number:
		return _fail("comando_caducado")
	var type := str(cmd.get("type", ""))
	if m.pending_card(actor) and type not in ["card_pick","card_refresh","captain_pick"]:
		return _fail("elige_carta")
	if m.pending_armory(actor) and type != "armory_pick":
		return _fail("elige_armamento")
	var result: Dictionary = {}
	match type:
		"buy": result = _buy(m, actor, cmd)
		"sell": result = _sell(m, actor, cmd)
		"place": result = _place(m, actor, cmd)
		"reroll": result = _reroll(m, actor, cmd)
		"lock": result = _lock(m, actor, cmd)
		"buy_xp": result = _buy_xp(m, actor, cmd)
		"seal": result = _seal(m, actor, cmd)
		"ready": result = _ready(m, actor, cmd)
		"equip": result = _equip(m, actor, cmd)
		"unequip": result = _unequip(m, actor, cmd)
		"card_pick": result = _card_pick(m,actor,cmd)
		"card_refresh": result = _card_refresh(m,actor)
		"captain_pick": result = _captain_pick(m,actor,cmd)
		"armory_pick": result = AoDArmorySystem.pick(m,actor,m.armory_drafts[actor],str(cmd.get("item_id","")))
		_: result = _fail("comando_desconocido")
	if result["ok"]:
		if cmd_id != 0:
			m.accepted_command_ids[cmd_id] = true
		var entry := cmd.duplicate(true)
		entry["actor"] = actor
		m.command_log.append(entry)
	return result


static func _fail(error: String) -> Dictionary:
	return {"ok": false, "error": error}


# ---------------------------------------------------------------- compras

static func _buy(m: AoDMatch, actor: int, cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	var offer_id := int(cmd.get("offer_id", -1))
	var offer: AoDShopOffer = null
	for o in player.shop:
		if o.offer_id == offer_id:
			offer = o
			break
	if offer == null or offer.sold:
		return _fail("oferta_invalida")
	if player.gold < offer.cost:
		return _fail("oro_insuficiente")
	# Simular la compra y todas sus fusiones antes de cobrar.
	if not _simulate_buy(m, player, offer.hero_id):
		return _fail("reserva_llena")
	# Confirmar exactamente lo simulado.
	player.gold -= offer.cost
	offer.sold = true
	var unit := AoDUnit.new(m.next_uid, offer.hero_id)
	if m.mode == AoDDefs.Mode.EXPANSION:
		unit.purchase_cost = offer.cost
	m.next_uid += 1
	unit.location = AoDDefs.UnitLocation.BENCH
	var slot := AoDBoard.first_free_bench(player.bench)
	if slot == -1:
		# Reserva llena: la unidad desborda temporalmente y la fusión la integra.
		slot = player.bench.size()
		player.bench.append(unit)
	unit.bench_index = slot
	player.bench[slot] = unit
	var counter: Array = [m.next_uid]
	var merges := AoDFusion.run(m, player, counter)
	m.next_uid = int(counter[0])
	_compact_bench(player)
	m.emit_event("buy", {"actor": actor, "hero_id": offer.hero_id, "cost": offer.cost, "gold": player.gold, "offer_id": offer_id, "uid": unit.uid})
	for merge_info in merges:
		m.emit_event("fusion", {"actor": actor, "hero_id": merge_info["hero_id"], "star": merge_info["star"], "uid": merge_info["uid"], "kept_seal": merge_info["kept_seal"]})
	return {"ok": true}


static func _simulate_buy(m: AoDMatch, player: AoDPlayerState, hero_id: String) -> bool:
	var clone := _clone_player(player)
	var unit := AoDUnit.new(m.next_uid, hero_id)
	unit.location = AoDDefs.UnitLocation.BENCH
	var slot := AoDBoard.first_free_bench(clone.bench)
	if slot == -1:
		slot = clone.bench.size()
		clone.bench.append(unit)
	unit.bench_index = slot
	clone.bench[slot] = unit
	var counter: Array = [m.next_uid + 1]
	AoDFusion.run(m, clone, counter)
	return AoDBoard.bench_count(clone.bench) <= AoDDefs.BENCH_SIZE


static func _compact_bench(player: AoDPlayerState) -> void:
	var units: Array = []
	for u in player.bench:
		if u != null:
			units.append(u)
	units.sort_custom(func(a, b): return a.bench_index < b.bench_index)
	player.bench = []
	player.bench.resize(AoDDefs.BENCH_SIZE)
	for i in units.size():
		units[i].location = AoDDefs.UnitLocation.BENCH
		units[i].bench_index = i
		player.bench[i] = units[i]


static func _clone_player(player: AoDPlayerState) -> AoDPlayerState:
	var clone := AoDPlayerState.new()
	clone.index = player.index
	clone.hp = player.hp
	clone.gold = player.gold
	clone.level = player.level
	clone.xp = player.xp
	clone.armory = player.armory.duplicate()
	clone.bench = []
	for u in player.bench:
		clone.bench.append(null if u == null else _clone_unit(u))
	clone.board = {}
	for pos in player.board:
		clone.board[pos] = _clone_unit(player.board[pos])
	clone.seal_uid = player.seal_uid
	clone.seal_partner_uid = player.seal_partner_uid
	return clone


static func _clone_unit(unit: AoDUnit) -> AoDUnit:
	var c := AoDUnit.new(unit.uid, unit.hero_id)
	c.purchase_cost = unit.purchase_cost
	c.star = unit.star
	c.copies = unit.copies
	c.equipment = unit.equipment.duplicate()
	c.location = unit.location
	c.bench_index = unit.bench_index
	c.board_pos = unit.board_pos
	return c


# ---------------------------------------------------------------- ventas

static func _sell(m: AoDMatch, actor: int, cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	var uid := int(cmd.get("uid", -1))
	var unit := _owned_unit(player, uid)
	if unit == null:
		return _fail("unidad_invalida")
	if unit.star > 1 and not bool(cmd.get("confirm", false)):
		return _fail("confirmacion_requerida")
	var free := AoDDefs.expanded(m.mode)
	var refund := unit.sell_value(free)
	if free:
		player.armory.append_array(unit.equipment)
	if unit.location == AoDDefs.UnitLocation.BOARD:
		player.board.erase(unit.board_pos)
	elif unit.bench_index >= 0 and unit.bench_index < player.bench.size():
		player.bench[unit.bench_index] = null
	if player.seal_uid == uid:
		player.seal_uid = -1
		player.seal_partner_uid = -1
	player.gold += refund
	_compact_bench(player)
	m.emit_event("sell", {"actor": actor, "hero_id": unit.hero_id, "star": unit.star, "gold": refund, "uid": uid})
	return {"ok": true}


# ---------------------------------------------------------------- movimiento

static func _place(m: AoDMatch, actor: int, cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	var uid := int(cmd.get("uid", -1))
	var unit := _owned_unit(player, uid)
	if unit == null:
		return _fail("unidad_invalida")
	var target := str(cmd.get("target", "board"))
	if target == "board":
		var pos := Vector2i(int(cmd.get("x", -1)), int(cmd.get("y", -1)))
		if not AoDBoard.is_valid_deploy(actor, pos):
			return _fail("casilla_invalida")
		var occupant = player.board.get(pos)
		if occupant == unit:
			return _fail("movimiento_invalido")
		var from_board := unit.location == AoDDefs.UnitLocation.BOARD
		# El nivel limita desplegar desde reserva a una casilla libre.
		if not from_board and occupant == null and player.board.size() >= player.level:
			return _fail("nivel_insuficiente")
		var old_pos := unit.board_pos
		var old_bench := unit.bench_index
		if from_board:
			player.board.erase(old_pos)
		else:
			player.bench[old_bench] = null
		if occupant != null:
			if occupant.location == AoDDefs.UnitLocation.BOARD:
				player.board.erase(occupant.board_pos)
			else:
				player.bench[occupant.bench_index] = null
			if from_board:
				occupant.location = AoDDefs.UnitLocation.BOARD
				occupant.board_pos = old_pos
				player.board[old_pos] = occupant
			else:
				occupant.location = AoDDefs.UnitLocation.BENCH
				occupant.bench_index = old_bench
				player.bench[old_bench] = occupant
		unit.location = AoDDefs.UnitLocation.BOARD
		unit.board_pos = pos
		player.board[pos] = unit
	else:
		var idx := int(cmd.get("bench_index", -1))
		if idx < 0 or idx >= AoDDefs.BENCH_SIZE:
			return _fail("casilla_invalida")
		var occupant = player.bench[idx]
		if occupant == unit:
			return _fail("movimiento_invalido")
		var from_board := unit.location == AoDDefs.UnitLocation.BOARD
		var old_pos := unit.board_pos
		var old_bench := unit.bench_index
		if from_board:
			player.board.erase(old_pos)
		else:
			player.bench[old_bench] = null
		if occupant != null:
			player.bench[idx] = null
			if from_board:
				occupant.location = AoDDefs.UnitLocation.BOARD
				occupant.board_pos = old_pos
				player.board[old_pos] = occupant
			else:
				occupant.location = AoDDefs.UnitLocation.BENCH
				occupant.bench_index = old_bench
				player.bench[old_bench] = occupant
		unit.location = AoDDefs.UnitLocation.BENCH
		unit.bench_index = idx
		player.bench[idx] = unit
	_validate_seal(player)
	m.emit_event("place", {"actor": actor, "uid": uid, "target": target, "x": unit.board_pos.x, "y": unit.board_pos.y, "bench_index": unit.bench_index})
	return {"ok": true}


# ---------------------------------------------------------------- tienda

static func _reroll(m: AoDMatch, actor: int, _cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	# Un intento sin fondos conserva el oro, las ofertas, el bloqueo y el RNG.
	if player.gold < AoDDefs.REROLL_COST:
		return _fail("oro_insuficiente")
	player.gold -= AoDDefs.REROLL_COST
	player.shop_locked = false
	AoDShop.roll(m, player)
	m.emit_event("reroll", {"actor": actor, "gold": player.gold})
	return {"ok": true}


static func _lock(m: AoDMatch, actor: int, _cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	player.shop_locked = not player.shop_locked
	m.emit_event("lock", {"actor": actor, "locked": player.shop_locked})
	return {"ok": true}


static func _buy_xp(m: AoDMatch, actor: int, _cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	if player.level >= AoDDefs.level_cap(m.mode):
		return _fail("nivel_maximo")
	if player.gold < AoDDefs.XP_COST_GOLD:
		return _fail("oro_insuficiente")
	player.gold -= AoDDefs.XP_COST_GOLD
	player.xp += AoDDefs.XP_AMOUNT
	apply_level_ups(player,AoDDefs.expanded(m.mode))
	m.emit_event("buy_xp", {"actor": actor, "level": player.level, "xp": player.xp, "gold": player.gold})
	return {"ok": true}


static func apply_level_ups(player: AoDPlayerState, expanded: bool = false) -> void:
	var mode := AoDDefs.Mode.EXPANSION if expanded else AoDDefs.Mode.NORMAL
	while player.level < AoDDefs.level_cap(mode):
		var threshold := AoDDefs.xp_needed(player.level,mode)
		if threshold <= 0 or player.xp < threshold:
			break
		player.xp -= threshold
		player.level += 1
	if expanded and player.level >= AoDDefs.level_cap(mode):
		player.xp = 0


# ---------------------------------------------------------------- sello

static func _seal(m: AoDMatch, actor: int, cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	var uid := int(cmd.get("uid", -1))
	if uid == -1:
		player.seal_uid = -1
		player.seal_partner_uid = -1
		m.emit_event("seal", {"actor": actor, "uid": -1})
		return {"ok": true}
	var unit := _owned_unit(player, uid)
	if unit == null:
		return _fail("unidad_invalida")
	if not unit.is_deployed():
		return _fail("sello_no_desplegado")
	player.seal_uid = uid
	player.seal_partner_uid = int(cmd.get("partner_uid", -1))
	m.emit_event("seal", {"actor": actor, "uid": uid, "partner_uid": player.seal_partner_uid})
	return {"ok": true}


static func _ready(m: AoDMatch, actor: int, _cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	player.ready = true
	m.emit_event("ready", {"actor": actor})
	return {"ok": true}


# ---------------------------------------------------------------- auxiliares

static func _owned_unit(player: AoDPlayerState, uid: int) -> AoDUnit:
	for u in player.all_units():
		if u.uid == uid:
			return u
	return null


static func _validate_seal(player: AoDPlayerState) -> void:
	if player.seal_uid == -1:
		return
	var bearer := _owned_unit(player, player.seal_uid)
	if bearer == null or not bearer.is_deployed():
		player.seal_uid = -1
		player.seal_partner_uid = -1

# Equipment is purchased only during preparation, never from presentation code.
static func _equip(m: AoDMatch, actor: int, cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	var unit := _owned_unit(player, int(cmd.get("uid", -1)))
	if unit == null:
		return _fail("unidad_invalida")
	var part := str(cmd.get("part", ""))
	if not AoDEquipment.available(part,AoDDefs.expanded(m.mode)):
		return _fail("objeto_invalido")
	if unit.equipment.size() >= AoDEquipment.MAX_COMPONENTS:
		return _fail("equipo_lleno")
	if AoDDefs.expanded(m.mode):
		if part not in player.armory:
			return _fail("objeto_no_disponible")
		player.armory.erase(part)
	else:
		if player.gold < AoDEquipment.price(part):
			return _fail("oro_insuficiente")
		player.gold -= AoDEquipment.price(part)
	unit.equipment.append(part)
	m.emit_event("equip", {"actor": actor, "uid": unit.uid, "part": part, "combo": AoDEquipment.recipe(unit.equipment).get("name", "")})
	return {"ok": true}

static func _unequip(m: AoDMatch, actor: int, cmd: Dictionary) -> Dictionary:
	if m.phase != AoDDefs.Phase.PREP:
		return _fail("fase_invalida")
	var player: AoDPlayerState = m.players[actor]
	var unit := _owned_unit(player, int(cmd.get("uid", -1)))
	if unit == null or unit.equipment.is_empty():
		return _fail("objeto_invalido")
	if AoDDefs.expanded(m.mode):
		player.armory.append_array(unit.equipment)
	else:
		player.gold += AoDEquipment.refund(unit.equipment)
	unit.equipment.clear()
	m.emit_event("unequip", {"actor": actor, "uid": unit.uid})
	return {"ok": true}

static func _card_pick(m: AoDMatch, actor: int, cmd: Dictionary) -> Dictionary:
	if m.mode != AoDDefs.Mode.EXPANSION:
		return _fail("fase_invalida")
	return AoDCardSystem.pick(m,actor,m.card_drafts[actor],str(cmd.get("card_id","")))

static func _card_refresh(m: AoDMatch, actor: int) -> Dictionary:
	if m.mode != AoDDefs.Mode.EXPANSION:
		return _fail("fase_invalida")
	return AoDCardSystem.refresh(m,actor,m.card_drafts[actor])

static func _captain_pick(m: AoDMatch, actor: int, cmd: Dictionary) -> Dictionary:
	if m.mode != AoDDefs.Mode.EXPANSION or m.round_number != 1 or m.phase != AoDDefs.Phase.PREP or bool(m.captain_chosen[actor]):
		return _fail("fase_invalida")
	if not m.card_drafts[actor].is_empty() and not m.pending_card(actor):
		return _fail("fase_invalida")
	var id := str(cmd.get("captain_id",""))
	if AoDCaptainData.get_captain(id).is_empty():
		return _fail("capitan_invalido")
	m.captain_ids[actor] = id
	m.captain_chosen[actor] = true
	if m.captain_ids[1-actor] == id and not m.captain_chosen[1-actor]:
		m.captain_ids[1-actor] = AoDCaptainData.pick(m.base_seed+7,id)
	m.emit_event("captain_pick",{"actor":actor,"captain_id":id})
	return {"ok":true}
