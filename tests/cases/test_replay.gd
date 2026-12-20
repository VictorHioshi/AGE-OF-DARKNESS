extends RefCounted
## Repetición y recuperación: misma semilla y comandos, velocidades distintas,
## guardado durante una pelea y durante la resolución, y reinicio limpio.

const Kit = preload("res://tests/cases/test_helpers.gd")

var suite_name := "Repetición y recuperación"


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []

	# --- Misma semilla y mismos comandos: mismos eventos y mismo estado final.
	var script := [
		{"type": "setup_training", "diagonal": false},
		{"type": "lock"},
		{"type": "battle"},
		{"type": "resolve"},
	]
	var r1 := AoDReplay.run_script(808, AoDDefs.Mode.TRAINING, script)
	var r2 := AoDReplay.run_script(808, AoDDefs.Mode.TRAINING, script)
	if r1["ok"] and r2["ok"] and r1["events_json"] == r2["events_json"] and r1["state_hash"] == r2["state_hash"]:
		passed += 1
	else:
		failed += 1
		messages.append("La repetición con la misma semilla no coincidió")

	# --- Velocidad normal frente a doble: el dominio no depende del reloj de render.
	var m := AoDMatch.create_new(808, AoDDefs.Mode.TRAINING)
	AoDPhases.setup_training_scenario(m, false)
	AoDPhases.lock_formation(m)
	var full := AoDBattle.create_from_snapshot(m.battle_snapshot)
	var full_result := full.run()
	var batched := AoDBattle.create_from_snapshot(m.battle_snapshot)
	var batch_sizes := [1, 7, 3, 13]
	var index := 0
	while not batched.finished and batched.step < AoDDefs.MAX_COMBAT_STEPS:
		var n: int = batch_sizes[index % batch_sizes.size()]
		index += 1
		for i in n:
			if batched.finished:
				break
			batched.step_once()
	if batched.winner == full_result["winner"] and batched.step == full_result["steps"] and JSON.stringify(batched.events, "", true) == JSON.stringify(full_result["events"], "", true):
		passed += 1
	else:
		failed += 1
		messages.append("El resultado cambió con el tamaño de lote de pasos")

	# --- Cerrar y reanudar durante una pelea: se reconstruye desde el bloqueo.
	var partial := AoDBattle.create_from_snapshot(m.battle_snapshot)
	for i in 100:
		partial.step_once()
	var saved := JSON.stringify(m.to_dict())
	var loaded := AoDMatch.from_dict(JSON.parse_string(saved))
	var resumed := AoDBattle.create_from_snapshot(loaded.battle_snapshot).run()
	if resumed["winner"] == full_result["winner"] and resumed["steps"] == full_result["steps"]:
		passed += 1
	else:
		failed += 1
		messages.append("La pelea reanudada no coincidió con la completa")

	# --- Reanudar durante una resolución no duplica el pago.
	var match_r := AoDMatch.create_new(5, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match_r)
	match_r.round_number = 3
	var res := {"winner": 0, "survivors": [2, 0]}
	AoDPhases.resolve_round(match_r, res)
	var hp_after: int = match_r.players[1].hp
	var saved_r := JSON.stringify(match_r.to_dict())
	var loaded_r := AoDMatch.from_dict(JSON.parse_string(saved_r))
	var again := AoDPhases.resolve_round(loaded_r, res)
	if not bool(again["applied"]) and loaded_r.players[1].hp == hp_after:
		passed += 1
	else:
		failed += 1
		messages.append("La resolución se duplicó tras reanudar")

	# --- Reiniciar limpia estado, temporizadores y conexiones.
	var fresh := AoDMatch.create_new(5, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(fresh)
	var p0: AoDPlayerState = fresh.players[0]
	var clean: bool = fresh.round_number == 1 and not fresh.match_over and fresh.winner == -1 \
		and p0.hp == AoDDefs.START_HP and p0.gold == AoDDefs.START_GOLD \
		and p0.level == AoDDefs.START_LEVEL and fresh.command_log.is_empty()
	if clean:
		passed += 1
	else:
		failed += 1
		messages.append("Una partida nueva no arrancó limpia")

	# --- El registro acepta comandos y rechaza repeticiones sin mutar.
	var match_c := AoDMatch.create_new(11, AoDDefs.Mode.NORMAL)
	AoDPhases.start_match(match_c)
	var cmd := {"id": match_c.new_command_id(), "round": 1, "type": "lock"}
	var first := AoDCommands.apply(match_c, 0, cmd)
	var second := AoDCommands.apply(match_c, 0, cmd)
	if first["ok"] and not second["ok"] and second.get("error", "") == "comando_duplicado":
		passed += 1
	else:
		failed += 1
		messages.append("Un comando duplicado no fue rechazado")

	return {"passed": passed, "failed": failed, "messages": messages}
