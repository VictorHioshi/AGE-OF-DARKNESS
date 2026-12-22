class_name AoDCardData
## Original stage draft rewards. Runtime reward executors live in AoDCardSystem.
## Rarity chances are stage-specific and separate from the shop's hero prices.
const RARITIES := ["Raro", "Épico", "Inmortal", "EX"]
const COLORS := {"Raro":"#75bafa", "Épico":"#c79afa", "Inmortal":"#ffc26b", "EX":"#ff7896"}
const CHANCES := [
	[76, 24, 0, 0], [56, 33, 10, 1], [40, 37, 18, 5],
	[27, 35, 27, 11], [18, 33, 33, 16], [12, 33, 35, 20],
]
# Hero grants are sampled from the match's active factions and displayed before selection.
# No permanent team-wide multipliers are stacked; late rewards are capped and tangible.
const CARDS := {
	"rare_coins": {"rarity":"Raro","title":"Reserva del viajero","kind":"gold","gold":4},
	"rare_exp": {"rarity":"Raro","title":"Lección de la aurora","kind":"xp","xp":4},
	"rare_heal": {"rarity":"Raro","title":"Agua de luna","kind":"heal","hp":8,"fallback":2},
	"rare_hero": {"rarity":"Raro","title":"Aliado del sendero","kind":"hero","cost":2,"stars":1},
	"rare_equip": {"rarity":"Raro","title":"Taller de campaña","kind":"equip","items":["blade","gem","plate"],"fallback":2},
	"rare_trade": {"rarity":"Raro","title":"Mercader nocturno","kind":"shop","gold":2},
	"rare_bundle": {"rarity":"Raro","title":"Bitácora del explorador","kind":"bundle","gold":2,"xp":2},
	"epic_coins": {"rarity":"Épico","title":"Pacto de ámbar","kind":"gold","gold":7},
	"epic_exp": {"rarity":"Épico","title":"Mapa de constelaciones","kind":"xp","xp":8},
	"epic_heal": {"rarity":"Épico","title":"Fuente de los vigías","kind":"heal","hp":14,"fallback":4},
	"epic_hero": {"rarity":"Épico","title":"Camarada del eclipse","kind":"hero","cost":3,"stars":1},
	"epic_equip": {"rarity":"Épico","title":"Yunque de medianoche","kind":"equip","items":["thunder","abyss","amulet"],"fallback":4},
	"epic_upgrade": {"rarity":"Épico","title":"Mano del forjador","kind":"upgrade","items":["thunder","abyss","infernal"],"fallback":3},
	"epic_bundle": {"rarity":"Épico","title":"Contrato estelar","kind":"bundle","gold":4,"xp":4},
	"immortal_coins": {"rarity":"Inmortal","title":"Tesoro de la fortaleza","kind":"gold","gold":10},
	"immortal_exp": {"rarity":"Inmortal","title":"Crónica del firmamento","kind":"xp","xp":12},
	"immortal_heal": {"rarity":"Inmortal","title":"Alba renacida","kind":"heal","hp":20,"fallback":6},
	"immortal_hero": {"rarity":"Inmortal","title":"Llamado del guardián","kind":"hero","cost":5,"stars":1},
	"immortal_pair": {"rarity":"Inmortal","title":"Juramento del veterano","kind":"hero","cost":2,"stars":2},
	"immortal_equip": {"rarity":"Inmortal","title":"Forja del cometa","kind":"equip","items":["infernal","scythe","abyss"],"fallback":5},
	"immortal_bundle": {"rarity":"Inmortal","title":"Ruta de los astros","kind":"bundle","gold":6,"xp":6},
	"ex_coins": {"rarity":"EX","title":"Legado del reino lunar","kind":"gold","gold":14},
	"ex_exp": {"rarity":"EX","title":"Atlas de las edades","kind":"bundle","gold":4,"xp":12},
	"ex_heal": {"rarity":"EX","title":"Luz del último amanecer","kind":"heal","hp":26,"fallback":8,"gold":3},
	"ex_hero": {"rarity":"EX","title":"Campeón del horizonte","kind":"hero","cost":3,"stars":2},
	"ex_equip": {"rarity":"EX","title":"Fragmento del trono astral","kind":"equip","items":["eclipse"],"fallback":8},
	"ex_trade": {"rarity":"EX","title":"Alianza del gran mercader","kind":"shop","gold":10},
}

static func odds(stage: int) -> Array:
	return CHANCES[clampi(stage - 1, 0, CHANCES.size() - 1)].duplicate()

static func roll_rarity(rng: RandomNumberGenerator, stage: int) -> String:
	var value := rng.randi_range(1, 100)
	var total := 0
	var weights := odds(stage)
	for i in RARITIES.size():
		total += int(weights[i])
		if value <= total:
			return RARITIES[i]
	return RARITIES.back()

static func pool(rarity: String, excluded: Array = []) -> Array:
	var result := []
	for id in CARDS:
		if str(CARDS[id]["rarity"]) == rarity and id not in excluded:
			result.append(id)
	result.sort()
	return result

static func rarity_color(rarity: String) -> Color:
	return Color(str(COLORS.get(rarity, "#bfc9df")))

static func description(offer: Dictionary) -> String:
	var gold := int(offer.get("gold", 0))
	var xp := int(offer.get("xp", 0))
	var fallback := int(offer.get("fallback", 0))
	match str(offer["kind"]):
		"gold": return "+%d oro." % gold
		"xp": return "+%d EXP. La EXP sobrante al nivel máximo se cambia por oro." % xp
		"heal":
			var base := "Recupera hasta %d PV de comandante (máximo 100)." % int(offer["hp"])
			if gold > 0: base += " +%d oro." % gold
			return base + " Con vida completa: +%d oro." % fallback
		"hero":
			var title := str(AoDHeroData.hero(str(offer.get("hero_id", ""))).get("nombre","Héroe"))
			return "%s · %s. Si no cabe ni fusiona, +%d oro." % [title, "★★" if int(offer["stars"]) == 2 else "★", fallback]
		"equip":
			return "%s. Equipa al primer héroe con hueco; si no, +%d oro." % [str(AoDEquipment.item(str(offer.get("item_id",""))).get("name","Equipo")), fallback]
		"upgrade":
			return "Mejora un componente básico de tu ejército; si no hay, entrega %s en un hueco libre. Sin espacio, +%d oro." % [str(AoDEquipment.item(str(offer.get("item_id",""))).get("name","una reliquia")),fallback]
		"shop": return "+%d oro y una renovación de tienda gratis." % gold
		"bundle": return "+%d oro y +%d EXP. La EXP sobrante al nivel máximo se cambia por oro." % [gold,xp]
	return ""
