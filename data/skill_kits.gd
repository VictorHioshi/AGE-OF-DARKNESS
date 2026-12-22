class_name AoDSkillKit
## The expansion's 2 active + 2 passive + 3-star EX kit.
## All entries reference real deterministic effects, not presentation-only stats.
## Faction themes share mechanics; class and rarity tune power and targeting.

const THEMES := {
	"abisal": ["Marea carmesí", "Juramento de sangre", "Eclipse escarlata", "blood"],
	"celestial": ["Luz del alba", "Gracia del cielo", "Corona del juicio", "light"],
	"espectral": ["Umbral de sombras", "Eco espectral", "Teatro de la noche", "void"],
	"draconico": ["Aliento ancestral", "Escama ígnea", "Corazón del dragón", "dragon"],
	"tecnomante": ["Pulso de sobrecarga", "Circuito de ruptura", "Núcleo absoluto", "tech"],
	"primordial": ["Raíz eterna", "Savia primordial", "Despertar de Gaia", "nature"],
	"glacial": ["Prisión polar", "Sello de escarcha", "Invierno infinito", "ice"],
	"infernal": ["Llama del averno", "Ascua maldita", "Cataclismo infernal", "fire"],
	"tempestario": ["Ciclón del cenit", "Ráfaga viviente", "Tempestad soberana", "wind"],
	"oceanico": ["Marea sanadora", "Corriente vital", "Océano sin fin", "water"],
	"astral": ["Conjunción estelar", "Polvo de estrellas", "Supernova astral", "star"],
	"sanguinario": ["Cosecha de sangre", "Sed escarlata", "Trono de sangre", "bloodstorm"],
	"cronomante": ["Instante robado", "Segundos prestados", "Eternidad quebrada", "time"],
	"umbrio": ["Velo de la noche", "Marca umbría", "Abismo sin luz", "shadow"],
	"arcano": ["Runa del fulgor", "Resonancia arcana", "Arcanum final", "arcane"],
	"luz_lunar": ["Vigilia de Selene","Manto creciente","Marea de luna llena","moon"],
	"solar": ["Fulgor del cenit","Corazón incandescente","Corona de la supernova","solar"]
}
const ROLE_PASSIVES := {
	"guardian": ["Bastión interior", "+12 de armadura durante el combate."],
	"duelista": ["Instinto de combate", "Reduce un 8% el intervalo de ataque."],
	"tirador": ["Precisión letal", "Cada quinto básico es crítico."],
	"mistico": ["Reserva de éter", "Empieza el combate con 15 de maná adicional."]
}
const PASSIVE_DESC := {
	"blood":"Recupera 30% del ATQ.",
	"light":"Protege al aliado con menor vida con una barrera de 35% ATQ durante 2 s.",
	"void":"Gana 12 de maná.",
	"dragon":"Quema al objetivo, 18% ATQ por segundo durante 2 s.",
	"tech":"Reduce 8 de armadura del objetivo durante 3 s.",
	"nature":"Recupera 4% de la vida máxima.",
	"ice":"Aturde al objetivo durante 0.5 s.",
	"fire":"Quema al objetivo, 22% ATQ por segundo durante 2 s.",
	"wind":"Inflige 35% ATQ adicional al objetivo.",
	"water":"Cura al aliado más herido por 35% ATQ.",
	"star":"Inflige 30% ATQ a un segundo enemigo cercano.",
	"bloodstorm":"Se cura 40% del ATQ.",
	"time":"Gana 10 de maná y actúa 2 pasos antes.",
	"shadow":"Reduce el ATQ del objetivo un 10% durante 3 s.",
	"arcane":"Inflige 25% ATQ a enemigos adyacentes al objetivo.",
	"moon":"Otorga una barrera de 45% ATQ al aliado más herido.",
	"solar":"Quema al objetivo, 26% ATQ por segundo durante 2 s."
}

static func kit(id: String) -> Dictionary:
	var data := AoDHeroData.hero(id)
	var role := str(data.get("clase","guardian"))
	var faction := str(data.get("faccion","abisal"))
	var theme: Array = THEMES[faction]
	var name := str(data["nombre"])
	var cost := AoDHeroData.cost_of(id,true)
	var power := 110 + cost * 10
	if role == "mistico": power += 8
	elif role == "guardian": power -= 5
	var kind := str(theme[3])
	var focused := AoDSpecialtyData.id_for(id) in ["asesino","duelista"]
	var first: Dictionary = data["habilidad"]
	var second_name := "%s · %s" % [theme[0],name]
	var ex_name := "%s · %s" % [theme[2],name]
	var ex_role := {"guardian":"Barrera de 100% ATQ a aliados próximos.","duelista":"Añade 90% ATQ al blanco o cura propia si era soporte.","tirador":"Añade 65% ATQ a hasta dos enemigos.","mistico":"Concede 18 de maná a hasta dos aliados."}
	if AoDHeroArtProfiles.has_profile(id):
		ex_name = AoDHeroArtProfiles.ex_name(id)
	if id == "yura":
		second_name = "Danza de la Luna Sangrienta"
		ex_name = "Eclipse de la Luna Carmesí"
	return {"active":[first,{"id":"active2_"+id,"name":second_name,"desc":describe(kind,power,role,focused),"kind":kind,"power":power}],
		"passive":[{"name":ROLE_PASSIVES[role][0],"desc":ROLE_PASSIVES[role][1]}, {"name":theme[1],"desc":"Cada tercer ataque básico: "+str(PASSIVE_DESC[kind]),"kind":kind}],
		"ex":{"id":"ex_"+id,"name":ex_name,"kind":kind,"power":power+55,"desc":"Tras las dos activas, una vez por combate a 3★. "+describe(kind,power+55,role,focused)+" "+str(ex_role[role])}}

static func describe(kind: String, p: int, role: String = "mistico", focused: bool = false) -> String:
	if focused and kind in ["blood","bloodstorm","dragon","fire","ice","star","tech","wind","arcane"]:
		var extra := " y se cura 25% del daño" if kind in ["blood","bloodstorm"] else (" y quema 24% ATQ/s durante 2 s" if kind in ["dragon","fire"] else (" y aturde 1 s" if kind=="ice" else ""))
		return "Golpe enfocado de %d%% ATQ al blanco%s." % [p+25,extra]
	match kind:
		"blood","bloodstorm": return "Golpea por %d%% ATQ en radio 1 y se cura 25%% del daño." % p
		"light": return "Cura al aliado más herido %d%% ATQ y lo protege con una barrera de 65%% ATQ." % p
		"void": return "Golpea por %d%% ATQ y reduce 14 de armadura durante 3 s." % p
		"dragon","fire": return "Inflige %d%% ATQ en radio 1 y quema 24%% ATQ por segundo durante 2 s." % p
		"tech","wind","arcane": return "Inflige %d%% ATQ a hasta tres enemigos cercanos y distintos." % p
		"nature": return "Cura al aliado elegido %d%% ATQ y da una barrera de 80%% ATQ a aliados próximos." % p
		"ice": return "Inflige %d%% ATQ al objetivo y enemigos adyacentes; aturde 1 s." % p
		"water": return "Cura a hasta tres aliados heridos por %d%% ATQ." % p
		"star": return "Explosión de %d%% ATQ en radio 2." % p
		"time": return "Concede %d de maná a hasta tres aliados heridos." % int(p/5.0)
		"shadow": return "Inflige %d%% ATQ y reduce 18%% el ATQ enemigo durante 3 s." % p
		"moon":
			if role in ["guardian","mistico"]: return "Cura al aliado más herido %d%% ATQ y protege a aliados vecinos con barrera de 50%% ATQ." % p
			return "Inflige %d%% ATQ al blanco y reduce su ataque 15%% durante 3 s." % (p+20)
		"solar":
			if role in ["guardian","mistico"]: return "Inflige %d%% ATQ en radio 1 y quema 26%% ATQ durante 2 s." % p
			return "Inflige %d%% ATQ al blanco y quema 30%% ATQ durante 2 s." % (p+35)
	return ""

static func active_target_is_ally(unit: AoDBattleUnit) -> bool:
	if not unit.kit_enabled or unit.active_slot() == 0:
		return unit.ability_id == "aurora" or (AoDHeroData.is_new_hero(unit.hero_id) and int(AoDHeroData.hero(unit.hero_id)["habilidad"]["tipo"]) == 3)
	var kind := str(unit.skill_kit["ex"]["kind"])
	return kind in ["light","nature","water","time"] or (kind=="moon" and unit.class_id in ["guardian","mistico"])

static func begin(unit: AoDBattleUnit) -> void:
	match unit.class_id:
		"guardian": unit.armor += 12
		"duelista": unit.interval = maxi(1,roundi(unit.interval*.92))
		"tirador": unit.critical_every = mini(5,unit.critical_every) if unit.critical_every > 0 else 5
		"mistico": unit.mana = mini(AoDDefs.MANA_MAX,unit.mana+15)

static func _enemies(b: AoDBattle, u: AoDBattleUnit, target: AoDBattleUnit, radius: int = 99) -> Array:
	var units := b.living_enemies(u.side).filter(func(v): return v.hp > 0 and AoDDefs.manhattan(v.pos,target.pos) <= radius)
	units.sort_custom(func(a,c):
		var da := AoDDefs.manhattan(a.pos,target.pos)
		var dc := AoDDefs.manhattan(c.pos,target.pos)
		return da < dc or (da == dc and a.uid < c.uid))
	return units

static func _allies(b: AoDBattle,u: AoDBattleUnit) -> Array:
	var units := b.living_allies(u.side).filter(func(v): return v.hp > 0)
	units.sort_custom(func(a,c): return a.hp_pct() < c.hp_pct() or (a.hp_pct() == c.hp_pct() and a.uid < c.uid))
	return units

static func _burn(b: AoDBattle,u: AoDBattleUnit,v: AoDBattleUnit,p: int) -> void:
	if v.hp > 0:
		v.burns = v.burns.filter(func(effect): return int(effect["source"]) != u.uid)
		v.burns.append({"source":u.uid,"power":AoDDefs.pct(u.effective_atk(),p),"next":b.step+20,"until":b.step+40})

static func on_basic(b: AoDBattle,u: AoDBattleUnit,target: AoDBattleUnit,action: String) -> void:
	if u.basic_count % 3 != 0 or u.hp <= 0:
		return
	var kind := str(u.skill_kit["passive"][1]["kind"])
	var allies := _allies(b,u)
	var atk := u.effective_atk()
	match kind:
		"blood": b.heal(u,AoDDefs.pct(atk,30),u)
		"bloodstorm": b.heal(u,AoDDefs.pct(atk,40),u)
		"light":
			if not allies.is_empty(): b.add_barrier(allies[0],AoDDefs.pct(atk,35),40,u.uid,"pasiva_luz")
		"void": u.mana = mini(100,u.mana+12)
		"nature": b.heal(u,AoDDefs.pct(u.max_hp,4),u)
		"water":
			if not allies.is_empty(): b.heal(allies[0],AoDDefs.pct(atk,35),u)
		"time":
			u.mana = mini(100,u.mana+10)
			u.next_action_step = maxi(b.step+1,u.next_action_step-2)
		"dragon","fire": _burn(b,u,target,18 if kind == "dragon" else 22)
		"tech":
			if target.hp > 0: b.debuff_armor(target,8,60,u.uid)
		"ice":
			if target.hp > 0: b.stun(target,10,u.uid)
		"wind":
			if target.hp > 0: b.apply_damage(u,target,AoDDefs.pct(atk,35),action+":passive","passive")
		"star","arcane":
			for enemy in _enemies(b,u,target,1 if kind == "arcane" else 99):
				if enemy.uid != target.uid:
					b.apply_damage(u,enemy,AoDDefs.pct(atk,25 if kind == "arcane" else 30),action+":passive","passive")
					if kind == "star": break
		"shadow":
			if target.hp > 0: b.debuff_atk(target,10,60,u.uid)
		"moon":
			if not allies.is_empty(): b.add_barrier(allies[0],AoDDefs.pct(atk,45),40,u.uid,"manto_lunar")
		"solar": _burn(b,u,target,26)
	b._emit("passive",{"source":u.uid,"target":target.uid,"name":u.skill_kit["passive"][1]["name"]})

static func execute(b: AoDBattle,u: AoDBattleUnit,target: AoDBattleUnit,action: String,slot: int) -> void:
	if slot == 0:
		AoDAbilities.execute(b,u,target,action)
		return
	var skill: Dictionary = u.skill_kit["ex"] if slot == 2 else u.skill_kit["active"][1]
	var kind := str(skill["kind"])
	var power := int(skill["power"])
	var atk := u.effective_atk()
	var amount := AoDDefs.pct(atk,power)
	var allies := _allies(b,u)
	var focused := AoDSpecialtyData.id_for(u.hero_id) in ["asesino","duelista"]
	var offensive := not kind in ["light","nature","water","time"] and not (kind=="moon" and u.class_id in ["guardian","mistico"])
	match kind:
		"blood","bloodstorm":
			var removed := 0
			for enemy in ([target] if focused else _enemies(b,u,target,1)):
				removed += b.apply_damage(u,enemy,AoDDefs.pct(atk,power+25) if focused else amount,action,"ability")
			b.heal(u,AoDDefs.pct(removed,25),u)
		"light":
			b.heal(target,amount,u)
			b.add_barrier(target,AoDDefs.pct(atk,65),60,u.uid,"activa_luz")
		"void":
			b.apply_damage(u,target,amount,action,"ability")
			if target.hp > 0: b.debuff_armor(target,14,60,u.uid)
		"dragon","fire","ice","star":
			for enemy in ([target] if focused else _enemies(b,u,target,2 if kind == "star" else 1)):
				b.apply_damage(u,enemy,AoDDefs.pct(atk,power+25) if focused else amount,action,"ability")
				if kind in ["dragon","fire"]: _burn(b,u,enemy,24)
				if kind == "ice" and enemy.hp > 0: b.stun(enemy,20,u.uid)
		"tech","wind","arcane":
			for enemy in ([target] if focused else _enemies(b,u,target).slice(0,3)):
				b.apply_damage(u,enemy,AoDDefs.pct(atk,power+25) if focused else amount,action,"ability")
		"nature":
			b.heal(target,amount,u)
			for ally in allies:
				if AoDDefs.manhattan(ally.pos,target.pos) <= 1: b.add_barrier(ally,AoDDefs.pct(atk,80),60,u.uid,"raiz")
		"water":
			for ally in allies.slice(0,3): b.heal(ally,amount,u)
		"time":
			for ally in allies.slice(0,3):
				ally.mana = mini(100,ally.mana+int(power/5.0))
		"shadow":
			b.apply_damage(u,target,amount,action,"ability")
			if target.hp > 0: b.debuff_atk(target,18,60,u.uid)
		"moon":
			if offensive:
				b.apply_damage(u,target,AoDDefs.pct(atk,power+20),action,"ability")
				if target.hp>0: b.debuff_atk(target,15,60,u.uid)
			else:
				b.heal(target,amount,u)
				for ally in allies:
					if AoDDefs.manhattan(ally.pos,target.pos)<=1: b.add_barrier(ally,AoDDefs.pct(atk,50),60,u.uid,"vigilia")
		"solar":
			var victims := _enemies(b,u,target,1) if u.class_id in ["guardian","mistico"] else [target]
			for enemy in victims:
				b.apply_damage(u,enemy,amount if victims.size()>1 or u.class_id in ["guardian","mistico"] else AoDDefs.pct(atk,power+35),action,"ability")
				_burn(b,u,enemy,26 if u.class_id in ["guardian","mistico"] else 30)
	if slot == 2:
		match u.class_id:
			"guardian":
				for ally in allies:
					if AoDDefs.manhattan(ally.pos,u.pos) <= 1: b.add_barrier(ally,AoDDefs.pct(atk,100),80,u.uid,"ex_guardian")
			"duelista":
				if offensive and target.hp > 0: b.apply_damage(u,target,AoDDefs.pct(atk,90),action+":ex","ability")
				else: b.heal(u,AoDDefs.pct(atk,90),u)
			"tirador":
				var targets := _enemies(b,u,target) if offensive else b.living_enemies(u.side).filter(func(v):return v.hp>0)
				for enemy in targets.slice(0,2): b.apply_damage(u,enemy,AoDDefs.pct(atk,65),action+":ex","ability")
			"mistico":
				for ally in allies.slice(0,2): ally.mana = mini(100,ally.mana+18)
