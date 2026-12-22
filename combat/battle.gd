class_name AoDBattle
## Simulador de combate por pasos fijos de 50 ms (20 pasos por segundo).
## Separa el reloj de simulación del renderizado: puede ejecutarse sin cámara,
## audio ni GPU. Todas las decisiones dependen del estado al inicio del paso.

var step: int = 0
var units: Array = []
var events: Array = []
var zones: Array = []
var pacts: Array = []
var finished: bool = false
var winner: int = -1
var survivors: Array = [0, 0]
var burst_count: Array = [0, 0]
var links: Array = []
var link_count: Array = [0,0]
var captain_system: AoDCaptainSystem = null
var specialty_system: AoDSpecialtySystem = null

var _next_event_seq: int = 1
var _mana_granted: Dictionary = {}
var _charged_actions: Dictionary = {}


static func create_from_snapshot(snapshot: Dictionary) -> AoDBattle:
	var b := AoDBattle.new()
	for side in 2:
		var side_data: Dictionary = snapshot["sides"][side]
		var syn: Dictionary = side_data["synergies"]
		for u in side_data["units"]:
			b.units.append(_make_unit(u, side, syn, bool(snapshot.get("expanded_kits",false))))
		var link: Dictionary = side_data["link"]
		b.pacts.append({
			"bearer_uid": int(link.get("bearer_uid", -1)),
			"partner_uid": int(link.get("partner_uid", -1)),
			"charge": 0,
			"awakened": false,
			"active": bool(link.get("active", false)),
		})
	for side in 2:
		var pact: Dictionary = b.pacts[side]
		for u in b.units:
			if u.side != side:
				continue
			if u.uid == int(pact["bearer_uid"]):
				u.bearer = true
			if u.uid == int(pact["partner_uid"]):
				u.partner = true
	for side in 2:
		b.links.append_array(AoDResonance.pairs_for(b.living_allies(side)))
	b._emit("battle_start", {"units": b.units.size()})
	if bool(snapshot.get("expanded_kits",false)):
		b.specialty_system = AoDSpecialtySystem.new()
		b.specialty_system.begin(b)
	if snapshot.has("captain_ids"):
		b.captain_system = AoDCaptainSystem.new()
		b.captain_system.begin(b,snapshot["captain_ids"])
	return b


static func _make_unit(data: Dictionary, side: int, syn: Dictionary, expanded: bool = false) -> AoDBattleUnit:
	var u := AoDBattleUnit.new()
	u.uid = int(data["uid"])
	u.side = side
	u.hero_id = str(data["hero_id"])
	u.star = int(data["star"])
	u.pos = Vector2i(int(data["pos"][0]), int(data["pos"][1]))
	u.class_id = AoDHeroData.class_of(u.hero_id)
	u.faction_id = AoDHeroData.faction_of(u.hero_id)
	u.ability_id = str(AoDHeroData.hero(u.hero_id)["habilidad"]["id"])
	var cls: Dictionary = AoDSpecialtyData.stats(u.hero_id,u.star) if expanded else AoDHeroData.stats(u.hero_id)
	var mult: float = AoDDefs.STAR_MULT[clampi(u.star - 1, 0, 2)]
	# Etapa 1: estrellas.
	u.max_hp = AoDDefs.round_half_up(float(cls["vida"]) * mult)
	u.atk = AoDDefs.round_half_up(float(cls["atq"]) * mult)
	u.armor = int(cls["armadura"])
	u.range = int(cls["alcance"])
	u.interval = int(cls["intervalo"])
	# Etapa 2: bonificaciones de clase y facción.
	var ctier := 0 if expanded else _tier(syn["classes"], u.class_id, AoDHeroData.CLASS_THRESHOLDS)
	var ftier := _tier(syn["factions"], u.faction_id, AoDHeroData.FACTION_THRESHOLDS)
	if u.class_id == "guardian" and ctier > 0:
		u.armor += int(AoDHeroData.CLASS_SYNERGY["guardian"]["niveles"][ctier - 1])
	elif u.class_id == "duelista" and ctier > 0:
		var red := int(AoDHeroData.CLASS_SYNERGY["duelista"]["niveles"][ctier - 1])
		u.interval = AoDDefs.round_half_up(float(u.interval) * float(100 - red) / 100.0)
	elif u.class_id == "tirador" and ctier > 0:
		var bon := int(AoDHeroData.CLASS_SYNERGY["tirador"]["niveles"][ctier - 1])
		u.atk = AoDDefs.round_half_up(float(u.atk) * float(100 + bon) / 100.0)
	elif u.class_id == "mistico" and ctier > 0:
		u.mana_on_hit = int(AoDHeroData.CLASS_SYNERGY["mistico"]["niveles"][ctier - 1])
	if u.faction_id == "celestial" and ftier > 0:
		var pct := int(AoDHeroData.FACTIONS["celestial"]["niveles"][ftier - 1])
		u.barriers.append({
			"amount": AoDDefs.round_half_up(float(u.max_hp) * float(pct) / 100.0),
			"expires": -1,
			"source": u.uid,
			"kind": "porcelana",
		})
	elif u.faction_id == "espectral" and ftier > 0:
		u.mana = int(AoDHeroData.FACTIONS["espectral"]["niveles"][ftier - 1])
	elif u.faction_id == "abisal" and ftier > 0:
		u.lifesteal = int(AoDHeroData.FACTIONS["abisal"]["niveles"][ftier - 1])
	elif ftier > 0:
		var fac := AoDHeroData.faction_data(u.faction_id)
		var value := int(fac.get("niveles",[0,0])[ftier-1])
		match str(fac.get("tipo","")):
			"attack": u.atk = AoDDefs.round_half_up(u.atk * (100 + value) / 100.0)
			"moon_mana":
				u.mana = mini(AoDDefs.MANA_MAX,u.mana+value)
				u.barriers.append({"amount":AoDDefs.pct(u.max_hp,6 if ftier==1 else 12),"expires":-1,"source":u.uid,"kind":"lunar"})
			"solar_fury":
				u.atk = AoDDefs.round_half_up(u.atk * (100 + value) / 100.0)
				u.mana_on_hit += 2 if ftier==1 else 4
			"health": u.max_hp = AoDDefs.round_half_up(u.max_hp * (100 + value) / 100.0)
			"armor": u.armor += value
			"haste": u.interval = maxi(1,AoDDefs.round_half_up(u.interval * (100 - value) / 100.0))
			"mana": u.mana = value
			"mana_hit": u.mana_on_hit += value
			"lifesteal": u.lifesteal = value
			"barrier": u.barriers.append({"amount":AoDDefs.round_half_up(u.max_hp * value / 100.0),"expires":-1,"source":u.uid,"kind":"faccion"})
	# Equipment applies to the independent combat copy after synergies.
	var gear := AoDEquipment.bonuses(data.get("equipment", []))
	u.max_hp += int(gear["hp"])
	u.atk += int(gear["atk"])
	u.armor += int(gear["armor"])
	if int(gear.get("haste",0)) > 0:
		u.interval = maxi(1,AoDDefs.round_half_up(u.interval * (100 - int(gear.get("haste",0))) / 100.0))
	u.mana_on_hit += int(gear["mana"])
	u.mana = mini(AoDDefs.MANA_MAX, u.mana + int(gear["start_mana"]))
	u.critical_every = int(gear["crit"])
	u.lifesteal += int(gear["lifesteal"])
	u.pact_bonus = int(gear["pact"])
	u.kit_enabled = expanded
	if expanded:
		u.skill_kit = AoDSkillKit.kit(u.hero_id)
		AoDSkillKit.begin(u)
	# Etapa 3: efectos temporales (barreras iniciales ya aplicadas).
	u.hp = u.max_hp
	return u


static func _tier(groups: Dictionary, key: String, thresholds: Array) -> int:
	var entry: Dictionary = groups.get(key, {})
	return AoDSynergy.tier_for(int(entry.get("count", 0)), thresholds)


# ---------------------------------------------------------------- bucle

func run(max_steps: int = AoDDefs.MAX_COMBAT_STEPS) -> Dictionary:
	while not finished and step < max_steps:
		step_once()
	if not finished:
		_finish(2)
	return {
		"winner": winner,
		"steps": step,
		"survivors": survivors.duplicate(),
		"events": events,
		"bursts": burst_count.duplicate(),
	}


func step_once() -> void:
	if finished:
		return
	step += 1
	_expire_effects()
	if specialty_system != null:
		specialty_system.tick(self)
		_confirm_deaths()
	_decide_intentions()
	_resolve_moves()
	_resolve_impacts()
	_confirm_deaths()
	_process_awakenings()
	_process_links()
	_confirm_deaths()
	if captain_system != null:
		captain_system.tick(self)
	_check_end()


func _expire_effects() -> void:
	for u in units:
		var kept: Array = []
		for b in u.barriers:
			if int(b["amount"]) > 0 and (int(b["expires"]) == -1 or step < int(b["expires"])):
				kept.append(b)
		u.barriers = kept
		var stuns_kept: Array = []
		for s in u.stuns:
			if step < int(s["until"]):
				stuns_kept.append(s)
		u.stuns = stuns_kept
		var atk_kept: Array = []
		for d in u.atk_debuffs:
			if step < int(d["expires"]):
				atk_kept.append(d)
		u.atk_debuffs = atk_kept
		var arm_kept: Array = []
		for d in u.armor_debuffs:
			if step < int(d["expires"]):
				arm_kept.append(d)
		u.armor_debuffs = arm_kept
		var burns_kept: Array = []
		for burn in u.burns:
			if u.alive and u.hp > 0 and step <= int(burn["until"]):
				if step >= int(burn["next"]):
					var source := _find_unit(int(burn["source"]))
					if source != null:
						apply_damage(source,u,int(burn["power"]),"burn:%d:%d" % [source.uid,step],"burn")
					burn["next"] = step + 20
				burns_kept.append(burn)
		u.burns = burns_kept
	var zones_kept: Array = []
	for z in zones:
		if step < int(z["expire"]):
			zones_kept.append(z)
	zones = zones_kept
	for z in zones:
		var age := step - int(z["created"])
		if z["ticks"].has(age):
			_apply_zone_damage(z, str(z["action_key"]))


func _decide_intentions() -> void:
	for u in _living_sorted():
		if step < u.next_action_step:
			continue
		if u.is_stunned(step):
			continue
		# 1. Habilidad prioritaria con maná lleno.
		if u.mana >= AoDDefs.MANA_MAX:
			var ab_target := _ability_target(u)
			if ab_target != null:
				_start_action(u, "ability", ab_target)
				continue
		# 2. Ataque básico con el blanco en alcance.
		var target := _current_or_new_target(u)
		if target != null and AoDDefs.manhattan(u.pos, target.pos) <= u.range:
			_start_action(u, "basic", target)
			continue
		# 3. Avanzar como máximo una casilla cada 5 pasos.
		if step >= u.next_move_step and target != null:
			var dest := AoDNavigation.next_step_toward(u, target.pos, _occupied_tiles(u))
			if dest != Vector2i(-1, -1) and dest != u.pos:
				u.move_intent = dest
				u.next_move_step = step + AoDDefs.MOVE_COOLDOWN


func _resolve_moves() -> void:
	var intents: Array = []
	for u in units:
		if u.alive and u.move_intent != null:
			intents.append(u)
	if intents.is_empty():
		return
	# Prioridad alternada por paso y, dentro del bando, por uid estable.
	var first_side := AoDDefs.Side.PLAYER if step % 2 == 0 else AoDDefs.Side.ENEMY
	intents.sort_custom(func(a, b):
		var pa := 0 if a.side == first_side else 1
		var pb := 0 if b.side == first_side else 1
		if pa != pb:
			return pa < pb
		return a.uid < b.uid)
	var reserved: Dictionary = {}
	for u in intents:
		var dest: Vector2i = u.move_intent
		u.move_intent = null
		if not AoDDefs.in_board(dest):
			continue
		if _unit_at(dest) != null or reserved.has(dest):
			continue
		reserved[dest] = true
		u.pos = dest
		_emit("move", {"source": u.uid, "x": dest.x, "y": dest.y})


func _resolve_impacts() -> void:
	for u in units:
		if not u.alive or u.pending.is_empty():
			continue
		if int(u.pending["impact_step"]) != step:
			continue
		var pending: Dictionary = u.pending
		u.pending = {}
		var target := _find_unit(int(pending["target_uid"]))
		if str(pending["kind"]) == "basic":
			_resolve_basic(u, target, pending)
		else:
			_resolve_ability(u, target, pending)


func _resolve_basic(u: AoDBattleUnit, target: AoDBattleUnit, pending: Dictionary) -> void:
	# Un objetivo caído antes del impacto cancela el golpe.
	if target == null or not target.alive:
		return
	var action_key := str(pending["action_key"])
	var hits := 1
	var pct := 100
	if u.awakened and u.class_id == "duelista":
		hits = 2
		pct = 75
	u.basic_count += 1
	var critical := u.critical_every > 0 and u.basic_count % u.critical_every == 0
	var multiplier := 150
	if specialty_system != null:
		var crit: Dictionary = specialty_system.before_basic(self,u,target)
		critical = bool(crit["critical"])
		multiplier = int(crit["multiplier"])
	var hp_removed_total := 0
	for i in hits:
		if target.hp <= 0:
			break
		hp_removed_total += apply_damage(u, target, AoDDefs.pct(u.effective_atk(), pct * multiplier / 100 if critical else pct), action_key, "basic", critical)
	# Maná del atacante: una vez por acción básica acertada.
	if u.alive:
		u.mana = mini(AoDDefs.MANA_MAX, u.mana + AoDDefs.BASIC_MANA + u.mana_on_hit)
	# Abisales: recuperan un porcentaje de la vida quitada con básicos.
	if u.lifesteal > 0 and hp_removed_total > 0 and u.alive:
		heal(u, int(hp_removed_total * u.lifesteal / 100))
	# Carga del pacto: una vez por acción, aunque produzca varios impactos.
	_charge_pact(u, action_key)
	_charge_link(u)
	# Despertar: los básicos cambian hasta el final del combate.
	if u.awakened:
		_apply_awakened_basic(u, target, action_key)
	if u.kit_enabled:
		AoDSkillKit.on_basic(self,u,target,action_key)
	if specialty_system != null:
		specialty_system.after_basic(self,u,target,action_key,hp_removed_total)


func _apply_awakened_basic(u: AoDBattleUnit, target: AoDBattleUnit, action_key: String) -> void:
	match u.class_id:
		"guardian":
			var ally := _lowest_hp_ally(u)
			if ally != null:
				add_barrier(ally, AoDDefs.pct(u.effective_atk(), 60), 2 * AoDDefs.STEPS_PER_SECOND, u.uid, "despertar")
		"tirador":
			var second := _second_nearest_in_range(u, target)
			if second != null:
				apply_damage(u, second, AoDDefs.pct(u.effective_atk(), 60), action_key, "basic")
		"mistico":
			for e in living_enemies(u.side):
				if e.uid == target.uid:
					continue
				if AoDDefs.manhattan(e.pos, target.pos) <= 1:
					apply_damage(u, e, AoDDefs.pct(u.effective_atk(), 55), action_key, "basic")


func _resolve_ability(u: AoDBattleUnit, target: AoDBattleUnit, pending: Dictionary) -> void:
	# Sin objetivo válido el maná se conserva.
	if target == null or not target.alive:
		return
	u.mana = 0
	var action_key := str(pending["action_key"])
	var slot := u.active_slot()
	var skill_data: Dictionary = {}
	if u.kit_enabled:
		skill_data = u.skill_kit["ex"] if slot == 2 else u.skill_kit["active"][slot]
	if u.kit_enabled:
		_emit("ability", {"source": u.uid, "target": target.uid, "ability": str(skill_data.get("id",u.ability_id)), "slot":slot,"name":str(skill_data.get("name",skill_data.get("nombre","")))})
	else:
		_emit("ability", {"source":u.uid,"target":target.uid,"ability":u.ability_id})
	if u.kit_enabled:
		AoDSkillKit.execute(self,u,target,action_key,slot)
		if slot == 2:
			u.ex_used = true
		else:
			u.active_casts += 1
	else:
		AoDAbilities.execute(self, u, target, action_key)
	_charge_link(u)
	if specialty_system != null:
		specialty_system.after_ability(self,u,target,action_key,slot)


func _confirm_deaths() -> void:
	for u in units:
		if u.alive and u.hp <= 0:
			u.alive = false
			u.hp = 0
			u.pending = {}
			_emit("death", {"source": u.uid, "side": u.side})
			if u.bearer:
				# Si cae el portador, el pacto termina.
				pacts[u.side]["active"] = false


func _process_awakenings() -> void:
	for side in 2:
		var pact: Dictionary = pacts[side]
		if not bool(pact["active"]) or bool(pact["awakened"]):
			continue
		if int(pact["charge"]) < AoDDefs.PACT_MAX_CHARGE:
			continue
		var bearer := _find_unit(int(pact["bearer_uid"]))
		if bearer == null or not bearer.alive:
			continue
		pact["awakened"] = true
		bearer.awakened = true
		burst_count[side] = int(burst_count[side]) + 1
		_emit("awaken", {"source": bearer.uid, "side": side, "hero_id": bearer.hero_id})


func _charge_link(u: AoDBattleUnit) -> void:
	for pair in links:
		if pair["used"]: continue
		var field := "hits_a" if u.uid == int(pair["a"]) else ("hits_b" if u.uid == int(pair["b"]) else "")
		if field.is_empty(): continue
		pair[field] = mini(2,int(pair[field])+1)
		pair["energy"] = (int(pair["hits_a"])+int(pair["hits_b"]))*25

func _process_links() -> void:
	for pair in links:
		if pair["used"] or pair["energy"] < 100: continue
		var a := _find_unit(pair["a"])
		var b := _find_unit(pair["b"])
		if a == null or b == null or not a.alive or not b.alive or a.hp <= 0 or b.hp <= 0: continue
		if a.is_stunned(step) or b.is_stunned(step): continue
		if living_enemies(a.side).filter(func(e): return e.hp > 0).is_empty(): continue
		pair["used"] = true
		link_count[a.side] += 1
		AoDResonance.execute(self,a,b,pair["key"])

func stats_for(side: int) -> Dictionary:
	var rows := []
	var total := {"damage":0,"taken":0,"healing":0,"mvp":"","rows":rows}
	for u in units:
		if u.side != side: continue
		total["damage"] += u.damage_done
		total["taken"] += u.damage_taken
		total["healing"] += u.healing_done
		rows.append({"hero":u.hero_id,"uid":u.uid,"damage":u.damage_done,"taken":u.damage_taken,"healing":u.healing_done})
	rows.sort_custom(func(a,b): return a.damage+a.healing > b.damage+b.healing or (a.damage+a.healing == b.damage+b.healing and a.uid < b.uid))
	if not rows.is_empty(): total["mvp"] = rows[0]["hero"]
	return total

func _check_end() -> void:
	var alive0 := _living_count(AoDDefs.Side.PLAYER)
	var alive1 := _living_count(AoDDefs.Side.ENEMY)
	if alive0 == 0 and alive1 == 0:
		_finish(2)
	elif alive0 == 0:
		_finish(AoDDefs.Side.ENEMY)
	elif alive1 == 0:
		_finish(AoDDefs.Side.PLAYER)
	elif step >= AoDDefs.MAX_COMBAT_STEPS:
		_finish(2)


func _finish(w: int) -> void:
	if finished:
		return
	finished = true
	winner = w
	survivors = [_living_count(AoDDefs.Side.PLAYER), _living_count(AoDDefs.Side.ENEMY)]
	_emit("battle_end", {"winner": winner, "survivors": survivors.duplicate()})


# ---------------------------------------------------------------- daño y efectos

## Aplica un impacto ofensivo: floor(daño_bruto × 100 / (100 + armadura)),
## mínimo 1. Consume primero la barrera que caduca antes y luego la vida.
## Devuelve la vida real quitada (sin contar lo absorbido por barreras).
func apply_damage(source: AoDBattleUnit, target: AoDBattleUnit, raw: int, action_key: String, kind: String, critical: bool = false) -> int:
	if raw <= 0:
		raw = AoDDefs.MIN_DAMAGE
	var armor := target.effective_armor()
	var dmg := maxi(AoDDefs.MIN_DAMAGE, int(raw * 100 / (100 + armor)))
	var remaining := dmg
	target.barriers.sort_custom(func(a, b): return _barrier_expiry(a) < _barrier_expiry(b))
	var absorbed := 0
	for b in target.barriers:
		if remaining <= 0:
			break
		var amount := int(b["amount"])
		if amount <= 0:
			continue
		var used := mini(amount, remaining)
		b["amount"] = amount - used
		remaining -= used
		absorbed += used
		if used>0:
			_emit("shield_absorbed",{"source":int(b.get("source",target.uid)),"target":target.uid,"amount":used})
	var hp_removed := mini(remaining, maxi(0,target.hp))
	target.hp -= hp_removed
	source.damage_done += hp_removed
	target.damage_taken += hp_removed
	if hp_removed > 0:
		# Maná del receptor: una vez por acción y receptor.
		var key := "%s:%d" % [action_key, target.uid]
		if not _mana_granted.has(key):
			_mana_granted[key] = true
			target.mana = mini(AoDDefs.MANA_MAX, target.mana + AoDDefs.DEFENDER_MANA)
	_emit("damage", {
		"source": source.uid,
		"target": target.uid,
		"amount": dmg,
		"hp_removed": hp_removed,
		"absorbed": absorbed,
		"kind": kind,
		"critical": critical,
	})
	return hp_removed


static func _barrier_expiry(b: Dictionary) -> int:
	var e := int(b["expires"])
	return 999999 if e == -1 else e


func heal(target: AoDBattleUnit, amount: int, source: AoDBattleUnit = null) -> void:
	if not target.alive or amount <= 0:
		return
	var healed := mini(amount, target.max_hp - target.hp)
	if healed <= 0:
		return
	target.hp += healed
	if source != null:
		source.healing_done += healed
	else:
		target.healing_done += healed
	_emit("heal", {"target": target.uid, "amount": healed})


func add_barrier(target: AoDBattleUnit, amount: int, duration_steps: int, source_uid: int, kind: String) -> void:
	# El mismo efecto temporal de una misma fuente renueva su duración sin acumularse.
	for b in target.barriers:
		if int(b["source"]) == source_uid and str(b["kind"]) == kind:
			b["amount"] = maxi(int(b["amount"]), amount)
			b["expires"] = -1 if duration_steps < 0 else step + duration_steps
			_emit("barrier", {"target": target.uid, "amount": int(b["amount"]), "source": source_uid})
			return
	target.barriers.append({
		"amount": amount,
		"expires": -1 if duration_steps < 0 else step + duration_steps,
		"source": source_uid,
		"kind": kind,
	})
	_emit("barrier", {"target": target.uid, "amount": amount, "source": source_uid})


func stun(target: AoDBattleUnit, steps: int, source_uid: int) -> void:
	target.stuns.append({"until": step + steps, "source": source_uid})
	# Interrumpe anticipaciones pendientes.
	target.pending = {}
	target.next_action_step = maxi(target.next_action_step, step + steps)
	_emit("stun", {"target": target.uid, "until": step + steps, "source": source_uid})


func debuff_atk(target: AoDBattleUnit, pct: int, steps: int, source_uid: int) -> void:
	for d in target.atk_debuffs:
		if int(d["source"]) == source_uid:
			d["pct"] = pct
			d["expires"] = step + steps
			_emit("debuff", {"target": target.uid, "stat": "atq", "value": pct, "source": source_uid})
			return
	target.atk_debuffs.append({"pct": pct, "expires": step + steps, "source": source_uid})
	_emit("debuff", {"target": target.uid, "stat": "atq", "value": pct, "source": source_uid})


func debuff_armor(target: AoDBattleUnit, amount: int, steps: int, source_uid: int) -> void:
	for d in target.armor_debuffs:
		if int(d["source"]) == source_uid:
			d["amount"] = amount
			d["expires"] = step + steps
			_emit("debuff", {"target": target.uid, "stat": "armadura", "value": amount, "source": source_uid})
			return
	target.armor_debuffs.append({"amount": amount, "expires": step + steps, "source": source_uid})
	_emit("debuff", {"target": target.uid, "stat": "armadura", "value": amount, "source": source_uid})


func create_zone(owner: AoDBattleUnit, pos: Vector2i, radius: int, atk: int, action_key: String) -> void:
	var z := {
		"pos": pos,
		"radius": radius,
		"owner": owner.uid,
		"side": owner.side,
		"atk": atk,
		"created": step,
		"ticks": [20, 40],
		"expire": step + 41,
		"action_key": action_key,
	}
	zones.append(z)
	_emit("zone_open", {"source": owner.uid, "x": pos.x, "y": pos.y, "radius": radius})
	_apply_zone_damage(z, action_key)


func _apply_zone_damage(z: Dictionary, action_key: String) -> void:
	var owner := _find_unit(int(z["owner"]))
	if owner == null:
		return
	for e in living_enemies(int(z["side"])):
		if AoDDefs.manhattan(e.pos, z["pos"]) <= int(z["radius"]):
			apply_damage(owner, e, AoDDefs.pct(int(z["atk"]), 80), action_key + ":zone", "zone")


# ---------------------------------------------------------------- selección

func _ability_target(u: AoDBattleUnit) -> AoDBattleUnit:
	if AoDSkillKit.active_target_is_ally(u):
		if u.kit_enabled and u.active_slot() != 0:
			return _lowest_hp_ally(u)
		# Solo cura si hay alguien herido; si no, conserva el maná y ataca.
		return _heal_target(u)
	var enemies := living_enemies(u.side)
	if enemies.is_empty():
		return null
	var current := _find_unit(u.target_uid)
	if current != null and current.alive and AoDDefs.manhattan(u.pos, current.pos) <= u.range:
		return current
	var best: AoDBattleUnit = null
	var best_d := 999999
	for e in enemies:
		var d := AoDDefs.manhattan(e.pos, u.pos)
		if d <= u.range and (best == null or d < best_d or (d == best_d and e.uid < best.uid)):
			best = e
			best_d = d
	return best


func _current_or_new_target(u: AoDBattleUnit) -> AoDBattleUnit:
	var enemies := living_enemies(u.side)
	var occupied := _occupied_tiles(u)
	var current := _find_unit(u.target_uid)
	if current != null and current.alive and AoDNavigation.can_reach(u, current, occupied):
		return current
	var chosen: AoDBattleUnit = specialty_system.tactical_target(self,u,enemies,occupied) if specialty_system!=null else null
	if chosen==null:
		chosen = AoDNavigation.choose_target(u, enemies, occupied)
	if chosen != null:
		u.target_uid = chosen.uid
	return chosen


func _heal_target(u: AoDBattleUnit) -> AoDBattleUnit:
	var best: AoDBattleUnit = null
	for a in living_allies(u.side):
		if a.hp >= a.max_hp:
			continue
		if best == null or a.hp_pct() < best.hp_pct() or (a.hp_pct() == best.hp_pct() and a.uid < best.uid):
			best = a
	return best


func _lowest_hp_ally(u: AoDBattleUnit) -> AoDBattleUnit:
	var best: AoDBattleUnit = null
	for a in living_allies(u.side):
		if best == null or a.hp_pct() < best.hp_pct() or (a.hp_pct() == best.hp_pct() and a.uid < best.uid):
			best = a
	return best


func _second_nearest_in_range(u: AoDBattleUnit, primary: AoDBattleUnit) -> AoDBattleUnit:
	var best: AoDBattleUnit = null
	var best_d := 999999
	for e in living_enemies(u.side):
		if primary != null and e.uid == primary.uid:
			continue
		var d := AoDDefs.manhattan(e.pos, u.pos)
		if d > u.range:
			continue
		if d < best_d or (d == best_d and best != null and e.uid < best.uid):
			best = e
			best_d = d
	return best


func _start_action(u: AoDBattleUnit, kind: String, target: AoDBattleUnit) -> void:
	var delay := AoDDefs.BASIC_IMPACT_DELAY if kind == "basic" else AoDDefs.ABILITY_IMPACT_DELAY
	if kind=="basic" and specialty_system!=null:
		target=specialty_system.intercept_basic(self,u,target)
	u.pending = {
		"kind": kind,
		"target_uid": target.uid,
		"impact_step": step + delay,
		"action_key": "%d:%d" % [u.uid, step],
	}
	u.next_action_step = step + u.interval
	u.move_intent = null
	_emit("action_start", {"source": u.uid, "kind": kind, "target": target.uid, "impact_step": step + delay})


# ---------------------------------------------------------------- ayuda

func _living_sorted() -> Array:
	var out: Array = []
	for u in units:
		if u.alive:
			out.append(u)
	out.sort_custom(func(a, b):
		if a.side != b.side:
			return a.side < b.side
		return a.uid < b.uid)
	return out


func living_units() -> Array:
	var out: Array = []
	for u in units:
		if u.alive:
			out.append(u)
	return out


func living_enemies(side: int) -> Array:
	var out: Array = []
	for u in units:
		if u.alive and u.side != side:
			out.append(u)
	out.sort_custom(func(a, b): return a.uid < b.uid)
	return out


func living_allies(side: int) -> Array:
	var out: Array = []
	for u in units:
		if u.alive and u.side == side:
			out.append(u)
	out.sort_custom(func(a, b): return a.uid < b.uid)
	return out


func _living_count(side: int) -> int:
	var n := 0
	for u in units:
		if u.alive and u.side == side:
			n += 1
	return n


func _find_unit(uid: int) -> AoDBattleUnit:
	for u in units:
		if u.uid == uid:
			return u
	return null


func find_unit(uid: int) -> AoDBattleUnit:
	return _find_unit(uid)


func _unit_at(pos: Vector2i) -> AoDBattleUnit:
	for u in units:
		if u.alive and u.pos == pos:
			return u
	return null


func _occupied_tiles(exclude: AoDBattleUnit) -> Dictionary:
	var out: Dictionary = {}
	for u in units:
		if u.alive and u != exclude:
			out[u.pos] = true
	return out


func _charge_pact(u: AoDBattleUnit, action_key: String) -> void:
	var pact: Dictionary = pacts[u.side]
	if not bool(pact["active"]) or bool(pact["awakened"]):
		return
	if u.uid != int(pact["bearer_uid"]) and u.uid != int(pact["partner_uid"]):
		return
	var bearer := _find_unit(int(pact["bearer_uid"]))
	if bearer == null or not bearer.alive:
		return
	var key := "%d:%s" % [u.side, action_key]
	if _charged_actions.has(key):
		return
	_charged_actions[key] = true
	pact["charge"] = mini(AoDDefs.PACT_MAX_CHARGE, int(pact["charge"]) + AoDDefs.PACT_CHARGE_PER_HIT + u.pact_bonus)
	_emit("pact_charge", {"side": u.side, "source": u.uid, "charge": int(pact["charge"])})


func _emit(type: String, data: Dictionary = {}) -> void:
	var ev := data.duplicate(true)
	ev["type"] = type
	ev["step"] = step
	ev["seq"] = _next_event_seq
	_next_event_seq += 1
	events.append(ev)
