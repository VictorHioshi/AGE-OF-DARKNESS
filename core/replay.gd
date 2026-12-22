class_name AoDReplay
## Reproducción determinista: misma versión de reglas, semilla y comandos deben
## generar los mismos eventos y el mismo estado final. La cámara, el sonido y
## las partículas quedan fuera de la comparación.

## Ejecuta un guion de partida: comandos y transiciones de fase explícitas.
## El guion ignora velocidades y cinemáticas porque no forman parte del dominio.
static func run_script(base_seed: int, mode: int, script: Array, preferred: Array = []) -> Dictionary:
	var m := AoDMatch.create_new(base_seed, mode,preferred)
	AoDPhases.start_match(m)
	var battle_events: Array = []
	var battle_results: Array = []
	for entry in script:
		match str(entry.get("type", "")):
			"cmd":
				var res := AoDCommands.apply(m, int(entry.get("actor", 0)), entry.get("cmd", {}))
				if not res["ok"]:
					return {"ok": false, "error": res["error"], "match": m}
			"lock":
				AoDPhases.lock_formation(m)
			"battle":
				var battle := AoDBattle.create_from_snapshot(m.battle_snapshot)
				var result := battle.run()
				battle_events.append(result["events"])
				battle_results.append(result)
			"resolve":
				if not battle_results.is_empty():
					AoDPhases.resolve_round(m, battle_results[-1])
			"next_round":
				AoDPhases.open_next_round(m)
			"setup_training":
				AoDPhases.setup_training_scenario(m, bool(entry.get("diagonal", false)))
			_:
				return {"ok": false, "error": "paso_desconocido:%s" % str(entry.get("type", "")), "match": m}
	return {
		"ok": true,
		"match": m,
		"battle_events": battle_events,
		"battle_results": battle_results,
		"state_hash": m.state_hash(),
		"events_json": JSON.stringify(battle_events),
	}


## Huella canónica de una lista de eventos (claves ordenadas).
static func events_fingerprint(events: Array) -> String:
	return JSON.stringify(events, "", true)
