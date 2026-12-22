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
# Original expansion relics: distinct role/price trade-offs, not extra recipes.
# Keep the classic catalogue at nine and use available() at the purchase boundary.
const EXPANSION_ITEMS := {
	"granite_aegis":{"name":"Égida de la cordillera","desc":"+22 armadura · +150 vida","armor":22,"hp":150,"rarity":"Legendario","cost":7,"icon":"plate","role":"Guardián"},
	"luminous_focus":{"name":"Foco de luz perenne","desc":"+7 maná/básico · +20 maná inicial · +65 vida","mana":7,"start_mana":20,"hp":65,"rarity":"Legendario","cost":7,"icon":"gem","role":"Místico"},
	"nova_bow":{"name":"Arco de supernova","desc":"+20 ATQ · crítico cada 4 golpes","atk":20,"crit":4,"rarity":"Legendario","cost":7,"icon":"blade","role":"Tirador"},
	"starforged_edge":{"name":"Filo de la estrella eterna","desc":"+24 ATQ · crítico cada 4 golpes · intervalo -10%","atk":24,"crit":4,"haste":10,"rarity":"Mítico","cost":9,"icon":"blade","role":"Duelista"},
	"sovereign_ward":{"name":"Muro del soberano","desc":"+32 armadura · +170 vida","armor":32,"hp":170,"rarity":"Mítico","cost":9,"icon":"plate","role":"Guardián"},
	"astral_chronicle":{"name":"Crónica del infinito","desc":"+6 maná/básico · +35 maná inicial · +100 vida","mana":6,"start_mana":35,"hp":100,"rarity":"Mítico","cost":9,"icon":"gem","role":"Apoyo"},
	"thorn_quiver": {"name": "Carcaj del Espino", "desc": "+12 ATQ · crítico cada 6 básicos", "atk": 12, "crit": 6, "rarity": "Raro", "cost": 3, "icon": "blade", "role": "Tirador"},
	"lunar_harness": {"name": "Manto de la Media Luna", "desc": "+16 armadura · +100 vida", "armor": 16, "hp": 100, "rarity": "Raro", "cost": 4, "icon": "plate", "role": "Guardián"},
	"violet_talisman": {"name": "Talismán del Velo", "desc": "+8 ATQ · +7 maná por básico", "atk": 8, "mana": 7, "rarity": "Épico", "cost": 4, "icon": "gem", "role": "Místico"},
	"dawn_lantern": {"name": "Farol del Alba", "desc": "+60 vida · +32 maná inicial", "hp": 60, "start_mana": 32, "rarity": "Épico", "cost": 4, "icon": "gem", "role": "Apoyo"},
	"scarlet_vow": {"name": "Juramento Carmesí", "desc": "+140 vida · 10% robo de vida", "hp": 140, "lifesteal": 10, "rarity": "Legendario", "cost": 5, "icon": "plate", "role": "Vanguardia"},
	"chronal_spur": {"name": "Espuela Cronal", "desc": "+12 ATQ · intervalo de ataque -12%", "atk": 12, "haste": 12, "rarity": "Legendario", "cost": 5, "icon": "blade", "role": "Duelista"},
	"seal_prism": {"name": "Prisma del Sello", "desc": "+110 vida · +14 maná inicial · +5 Pacto", "hp": 110, "start_mana": 14, "pact": 5, "rarity": "Legendario", "cost": 5, "icon": "gem", "role": "Portador del Pacto"},
}
const CLASSIC_ORDER := ["blade", "plate", "gem", "thunder", "abyss", "amulet", "infernal", "scythe", "eclipse"]
const EXPANSION_ORDER := ["thorn_quiver", "lunar_harness", "violet_talisman", "dawn_lantern", "scarlet_vow", "chronal_spur", "seal_prism","granite_aegis","luminous_focus","nova_bow","starforged_edge","sovereign_ward","astral_chronicle"]
const MAX_EQUIPMENT_HASTE := 20

const RECIPES := {
	"blade+blade": {"name": "Filo del Ocaso", "desc": "Crítico cada 4 básicos (150%)", "crit": 4},
	"blade+plate": {"name": "Juramento de Hierro", "desc": "+100 vida", "hp": 100},
	"blade+gem": {"name": "Cetro del Eclipse", "desc": "+5 maná por básico", "mana": 5},
	"plate+plate": {"name": "Bastión Nocturno", "desc": "+14 armadura", "armor": 14},
	"gem+plate": {"name": "Corazón de Obsidiana", "desc": "+120 vida", "hp": 120},
	"gem+gem": {"name": "Lágrima Astral", "desc": "+20 maná inicial", "start_mana": 20},
}
static func catalog(expanded: bool = false) -> Dictionary:
	var result := PARTS.duplicate(true)
	result.merge(RELICS.duplicate(true))
	if expanded:
		result.merge(EXPANSION_ITEMS.duplicate(true))
	return result

static func keys(expanded: bool = false) -> Array:
	var result := CLASSIC_ORDER.duplicate()
	if expanded:
		result.append_array(EXPANSION_ORDER)
	return result

static func available(id: String, expanded: bool = false) -> bool:
	return PARTS.has(id) or RELICS.has(id) or (expanded and EXPANSION_ITEMS.has(id))

static func item(id: String) -> Dictionary:
	return PARTS.get(id, RELICS.get(id, EXPANSION_ITEMS.get(id, {})))

static func icon(id: String) -> String:
	if EXPANSION_ITEMS.has(id):
		return str(EXPANSION_ITEMS[id]["icon"])
	if id in ["blade", "thunder", "scythe"]:
		return "blade"
	if id in ["plate", "infernal"]:
		return "plate"
	return "gem"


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
	var result := {"atk": 0, "armor": 0, "hp": 0, "mana": 0, "start_mana": 0, "crit": 0, "lifesteal": 0, "pact": 0, "haste": 0}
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
	result["haste"] = mini(result["haste"], MAX_EQUIPMENT_HASTE)
	return result

static func describe(items: Array) -> String:
	var names: Array[String] = []
	for id in clean(items):
		names.append("%s" % item(id)["name"])
	var combo := recipe(items)
	if not combo.is_empty():
		names.append("%s: %s" % [combo["name"],combo["desc"]])
	return "Sin equipo" if names.is_empty() else "\n".join(names)
