class_name AoDHeroData
## Catálogo de datos: clases, facciones y los doce héroes originales.
## Definiciones compartidas e inmutables; el estado individual vive en AoDUnit.

const CLASSES := {
	"guardian": {
		"nombre": "Guardián",
		"descripcion": "Escudo y contención. Aguanta delante y protege a los suyos.",
		"vida": 1000, "atq": 52, "armadura": 45, "alcance": 1, "intervalo": 24,
	},
	"duelista": {
		"nombre": "Duelista",
		"descripcion": "Acero rápido. Golpea primero y encadena cortes.",
		"vida": 720, "atq": 75, "armadura": 22, "alcance": 1, "intervalo": 16,
	},
	"tirador": {
		"nombre": "Tirador",
		"descripcion": "Daño a distancia. Necesita fila trasera y cobertura.",
		"vida": 520, "atq": 68, "armadura": 12, "alcance": 4, "intervalo": 18,
	},
	"mistico": {
		"nombre": "Místico",
		"descripcion": "Apoyo arcano. Cura, controla y castiga en área.",
		"vida": 560, "atq": 72, "armadura": 15, "alcance": 3, "intervalo": 22,
	},
}

const FACTIONS := {
	"abisal": {
		"nombre": "Abisales",
		"lema": "Máscaras quebradas y filos carmesí",
		"color": Color(0.70, 0.16, 0.24),
		"bono": "Recuperan vida al atacar con golpes básicos.",
		"niveles": [10, 22],
	},
	"celestial": {
		"nombre": "Celestiales",
		"lema": "Porcelana blanca, halos abiertos y oro mate",
		"color": Color(0.93, 0.90, 0.82),
		"bono": "Empiezan el combate con una barrera de porcelana.",
		"niveles": [12, 25],
	},
	"espectral": {
		"nombre": "Espectrales",
		"lema": "Tinta violeta, cintas de humo y metal azulado",
		"color": Color(0.48, 0.33, 0.66),
		"bono": "Empiezan el combate con maná acumulado.",
		"niveles": [25, 50],
	},
}

const CLASS_SYNERGY := {
	"guardian": {"nombre": "Guardianes", "niveles": [20, 40], "desc": "Ganan armadura."},
	"duelista": {"nombre": "Duelistas", "niveles": [15, 25], "desc": "Reducen su intervalo de ataque."},
	"tirador": {"nombre": "Tiradores", "niveles": [15, 30], "desc": "Ganan ATQ."},
	"mistico": {"nombre": "Místicos", "niveles": [5, 10], "desc": "Ganan maná adicional por básico acertado."},
}

const FACTION_THRESHOLDS := [2, 4]
const CLASS_THRESHOLDS := [2, 3]

## Héroes. `visual` alimenta la fábrica procedural de modelos; no afecta a las reglas.
const HEROES := {
	"yura": {
		"nombre": "Yura",
		"titulo": "Duelista del Eclipse",
		"faccion": "abisal",
		"clase": "duelista",
		"coste": 1,
		"habilidad": {"id": "luna_cercenada", "nombre": "Luna cercenada", "desc": "Inflige 180% del ATQ al objetivo y 80% a los demás enemigos a una casilla."},
		"visual": {"pelo": "coleta", "color_pelo": "#b3283c", "mechon": "#efe9f2", "color_piel": "#f0d6c4", "traje": "#1a1620", "acento": "#b3283c", "arma": "sable", "capa": true, "hombrera": true},
	},
	"iori": {
		"nombre": "Iori",
		"titulo": "Guardián de la Puerta de Ceniza",
		"faccion": "abisal",
		"clase": "guardian",
		"coste": 1,
		"habilidad": {"id": "puerta_ceniza", "nombre": "Puerta de ceniza", "desc": "Clava un escudo de torre y otorga a Iori y a los aliados a una casilla una barrera de 150% de su ATQ durante 4 segundos."},
		"visual": {"pelo": "corto", "color_pelo": "#4a4a55", "mechon": "", "color_piel": "#e6c3a8", "traje": "#232028", "acento": "#8d6b4a", "arma": "escudo", "capa": false, "hombrera": true},
	},
	"veyra": {
		"nombre": "Veyra",
		"titulo": "Tiradora del Hilo Carmesí",
		"faccion": "abisal",
		"clase": "tirador",
		"coste": 2,
		"habilidad": {"id": "hilo_sangre", "nombre": "Hilo de sangre", "desc": "Inflige 170% del ATQ y otro 80% al enemigo distinto más próximo a la víctima, si lo hay."},
		"visual": {"pelo": "largo", "color_pelo": "#1c1b22", "mechon": "#b3283c", "color_piel": "#e8cbb6", "traje": "#241a22", "acento": "#b3283c", "arma": "ballesta", "capa": true, "hombrera": false},
	},
	"kael": {
		"nombre": "Kael",
		"titulo": "Místico de la Campana del Vacío",
		"faccion": "abisal",
		"clase": "mistico",
		"coste": 3,
		"habilidad": {"id": "campana_vacio", "nombre": "Campana del vacío", "desc": "Hace estallar un sello bajo el objetivo: 150% del ATQ en radio 2 y cura a Kael por el 20% de la vida que quitó."},
		"visual": {"pelo": "capucha", "color_pelo": "#2a2438", "mechon": "", "color_piel": "#d9c0b0", "traje": "#1c1826", "acento": "#7a4fa0", "arma": "baculo", "capa": true, "hombrera": false},
	},
	"sena": {
		"nombre": "Sena",
		"titulo": "Mística de la Aurora",
		"faccion": "celestial",
		"clase": "mistico",
		"coste": 1,
		"habilidad": {"id": "aurora", "nombre": "Aurora", "desc": "Abre un abanico de cristal y cura un 200% del ATQ al aliado con menor porcentaje de vida, incluida ella misma."},
		"visual": {"pelo": "largo", "color_pelo": "#e8e4f0", "mechon": "", "color_piel": "#f4ddca", "traje": "#e9e2d4", "acento": "#c9a227", "arma": "abanico", "capa": false, "hombrera": false},
	},
	"ruen": {
		"nombre": "Ruen",
		"titulo": "Tirador de los Tres Luceros",
		"faccion": "celestial",
		"clase": "tirador",
		"coste": 2,
		"habilidad": {"id": "tres_luceros", "nombre": "Tres luceros", "desc": "Lanza flechas de luz a un máximo de tres enemigos por un 110% del ATQ a cada uno. Elige los más cercanos y nunca repite objetivo."},
		"visual": {"pelo": "corto", "color_pelo": "#d4a94a", "mechon": "", "color_piel": "#eccdb5", "traje": "#ded6c2", "acento": "#c9a227", "arma": "arco", "capa": false, "hombrera": false},
	},
	"airi": {
		"nombre": "Airi",
		"titulo": "Duelista del Alba",
		"faccion": "celestial",
		"clase": "duelista",
		"coste": 2,
		"habilidad": {"id": "corte_alba", "nombre": "Corte del alba", "desc": "Cruza sus espadas, inflige 160% del ATQ y gana una barrera de 100% del ATQ durante 3 segundos."},
		"visual": {"pelo": "coleta", "color_pelo": "#e0c070", "mechon": "", "color_piel": "#f0d6c4", "traje": "#e6ddc9", "acento": "#c9a227", "arma": "espadas", "capa": true, "hombrera": false},
	},
	"orien": {
		"nombre": "Orien",
		"titulo": "Guardián del Juicio Solar",
		"faccion": "celestial",
		"clase": "guardian",
		"coste": 3,
		"habilidad": {"id": "juicio_solar", "nombre": "Juicio solar", "desc": "Golpea el suelo con una maza, inflige 120% del ATQ a los enemigos adyacentes y los aturde 1 segundo."},
		"visual": {"pelo": "casco", "color_pelo": "#c9a227", "mechon": "", "color_piel": "#e2c1a4", "traje": "#cfc6ae", "acento": "#c9a227", "arma": "maza", "capa": false, "hombrera": true},
	},
	"nami": {
		"nombre": "Nami",
		"titulo": "Tiradora de la Aguja del Ocaso",
		"faccion": "espectral",
		"clase": "tirador",
		"coste": 1,
		"habilidad": {"id": "aguja_ocaso", "nombre": "Aguja del ocaso", "desc": "Lanza una daga por 140% del ATQ y reduce la armadura de la víctima en 12 durante 4 segundos, con mínimo de cero."},
		"visual": {"pelo": "corto", "color_pelo": "#7a4fa0", "mechon": "", "color_piel": "#e3c6b2", "traje": "#241f33", "acento": "#6f86b8", "arma": "daga", "capa": false, "hombrera": false},
	},
	"sair": {
		"nombre": "Sair",
		"titulo": "Guardián del Ancla del Umbral",
		"faccion": "espectral",
		"clase": "guardian",
		"coste": 2,
		"habilidad": {"id": "ancla_umbral", "nombre": "Ancla del umbral", "desc": "Hunde una lanza en el suelo: barrera de 240% del ATQ durante 4 segundos y reduce 15% el ATQ de los enemigos adyacentes durante 3 segundos."},
		"visual": {"pelo": "capucha", "color_pelo": "#3b4a6b", "mechon": "", "color_piel": "#d8bfae", "traje": "#1e2436", "acento": "#6f86b8", "arma": "lanza", "capa": true, "hombrera": true},
	},
	"rika": {
		"nombre": "Rika",
		"titulo": "Duelista de la Sombra Gemela",
		"faccion": "espectral",
		"clase": "duelista",
		"coste": 3,
		"habilidad": {"id": "sombra_gemela", "nombre": "Sombra gemela", "desc": "Ejecuta dos cortes de 120% del ATQ sobre la misma víctima. El segundo golpe se pierde si esta cae."},
		"visual": {"pelo": "largo", "color_pelo": "#6a3d8f", "mechon": "#c9b6e0", "color_piel": "#e6c8b4", "traje": "#221c30", "acento": "#8f6bc0", "arma": "dagas", "capa": false, "hombrera": false},
	},
	"eiden": {
		"nombre": "Eiden",
		"titulo": "Místico del Teatro de Tinta",
		"faccion": "espectral",
		"clase": "mistico",
		"coste": 3,
		"habilidad": {"id": "teatro_tinta", "nombre": "Teatro de tinta", "desc": "Abre un libro y crea una zona de radio 1: 80% del ATQ al abrirse y tras 1 y 2 segundos a quienes la ocupen."},
		"visual": {"pelo": "largo", "color_pelo": "#3a5a7a", "mechon": "", "color_piel": "#dcc0ac", "traje": "#1b2230", "acento": "#6f86b8", "arma": "libro", "capa": false, "hombrera": false},
	},
}


static func hero(id: String) -> Dictionary:
	if HEROES.has(id):
		return HEROES[id]
	_build_expansion()
	return _expansion.get(id, {})

static func is_new_hero(id: String) -> bool:
	return not HEROES.has(id) and not hero(id).is_empty()

static func model_id(id: String) -> String:
	return str(hero(id).get("modelo_base", id))

static func stats(id: String) -> Dictionary:
	return hero(id).get("stats", CLASSES.get(class_of(id), {}))

static func faction_data(id: String) -> Dictionary:
	if FACTIONS.has(id):
		return FACTIONS[id]
	_build_expansion()
	return _new_factions.get(id, {})

static func faction_ids(active: Dictionary = {}) -> Array:
	var ids := FACTIONS.keys()
	for key in active:
		if not ids.has(key):
			ids.append(key)
	return ids


static func class_of(hero_id: String) -> String:
	return str(hero(hero_id)["clase"])


static func faction_of(hero_id: String) -> String:
	return str(hero(hero_id)["faccion"])


static func cost_of(hero_id: String, expanded: bool = false) -> int:
	if expanded:
		_build_expansion()
		return int(_expansion_costs.get(hero_id, hero(hero_id).get("coste", 1)))
	return int(hero(hero_id)["coste"])


static func heroes_of_cost(cost: int, expanded: bool = false, faction_pool: Array = []) -> Array:
	var out: Array = []
	if expanded:
		_build_expansion()
		for id in _expansion_costs:
			if _expansion_costs[id] == cost and (faction_pool.is_empty() or faction_pool.has(faction_of(id))):
				out.append(id)
		out.sort()
		return out
	for id in HEROES:
		if int(HEROES[id]["coste"]) == cost:
			out.append(id)
	out.sort()
	return out


static func heroes_of_faction(faction: String) -> Array:
	var out: Array = []
	for id in HEROES:
		if str(HEROES[id]["faccion"]) == faction:
			out.append(id)
	out.sort()
	return out


## Valida el catálogo al cargar: referencias rotas, IDs duplicados y curvas de tienda.
## Devuelve una lista de errores (vacía si todo es correcto).
static func validate() -> Array:
	var errors: Array = []
	if HEROES.size() != 12:
		errors.append("Se esperaban 12 héroes, hay %d" % HEROES.size())
	for id in HEROES:
		var h: Dictionary = HEROES[id]
		if not CLASSES.has(str(h["clase"])):
			errors.append("Clase desconocida en %s" % id)
		if not FACTIONS.has(str(h["faccion"])):
			errors.append("Facción desconocida en %s" % id)
		if int(h["coste"]) < 1 or int(h["coste"]) > 3:
			errors.append("Coste fuera de rango en %s" % id)
		if not h.has("habilidad"):
			errors.append("Falta habilidad en %s" % id)
	for cost in [1, 2, 3]:
		if heroes_of_cost(cost).is_empty():
			errors.append("No hay héroes de coste %d" % cost)
	for level in SHOP_LEVELS:
		var odds: Array = AoDDefs.SHOP_ODDS[level]
		if odds.size() != 3 or odds[0] + odds[1] + odds[2] != 100:
			errors.append("Curva de tienda inválida en nivel %d" % level)
	return errors


const SHOP_LEVELS := [2, 3, 4, 5, 6, 7, 8]


## Catálogo de expansión separado de la rotación hasta completar combate y arte.
static var _roster: Array = []

static func expansion_roster() -> Array:
	if not _roster.is_empty():
		return _roster.duplicate(true)
	var file := FileAccess.open("res://data/roster_120.json", FileAccess.READ)
	if file == null:
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_roster = parsed.get("heroes", [])
		return _roster.duplicate(true)
	return []


static func expansion_hero(id: String) -> Dictionary:
	for entry in expansion_roster():
		if entry.get("id", "") == id:
			return entry.duplicate(true)
	return {}


static func expansion_faction(faction: String) -> Array:
	var result: Array = []
	for entry in expansion_roster():
		if entry.get("faccion", "") == faction:
			result.append(entry)
	return result

# The new heroes are a playable experimental catalogue, not final art.
# Presentation reuses a compatible articulated rig until each original GLB arrives.
const EXPANSION_FACTIONS := {
	"Abisales":["abisal","#b3283c","oscuridad","lifesteal",[10,22]],
	"Celestiales":["celestial","#f5d78a","luz","barrier",[12,25]],
	"Espectrales":["espectral","#9773d2","oscuridad","mana",[25,50]],
	"Dracónicos":["draconico","#db6539","fuego","attack",[12,24]],
	"Tecnomantes":["tecnomante","#60c9e1","trueno","mana_hit",[4,9]],
	"Primordiales":["primordial","#73c787","tierra","health",[10,22]],
	"Glaciales":["glacial","#7bddf6","hielo","armor",[15,32]],
	"Infernal":["infernal","#f04f42","fuego","attack",[15,28]],
	"Tempestarios":["tempestario","#b9d95d","viento","haste",[10,20]],
	"Oceánicos":["oceanico","#498ee8","agua","barrier",[10,24]],
	"Astrales":["astral","#d79dfa","luz","mana",[18,38]],
	"Sanguinarios":["sanguinario","#d1345e","fuego","lifesteal",[8,20]],
	"Cronomantes":["cronomante","#85c7b1","viento","haste",[12,24]],
	"Umbríos":["umbrio","#7454a6","oscuridad","attack",[10,21]],
	"Arcanos":["arcano","#dea5f4","trueno","mana_hit",[5,10]],
	"Luz Lunar":["luz_lunar","#a7c9f8","luz","moon_mana",[12,24]],
	"Destructores Solares":["solar","#ffad45","fuego","solar_fury",[8,16]]
}
const ROLE_RIGS := {
	"guardian":["iori","orien","sair"],"duelista":["yura","airi","rika"],
	"tirador":["veyra","ruen","nami"],"mistico":["kael","sena","eiden"]
}
const ROLE_SEQUENCE := ["guardian","tirador","duelista","mistico","duelista","guardian","tirador","mistico"]
const SKILL_NAMES := ["Bastión","Descarga","Corte","Santuario","Ruptura","Barrera","Convergencia","Despertar"]
const BONUS_LABELS := {
	"lifesteal":"Robo de vida %d/%d%%", "barrier":"Barrera inicial %d/%d%% de vida",
	"mana":"Maná inicial %d/%d", "attack":"ATQ +%d/%d%%", "mana_hit":"Maná por impacto +%d/%d",
	"moon_mana":"Maná inicial +%d/%d y barrera inicial", "solar_fury":"ATQ +%d/%d%% y maná por impacto",
	"health":"Vida +%d/%d%%", "armor":"Armadura +%d/%d", "haste":"Intervalo de ataque -%d/%d%%"
}
static var _expansion: Dictionary = {}
static var _expansion_costs: Dictionary = {}
static var _new_factions: Dictionary = {}

static func _build_expansion() -> void:
	if not _expansion_costs.is_empty():
		return
	var slots := {}
	var index := 0
	for entry in expansion_roster():
		var id := str(entry["id"])
		var raw_faction := str(entry["faccion"])
		var f: Array = EXPANSION_FACTIONS[raw_faction]
		var fac := str(f[0])
		var slot := int(slots.get(fac, 0))
		slots[fac] = slot + 1
		var cost := int(entry["coste_propuesto"])
		_expansion_costs[id] = cost
		if not FACTIONS.has(fac) and not _new_factions.has(fac):
			_new_factions[fac] = {"nombre":raw_faction, "color":Color(f[1]), "bono":str(BONUS_LABELS[f[3]]) % f[4], "niveles":f[4], "tipo":f[3]}
		if HEROES.has(id):
			index += 1
			continue
		var kind := (slot + EXPANSION_FACTIONS.keys().find(raw_faction)) % 8
		var role := str(ROLE_SEQUENCE[kind])
		var bases: Array = ROLE_RIGS[role]
		var base := str(bases[(index + slot) % bases.size()])
		var accent := Color(f[1]).lightened(.07 * float(slot % 3)).lerp(Color.WHITE, .05 * float(slot / 3))
		var visual: Dictionary = HEROES[base]["visual"].duplicate(true)
		visual["acento"] = accent.to_html()
		visual["traje"] = accent.darkened(.55).to_html()
		if fac == "luz_lunar":
			visual["traje"] = "#19294f"
			visual["color_pelo"] = "#ccdbff"
		elif fac == "solar":
			visual["traje"] = "#572723"
			visual["color_pelo"] = "#ffd179"
		var unit_stats: Dictionary = CLASSES[role].duplicate(true)
		var factor := 1.0 + .065 * (cost - 1)
		unit_stats["vida"] = roundi(float(unit_stats["vida"]) * factor)
		unit_stats["atq"] = roundi(float(unit_stats["atq"]) * factor)
		unit_stats["armadura"] = int(unit_stats["armadura"]) + 2 * (cost - 1)
		var strength := 105 + 12 * cost
		var skill_desc := ""
		match kind:
			0: skill_desc = "Inflige %d%% ATQ y obtiene una barrera de 120%% ATQ." % strength
			1: skill_desc = "Inflige %d%% ATQ y reduce 10 de armadura durante 3 s." % strength
			2: skill_desc = "Inflige %d%% ATQ al objetivo y 65%% a enemigos adyacentes." % strength
			3: skill_desc = "Cura %d%% ATQ al aliado más herido." % (strength + 35)
			4: skill_desc = "Inflige %d%% ATQ y aturde 1 s." % strength
			5: skill_desc = "Barrera de %d%% ATQ para sí y aliados adyacentes." % (strength + 15)
			6: skill_desc = "Inflige %d%% ATQ a hasta tres enemigos sin repetir." % (strength - 35)
			7: skill_desc = "Inflige %d%% ATQ en radio 2 y recupera 20%% de la vida quitada." % (strength - 20)
		_expansion[id] = {"nombre":entry["nombre"],"titulo":"%s · %s" % [raw_faction,str(entry["rango"]).capitalize()], "faccion":fac,"clase":role,"coste":cost,"rango":entry["rango"],"elemento":f[2],"modelo_base":base,"arte_provisional":true,"visual":visual,"stats":unit_stats,"habilidad":{"id":"expansion_%s" % id,"nombre":"%s de %s" % [SKILL_NAMES[kind],entry["nombre"]],"desc":skill_desc,"tipo":kind,"potencia":strength}}
		index += 1

static func expansion_ids_for_faction(faction: String) -> Array:
	_build_expansion()
	var ids := []
	for id in _expansion_costs:
		if faction_of(id) == faction:
			ids.append(id)
	ids.sort_custom(func(a,b): return cost_of(a,true) < cost_of(b,true) or (cost_of(a,true) == cost_of(b,true) and str(a) < str(b)))
	return ids
