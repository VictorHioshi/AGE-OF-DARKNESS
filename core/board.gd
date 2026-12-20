class_name AoDBoard
## Reglas puras del tablero 8x8: filas por bando, ocupación y reserva.

static func is_valid_deploy(side: int, pos: Vector2i) -> bool:
	return AoDDefs.in_board(pos) and AoDDefs.row_for_side(side, pos.y)


static func is_free(board: Dictionary, pos: Vector2i) -> bool:
	return not board.has(pos)


static func first_free_bench(bench: Array) -> int:
	for i in bench.size():
		if bench[i] == null:
			return i
	return -1


static func bench_count(bench: Array) -> int:
	var n := 0
	for u in bench:
		if u != null:
			n += 1
	return n


static func units_on_board(player: AoDPlayerState) -> Array:
	return player.deployed_units()
