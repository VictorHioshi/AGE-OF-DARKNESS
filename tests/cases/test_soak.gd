extends RefCounted
## Prueba prolongada: 100 partidas completas entre bots con semillas registradas.
## Comprueba que todas terminan, que ninguna casilla contiene dos unidades, que
## el oro nunca es negativo y que cada ronda se liquida una sola vez.

const Kit = preload("res://tests/cases/test_helpers.gd")

var suite_name := "Prueba prolongada (100 partidas)"
var games := 100


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []
	var completed := 0
	var total_rounds := 0
	var first_failure_seed := -1

	for i in games:
		var seed_value := 1000 + i * 17
		var m := AoDMatch.create_new(seed_value, AoDDefs.Mode.NORMAL)
		AoDPhases.start_match(m)
		var bot0 := AoDBot.new(seed_value * 7 + 1, AoDDefs.Side.PLAYER)
		var bot1 := AoDBot.new(seed_value * 13 + 5, AoDDefs.Side.ENEMY)
		var guard := 0
		var ok := true
		while not m.match_over and guard < 40:
			guard += 1
			bot0.act(m)
			bot1.act(m)
			if not _check_invariants(m, seed_value, messages):
				ok = false
				break
			AoDPhases.lock_formation(m)
			var battle := AoDBattle.create_from_snapshot(m.battle_snapshot)
			var result := battle.run()
			AoDPhases.resolve_round(m, result)
			if not m.resolution_applied:
				ok = false
				messages.append("Semilla %d: la ronda %d no se liquidó" % [seed_value, m.round_number])
				break
			if m.match_over:
				break
			AoDPhases.open_next_round(m)
			if m.resolution_applied:
				ok = false
				messages.append("Semilla %d: la resolución no se reinició al abrir ronda" % seed_value)
				break
		if ok and m.match_over:
			completed += 1
			total_rounds += m.round_number
		else:
			if first_failure_seed == -1:
				first_failure_seed = seed_value
			failed += 1
			if messages.size() < 12:
				messages.append("La partida con semilla %d no terminó correctamente" % seed_value)

	if completed == games:
		passed += 1
	else:
		failed += 1
		messages.append("Terminaron %d de %d partidas" % [completed, games])

	# Ninguna casilla con dos unidades y oro nunca negativo se comprueban dentro
	# del bucle; aquí se resume el resultado.
	if failed == 0:
		passed += 1
		print("      Soak: %d partidas, %.1f rondas de media, semilla base 1000." % [completed, float(total_rounds) / float(maxi(1, completed))])
	if first_failure_seed != -1:
		print("      Primera semilla que falló (para regresión): %d" % first_failure_seed)

	return {"passed": passed, "failed": failed, "messages": messages}


func _check_invariants(m: AoDMatch, seed_value: int, messages: Array) -> bool:
	var ok := true
	for side in 2:
		var p: AoDPlayerState = m.players[side]
		if p.gold < 0:
			ok = false
			messages.append("Semilla %d: oro negativo (%d) en el bando %d" % [seed_value, p.gold, side])
		var seen: Dictionary = {}
		for u in p.deployed_units():
			if seen.has(u.board_pos):
				ok = false
				messages.append("Semilla %d: dos unidades en %s" % [seed_value, str(u.board_pos)])
			seen[u.board_pos] = true
	return ok
