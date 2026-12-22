class_name AoDSynergy
## Cálculo de sinergias por identidades desplegadas.
## Cuenta héroes distintos: las copias adicionales reciben la bonificación,
## pero no aumentan el contador.

static func compute(deployed: Array) -> Dictionary:
	var faction_ids: Dictionary = {}
	var class_ids: Dictionary = {}
	for u in deployed:
		var fac := AoDHeroData.faction_of(u.hero_id)
		var cls := AoDHeroData.class_of(u.hero_id)
		if not faction_ids.has(fac):
			faction_ids[fac] = {}
		faction_ids[fac][u.hero_id] = true
		if not class_ids.has(cls):
			class_ids[cls] = {}
		class_ids[cls][u.hero_id] = true

	var factions: Dictionary = {}
	for fac in AoDHeroData.faction_ids(faction_ids):
		var count: int = 0
		if faction_ids.has(fac):
			count = faction_ids[fac].size()
		factions[fac] = {"count": count, "tier": tier_for(count, AoDHeroData.FACTION_THRESHOLDS)}
	var classes: Dictionary = {}
	for cls in AoDHeroData.CLASSES:
		var count: int = 0
		if class_ids.has(cls):
			count = class_ids[cls].size()
		classes[cls] = {"count": count, "tier": tier_for(count, AoDHeroData.CLASS_THRESHOLDS)}
	return {"factions": factions, "classes": classes}


static func tier_for(count: int, thresholds: Array) -> int:
	var tier := 0
	for i in thresholds.size():
		if count >= int(thresholds[i]):
			tier = i + 1
	return tier


## Texto de ayuda para la interfaz: valor actual y siguiente umbral.
static func describe(key: String, count: int, thresholds: Array) -> String:
	var tier := tier_for(count, thresholds)
	if tier >= thresholds.size():
		return "Nivel máximo (%d)" % count
	var next: int = int(thresholds[tier])
	return "%d / %d para el siguiente nivel" % [count, next]
