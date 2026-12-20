class_name AoDEquipment
## A shop purchase equips one slot on an owned hero. The first compatible
## component pair creates a single recipe bonus; a third slot never stacks recipes.
const COST := 2
const REFUND := 1
const MAX_COMPONENTS := 3
const PARTS := {
	"blade": {"name": "Hoja lunar", "desc": "+12 ATQ", "atk": 12, "rarity": "Común", "cost": 2},
	"plate": {"name": "Coraza umbría", "desc": "+12 armadura", "armor": 12, "rarity": "Común", "cost": 2},
	"gem": {"name": "Cristal astral", "desc": "+80 vida", "hp": 80, "rarity": "Común", "cost": 2},
}
const RELICS := {
	"thunder": {"name": "Filo del Trueno", "desc": "+18 ATQ · crítico 5º golpe", "atk": 18, "crit": 5, "rarity": "Raro", "cost": 4},
	"abyss": {"name": "Cristal Abisal", "desc": "+100 vida · +5 maná/básico", "hp": 100, "mana": 5, "rarity": "Raro", "cost": 4},
	"infernal": {"name": "Coraza Infernal", "desc": "+24 armadura · +60 vida", "armor": 24, "hp": 60, "rarity": "Épico", "cost": 5},
	"amulet": {"name": "Amuleto Celestial", "desc": "+20 maná inicial · 8% robo de vida", "start_mana": 20, "lifesteal": 8, "rarity": "Raro", "cost": 3},
	"scythe": {"name": "Guadaña Espectral", "desc": "+20 ATQ · 12% robo de vida", "atk": 20, "lifesteal": 12, "rarity": "Legendario", "cost": 5},
	"eclipse": {"name": "Corazón del Eclipse", "desc": "+120 PV · +30 maná · +8 Pacto", "hp": 120, "start_mana": 30, "pact": 8, "rarity": "Mítico", "cost": 8},
}
const RECIPES := {
	"blade+blade": {"name": "Filo del Ocaso", "desc": "Crítico cada 4 básicos (150%)", "crit": 4},
	"blade+plate": {"name": "Juramento de Hierro", "desc": "+100 vida", "hp": 100},
	"blade+gem": {"name": "Cetro del Eclipse", "desc": "+5 maná por básico", "mana": 5},
	"plate+plate": {"name": "Bastión Nocturno", "desc": "+14 armadura", "armor": 14},
	"gem+plate": {"name": "Corazón de Obsidiana", "desc": "+120 vida", "hp": 120},
	"gem+gem": {"name": "Lágrima Astral", "desc": "+20 maná inicial", "start_mana": 20},
}
static func catalog() -> Dictionary:
	var result := PARTS.duplicate()
	result.merge(RELICS)
	return result

static func item(id: String) -> Dictionary:
	return PARTS.get(id, RELICS.get(id, {}))

static func price(id: String) -> int:
	return int(item(id).get("cost", 0))

static func refund(items: Array) -> int:
	var total := 0
	for id in items:
		total += int(price(str(id)) / 2)
	return total

static func clean(items: Array) -> Array:
	var result: Array = []
	for id in items:
		if price(str(id)) > 0 and result.size() < MAX_COMPONENTS:
			result.append(str(id))
	return result

static func recipe(items: Array) -> Dictionary:
	var components: Array = []
	for id in clean(items):
		if PARTS.has(id):
			components.append(id)
	if components.size() < 2:
		return {}
	var keys := components.slice(0, 2)
	keys.sort()
	return RECIPES.get("+".join(keys), {})

static func bonuses(items: Array) -> Dictionary:
	var result := {"atk": 0, "armor": 0, "hp": 0, "mana": 0, "start_mana": 0, "crit": 0, "lifesteal": 0, "pact": 0}
	var sources: Array = []
	for id in clean(items):
		sources.append(item(id))
	sources.append(recipe(items))
	for source in sources:
		for key in result:
			var value := int(source.get(key, 0))
			if key == "crit":
				if value > 0 and (result[key] == 0 or value < result[key]):
					result[key] = value
			else:
				result[key] += value
	result["lifesteal"] = mini(result["lifesteal"], 25)
	result["pact"] = mini(result["pact"], 12)
	return result

static func describe(items: Array) -> String:
	var names: Array[String] = []
	for id in clean(items):
		names.append("%s" % item(id)["name"])
	var combo := recipe(items)
	if not combo.is_empty():
		names.append("%s: %s" % [combo["name"],combo["desc"]])
	return "Sin equipo" if names.is_empty() else "\n".join(names)
