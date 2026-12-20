class_name AoDNavigation
## Navegación por búsqueda en anchura en cuatro direcciones.
## Una casilla de distancia equivale a un paso ortogonal.

## Distancias desde el origen a toda casilla libre alcanzable (incluida el origen).
static func reachable_tiles(start: Vector2i, occupied: Dictionary) -> Dictionary:
	var dist := {start: 0}
	var queue: Array = [start]
	var head := 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for n in AoDDefs.neighbors(cur):
			if not AoDDefs.in_board(n):
				continue
			if occupied.has(n):
				continue
			if dist.has(n):
				continue
			dist[n] = int(dist[cur]) + 1
			queue.append(n)
	return dist


## Pasos mínimos para entrar en alcance de un enemigo, o -1 si no es alcanzable.
static func steps_to_range(dist: Dictionary, target_pos: Vector2i, range: int) -> int:
	var best := -1
	for t in dist:
		if AoDDefs.manhattan(t, target_pos) <= range:
			var d := int(dist[t])
			if best == -1 or d < best:
				best = d
	return best


## Primer paso del camino más corto hacia una casilla libre desde la que se
## pueda atacar al objetivo. Vecinos en orden fijo para que el resultado sea
## determinista. Devuelve Vector2i(-1,-1) si no hay camino.
static func next_step_toward(unit: AoDBattleUnit, target_pos: Vector2i, occupied: Dictionary) -> Vector2i:
	if AoDDefs.manhattan(unit.pos, target_pos) <= unit.range:
		return Vector2i(-1, -1)
	var dist := {unit.pos: 0}
	var parent := {}
	var queue: Array = [unit.pos]
	var head := 0
	var goal = null
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		if AoDDefs.manhattan(cur, target_pos) <= unit.range:
			goal = cur
			break
		for n in AoDDefs.neighbors(cur):
			if not AoDDefs.in_board(n):
				continue
			if occupied.has(n):
				continue
			if dist.has(n):
				continue
			dist[n] = int(dist[cur]) + 1
			parent[n] = cur
			queue.append(n)
	if goal == null:
		return Vector2i(-1, -1)
	# Reconstruir el camino desde el objetivo hasta el primer paso.
	var cur: Vector2i = goal
	while parent.has(cur) and parent[cur] != unit.pos:
		cur = parent[cur]
	if parent.has(cur):
		return cur
	return Vector2i(-1, -1)


## Elige al enemigo alcanzable que requiera menos pasos para entrar en rango;
## luego menor porcentaje de vida y finalmente menor uid.
static func choose_target(unit: AoDBattleUnit, enemies: Array, occupied: Dictionary) -> AoDBattleUnit:
	var dist := reachable_tiles(unit.pos, occupied)
	var best: AoDBattleUnit = null
	var best_steps := 0
	for e in enemies:
		var steps := steps_to_range(dist, e.pos, unit.range)
		if steps == -1:
			continue
		if best == null:
			best = e
			best_steps = steps
			continue
		if steps < best_steps:
			best = e
			best_steps = steps
		elif steps == best_steps:
			var e_pct: float = e.hp_pct()
			var b_pct: float = best.hp_pct()
			if e_pct < b_pct or (e_pct == b_pct and e.uid < best.uid):
				best = e
				best_steps = steps
	return best


## Comprueba si un objetivo concreto sigue siendo alcanzable.
static func can_reach(unit: AoDBattleUnit, target: AoDBattleUnit, occupied: Dictionary) -> bool:
	var dist := reachable_tiles(unit.pos, occupied)
	return steps_to_range(dist, target.pos, unit.range) != -1
