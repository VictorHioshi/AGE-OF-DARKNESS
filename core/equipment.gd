class_name AoDEquipment
## Two components per hero, acquired with round gold. Recipes are deterministic.
const COST := 2
const REFUND := 1
const MAX_COMPONENTS := 2
const PARTS := {
	"blade": {"name": "Hoja lunar", "desc": "+12 ATQ", "atk": 12},
	"plate": {"name": "Coraza umbría", "desc": "+12 armadura", "armor": 12},
	"gem": {"name": "Cristal astral", "desc": "+80 vida", "hp": 80},
}
const RECIPES := {
	"blade+blade": {"name": "Filo del Ocaso", "desc": "Crítico cada 4 básicos (150%)", "crit": 4},
	"blade+plate": {"name": "Juramento de Hierro", "desc": "+100 vida", "hp": 100},
	"blade+gem": {"name": "Cetro del Eclipse", "desc": "+5 maná por básico", "mana": 5},
	"plate+plate": {"name": "Bastión Nocturno", "desc": "+14 armadura", "armor": 14},
	"gem+plate": {"name": "Corazón de Obsidiana", "desc": "+120 vida", "hp": 120},
	"gem+gem": {"name": "Lágrima Astral", "desc": "+20 maná inicial", "start_mana": 20},
}
static func clean(items: Array) -> Array:
	var result: Array = []
	for id in items:
		if PARTS.has(str(id)) and result.size() < MAX_COMPONENTS:
			result.append(str(id))
	return result

static func recipe(items: Array) -> Dictionary:
	var keys := clean(items)
	keys.sort()
	return RECIPES.get("+".join(keys), {})

static func bonuses(items: Array) -> Dictionary:
	var result := {"atk": 0, "armor": 0, "hp": 0, "mana": 0, "start_mana": 0, "crit": 0}
	var sources: Array = []
	for id in clean(items):
		sources.append(PARTS[id])
	sources.append(recipe(items))
	for source in sources:
		for key in result:
			result[key] += int(source.get(key, 0))
	return result

static func describe(items: Array) -> String:
	var names: Array[String] = []
	for id in clean(items):
		names.append(PARTS[id]["name"])
	var combo := recipe(items)
	if not combo.is_empty():
		return "%s\n%s" % [combo["name"], combo["desc"]]
	return "Sin equipo" if names.is_empty() else "%s · %s" % [names[0], PARTS[items[0]]["desc"]]
