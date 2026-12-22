extends RefCounted
## Pruebas del catálogo de datos y de las constantes de reglas.

var suite_name := "Datos y catálogo"


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []

	var errors: Array = AoDHeroData.validate()
	if errors.is_empty():
		passed += 1
	else:
		failed += 1
		messages.append("Validación del catálogo: %s" % str(errors))

	if AoDDefs.round_half_up(187.5) == 188 and AoDDefs.round_half_up(1152.0) == 1152:
		passed += 1
	else:
		failed += 1
		messages.append("Redondeo mitad hacia arriba incorrecto")

	if AoDDefs.manhattan(Vector2i(0, 0), Vector2i(3, 4)) == 7:
		passed += 1
	else:
		failed += 1
		messages.append("Distancia Manhattan incorrecta")

	if AoDHeroData.heroes_of_cost(1).size() == 4 and AoDHeroData.heroes_of_cost(2).size() == 4 and AoDHeroData.heroes_of_cost(3).size() == 4:
		passed += 1
	else:
		failed += 1
		messages.append("La distribución de costes 4/4/4 no se cumple")

	if AoDHeroData.heroes_of_faction("abisal").size() == 4 and AoDHeroData.heroes_of_faction("celestial").size() == 4 and AoDHeroData.heroes_of_faction("espectral").size() == 4:
		passed += 1
	else:
		failed += 1
		messages.append("La distribución de facciones 4/4/4 no se cumple")

	var roster := AoDHeroData.expansion_roster()
	var ids := {}
	var factions := {}
	var valid := roster.size() == 120
	var expected := {"comun": 1, "raro": 2, "epico": 2, "legendario": 2, "inmortal": 1}
	var costs := {"comun": 1, "raro": 2, "epico": 3, "legendario": 4, "inmortal": 5}
	for entry in roster:
		var id := str(entry.get("id", ""))
		var faction := str(entry.get("faccion", ""))
		var rank := str(entry.get("rango", ""))
		if id.is_empty() or ids.has(id) or faction.is_empty() or not costs.has(rank) or int(entry.get("coste_propuesto", 0)) != int(costs.get(rank, -1)):
			valid = false
		ids[id] = true
		if not factions.has(faction):
			factions[faction] = {}
		factions[faction][rank] = int(factions[faction].get(rank, 0)) + 1
	if factions.size() != 15:
		valid = false
	for faction in factions:
		if factions[faction] != expected:
			valid = false
	if valid:
		passed += 1
	else:
		failed += 1
		messages.append("Catálogo de expansión inválido: IDs, facciones, rarezas o costes")

	return {"passed": passed, "failed": failed, "messages": messages}
