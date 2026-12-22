class_name AoDFusion
## Fusión de tres copias del mismo héroe y estrellas en una pieza de la
## estrella siguiente. Encadena fusiones hasta tres estrellas.
##
## Destino del resultado, en orden: portador del sello, pieza desplegada,
## menor índice de reserva. Los empates se resuelven por uid estable.
## El uid_counter es un Array de un entero que se pasa por referencia para
## poder simular compras sin consumir identificadores reales.

static func run(m: AoDMatch, player: AoDPlayerState, uid_counter: Array) -> Array:
	var merges: Array = []
	var guard := 0
	while guard < 64:
		guard += 1
		var trio := find_trio(player)
		if trio.is_empty():
			break
		merges.append(_merge(player, trio, uid_counter,AoDDefs.expanded(m.mode)))
	return merges


static func find_trio(player: AoDPlayerState) -> Array:
	var groups: Dictionary = {}
	for u in player.all_units():
		var key := "%s:%d" % [u.hero_id, u.star]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(u)
	var keys: Array = groups.keys()
	keys.sort()
	for key in keys:
		var group: Array = groups[key]
		if group.size() >= 3:
			group.sort_custom(func(a, b): return a.uid < b.uid)
			return group.slice(0, 3)
	return []


static func _merge(player: AoDPlayerState, trio: Array, uid_counter: Array, free_gear: bool = false) -> Dictionary:
	var hero_id: String = trio[0].hero_id
	var star: int = trio[0].star
	var copies := 0
	var bearer_uid := -1
	for u in trio:
		copies += u.copies
		if u.uid == player.seal_uid:
			bearer_uid = u.uid
	var dest := _destination(player, trio)
	var collected: Array = []
	for u in trio:
		collected.append_array(u.equipment)
		_remove_unit(player, u)

	var result := AoDUnit.new()
	result.uid = uid_counter[0]
	uid_counter[0] = int(uid_counter[0]) + 1
	result.hero_id = hero_id
	result.purchase_cost = trio[0].purchase_cost
	result.star = star + 1
	result.copies = copies
	result.equipment = collected.slice(0, AoDEquipment.MAX_COMPONENTS)
	if free_gear:
		player.armory.append_array(collected.slice(AoDEquipment.MAX_COMPONENTS))
	else:
		player.gold += AoDEquipment.refund(collected.slice(AoDEquipment.MAX_COMPONENTS))
	result.location = dest["location"]
	result.bench_index = dest["bench_index"]
	result.board_pos = dest["board_pos"]
	if result.location == AoDDefs.UnitLocation.BOARD:
		player.board[result.board_pos] = result
	else:
		player.bench[result.bench_index] = result
	if bearer_uid != -1:
		player.seal_uid = result.uid
	return {
		"hero_id": hero_id,
		"star": star + 1,
		"uid": result.uid,
		"location": result.location,
		"bench_index": result.bench_index,
		"board_pos": [result.board_pos.x, result.board_pos.y],
		"kept_seal": bearer_uid != -1,
	}


static func _destination(player: AoDPlayerState, trio: Array) -> Dictionary:
	# 1. Portador del sello.
	for u in trio:
		if u.uid == player.seal_uid:
			return {"location": AoDDefs.UnitLocation.BOARD, "bench_index": -1, "board_pos": u.board_pos}
	# 2. Pieza desplegada (menor uid).
	var deployed: Array = []
	for u in trio:
		if u.is_deployed():
			deployed.append(u)
	if not deployed.is_empty():
		deployed.sort_custom(func(a, b): return a.uid < b.uid)
		return {"location": AoDDefs.UnitLocation.BOARD, "bench_index": -1, "board_pos": deployed[0].board_pos}
	# 3. Menor índice de reserva.
	var best_index := 999
	for u in trio:
		if u.bench_index >= 0 and u.bench_index < best_index:
			best_index = u.bench_index
	return {"location": AoDDefs.UnitLocation.BENCH, "bench_index": best_index, "board_pos": Vector2i(-1, -1)}


static func _remove_unit(player: AoDPlayerState, unit: AoDUnit) -> void:
	if unit.location == AoDDefs.UnitLocation.BOARD:
		player.board.erase(unit.board_pos)
	elif unit.bench_index >= 0 and unit.bench_index < player.bench.size():
		player.bench[unit.bench_index] = null
