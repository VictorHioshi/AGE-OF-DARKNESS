class_name AoDAbilities
## Las doce habilidades originales. Los efectos secundarios usan el radio o la
## selección descritos en cada ficha; una casilla de distancia es un paso ortogonal.

static func execute(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, action_key: String) -> void:
	match unit.ability_id:
		"luna_cercenada": luna_cercenada(battle, unit, target, action_key)
		"puerta_ceniza": puerta_ceniza(battle, unit, target, action_key)
		"hilo_sangre": hilo_sangre(battle, unit, target, action_key)
		"campana_vacio": campana_vacio(battle, unit, target, action_key)
		"aurora": aurora(battle, unit, target, action_key)
		"tres_luceros": tres_luceros(battle, unit, target, action_key)
		"corte_alba": corte_alba(battle, unit, target, action_key)
		"juicio_solar": juicio_solar(battle, unit, target, action_key)
		"aguja_ocaso": aguja_ocaso(battle, unit, target, action_key)
		"ancla_umbral": ancla_umbral(battle, unit, target, action_key)
		"sombra_gemela": sombra_gemela(battle, unit, target, action_key)
		"teatro_tinta": teatro_tinta(battle, unit, target, action_key)
		_:
			if AoDHeroData.is_new_hero(unit.hero_id):
				expansion_skill(battle,unit,target,action_key)
			else:
				push_warning("Habilidad desconocida: %s" % unit.ability_id)


## Yura: 180% al objetivo y 80% a los demás enemigos a una casilla de este.
static func luna_cercenada(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, action_key: String) -> void:
	var atk := unit.effective_atk()
	battle.apply_damage(unit, target, AoDDefs.pct(atk, 180), action_key, "ability")
	for e in battle.living_enemies(unit.side):
		if e.uid == target.uid:
			continue
		if AoDDefs.manhattan(e.pos, target.pos) <= 1:
			battle.apply_damage(unit, e, AoDDefs.pct(atk, 80), action_key, "ability")


## Iori: barrera de 150% del ATQ durante 4 s para él y sus aliados a una casilla.
static func puerta_ceniza(battle: AoDBattle, unit: AoDBattleUnit, _target: AoDBattleUnit, _action_key: String) -> void:
	var amount := AoDDefs.pct(unit.effective_atk(), 150)
	battle.add_barrier(unit, amount, 4 * AoDDefs.STEPS_PER_SECOND, unit.uid, "ceniza")
	for a in battle.living_allies(unit.side):
		if a.uid == unit.uid:
			continue
		if AoDDefs.manhattan(a.pos, unit.pos) <= 1:
			battle.add_barrier(a, amount, 4 * AoDDefs.STEPS_PER_SECOND, unit.uid, "ceniza")


## Veyra: 170% al objetivo y 80% al enemigo distinto más próximo a la víctima.
static func hilo_sangre(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, action_key: String) -> void:
	var atk := unit.effective_atk()
	battle.apply_damage(unit, target, AoDDefs.pct(atk, 170), action_key, "ability")
	var best: AoDBattleUnit = null
	var best_d := 999999
	for e in battle.living_enemies(unit.side):
		if e.uid == target.uid:
			continue
		var d := AoDDefs.manhattan(e.pos, target.pos)
		if best == null or d < best_d or (d == best_d and e.uid < best.uid):
			best = e
			best_d = d
	if best != null:
		battle.apply_damage(unit, best, AoDDefs.pct(atk, 80), action_key, "ability")


## Kael: 150% en radio 2 desde el objetivo y se cura el 20% de la vida quitada.
static func campana_vacio(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, action_key: String) -> void:
	var atk := unit.effective_atk()
	var removed := 0
	for e in battle.living_enemies(unit.side):
		if AoDDefs.manhattan(e.pos, target.pos) <= 2:
			removed += battle.apply_damage(unit, e, AoDDefs.pct(atk, 150), action_key, "ability")
	if removed > 0:
		battle.heal(unit, int(removed * 20 / 100))


## Sena: cura 200% del ATQ al aliado con menor porcentaje de vida.
static func aurora(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, _action_key: String) -> void:
	battle.heal(target, AoDDefs.pct(unit.effective_atk(), 200), unit)


## Ruen: hasta tres enemigos más cercanos, 110% a cada uno, sin repetir.
static func tres_luceros(battle: AoDBattle, unit: AoDBattleUnit, _target: AoDBattleUnit, action_key: String) -> void:
	var atk := unit.effective_atk()
	var enemies := battle.living_enemies(unit.side)
	enemies.sort_custom(func(a, b):
		var da := AoDDefs.manhattan(a.pos, unit.pos)
		var db := AoDDefs.manhattan(b.pos, unit.pos)
		if da != db:
			return da < db
		return a.uid < b.uid)
	var n := mini(3, enemies.size())
	for i in n:
		battle.apply_damage(unit, enemies[i], AoDDefs.pct(atk, 110), action_key, "ability")


## Airi: 160% al objetivo y barrera propia de 100% durante 3 s.
static func corte_alba(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, action_key: String) -> void:
	battle.apply_damage(unit, target, AoDDefs.pct(unit.effective_atk(), 160), action_key, "ability")
	battle.add_barrier(unit, AoDDefs.pct(unit.effective_atk(), 100), 3 * AoDDefs.STEPS_PER_SECOND, unit.uid, "alba")


## Orien: 120% a los enemigos adyacentes y aturde 1 segundo.
static func juicio_solar(battle: AoDBattle, unit: AoDBattleUnit, _target: AoDBattleUnit, action_key: String) -> void:
	for e in battle.living_enemies(unit.side):
		if AoDDefs.manhattan(e.pos, unit.pos) <= 1:
			battle.apply_damage(unit, e, AoDDefs.pct(unit.effective_atk(), 120), action_key, "ability")
			battle.stun(e, AoDDefs.STUN_1S, unit.uid)


## Nami: 140% y reduce 12 de armadura durante 4 s (mínimo cero).
static func aguja_ocaso(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, action_key: String) -> void:
	battle.apply_damage(unit, target, AoDDefs.pct(unit.effective_atk(), 140), action_key, "ability")
	battle.debuff_armor(target, 12, 4 * AoDDefs.STEPS_PER_SECOND, unit.uid)


## Sair: barrera propia de 240% durante 4 s y -15% ATQ a los adyacentes 3 s.
static func ancla_umbral(battle: AoDBattle, unit: AoDBattleUnit, _target: AoDBattleUnit, _action_key: String) -> void:
	battle.add_barrier(unit, AoDDefs.pct(unit.effective_atk(), 240), 4 * AoDDefs.STEPS_PER_SECOND, unit.uid, "umbral")
	for e in battle.living_enemies(unit.side):
		if AoDDefs.manhattan(e.pos, unit.pos) <= 1:
			battle.debuff_atk(e, 15, 3 * AoDDefs.STEPS_PER_SECOND, unit.uid)


## Rika: dos cortes de 120%; el segundo se pierde si la víctima cae.
static func sombra_gemela(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, action_key: String) -> void:
	var atk := unit.effective_atk()
	battle.apply_damage(unit, target, AoDDefs.pct(atk, 120), action_key, "ability")
	if target.hp > 0:
		battle.apply_damage(unit, target, AoDDefs.pct(atk, 120), action_key, "ability")


## Eiden: zona de radio 1 que golpea al abrirse y tras 1 y 2 segundos.
static func teatro_tinta(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, action_key: String) -> void:
	battle.create_zone(unit, target.pos, 1, unit.effective_atk(), action_key)

static func expansion_skill(battle: AoDBattle, unit: AoDBattleUnit, target: AoDBattleUnit, action: String) -> void:
	var skill: Dictionary = AoDHeroData.hero(unit.hero_id)["habilidad"]
	var power := int(skill["potencia"])
	var atk := unit.effective_atk()
	match int(skill["tipo"]):
		0:
			battle.apply_damage(unit,target,AoDDefs.pct(atk,power),action,"ability")
			battle.add_barrier(unit,AoDDefs.pct(atk,120),60,unit.uid,"bastion")
		1:
			battle.apply_damage(unit,target,AoDDefs.pct(atk,power),action,"ability")
			battle.debuff_armor(target,10,60,unit.uid)
		2:
			battle.apply_damage(unit,target,AoDDefs.pct(atk,power),action,"ability")
			for enemy in battle.living_enemies(unit.side):
				if enemy.uid != target.uid and AoDDefs.manhattan(enemy.pos,target.pos) <= 1:
					battle.apply_damage(unit,enemy,AoDDefs.pct(atk,65),action,"ability")
		3:
			battle.heal(target,AoDDefs.pct(atk,power+35),unit)
		4:
			battle.apply_damage(unit,target,AoDDefs.pct(atk,power),action,"ability")
			if target.alive:
				battle.stun(target,AoDDefs.STUN_1S,unit.uid)
		5:
			for ally in battle.living_allies(unit.side):
				if AoDDefs.manhattan(ally.pos,unit.pos) <= 1:
					battle.add_barrier(ally,AoDDefs.pct(atk,power+15),80,unit.uid,"barrera")
		6:
			var enemies := battle.living_enemies(unit.side)
			enemies.sort_custom(func(a,b):
				var da := AoDDefs.manhattan(a.pos,unit.pos)
				var db := AoDDefs.manhattan(b.pos,unit.pos)
				return da < db or (da == db and a.uid < b.uid))
			for enemy in enemies.slice(0,3):
				battle.apply_damage(unit,enemy,AoDDefs.pct(atk,power-35),action,"ability")
		7:
			var removed := 0
			for enemy in battle.living_enemies(unit.side):
				if AoDDefs.manhattan(enemy.pos,target.pos) <= 2:
					removed += battle.apply_damage(unit,enemy,AoDDefs.pct(atk,power-20),action,"ability")
			battle.heal(unit,AoDDefs.pct(removed,20),unit)
