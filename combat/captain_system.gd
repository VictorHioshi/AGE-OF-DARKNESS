class_name AoDCaptainSystem extends RefCounted
## Battle-local commander support. Two sides plan against the same current
## state; cleanses resolve first so neither side gets initiative advantage.
## No economy, hero count, tile, damage, shield-stacking or round stat changes.
var selected: Array[String] = ["",""]
var opening_used: Array[bool] = [false,false]
var ex_used: Array[bool] = [false,false]
var _started := false

func begin(battle: AoDBattle, captain_ids: Array) -> void:
	if _started: return
	_started = true
	for side in mini(captain_ids.size(),2):
		var id := str(captain_ids[side])
		if not AoDCaptainData.get_captain(id).is_empty(): selected[side] = id
	_resolve_orders(battle,false)

func tick(battle: AoDBattle) -> void:
	if not _started or battle.finished or battle.step < AoDCaptainData.EX_TRIGGER_STEP: return
	if (selected[0].is_empty() or ex_used[0]) and (selected[1].is_empty() or ex_used[1]): return
	if _alive(battle,0).is_empty() or _alive(battle,1).is_empty(): return
	_resolve_orders(battle,true)

func _alive(b: AoDBattle,side: int) -> Array:
	return b.living_allies(side).filter(func(u): return u.hp>0)

func _resolve_orders(b: AoDBattle,is_ex: bool) -> void:
	var plans := []
	var finished_orders := []
	for side in 2:
		var used: Array[bool] = ex_used if is_ex else opening_used
		if used[side] or selected[side].is_empty(): continue
		used[side] = true
		if _alive(b,side).is_empty(): continue
		var data := AoDCaptainData.get_captain(selected[side])
		var ops: Array = data["ex"] if is_ex else data["passive"]
		var order := {"captain_id":selected[side],"side":side,"name":data["ex_name"] if is_ex else data["passive_name"],
			"fx":data["fx"],"targets":[],"successful":[]}
		finished_orders.append(order)
		for effect in ops:
			var target_side: int = side if effect[0]=="ally" else 1-side
			for target in _targets(b,target_side,effect):
				if not order["targets"].has(target.uid): order["targets"].append(target.uid)
				plans.append({"side":side,"target":target,"effect":effect,"order":order})
	# Both factions selected against the same board. Cleanse existing statuses
	# ahead of new enemy debuffs/stuns, irrespective of player/bot ordering.
	for phase in 2:
		for plan in plans:
			var effect: Array = plan["effect"]
			var cleanse := str(effect[3]).begins_with("cleanse_")
			if cleanse != (phase == 0): continue
			if _apply(b,plan["target"],effect,int(plan["side"])):
				var changed_uid: int = plan["target"].uid
				if not plan["order"]["successful"].has(changed_uid): plan["order"]["successful"].append(changed_uid)
	for order in finished_orders:
		# Supply planned targets even if already at max HP/mana. Consumers can
		# dim unsuccessful targets while still showing the single order.
		b._emit("captain_ex" if is_ex else "captain_support",order)

func _targets(b: AoDBattle, side:int, effect:Array) -> Array:
	var selector := str(effect[1])
	var op := str(effect[3])
	var out := _alive(b,side)
	# No dead-unit effects, no wasted cleanse on unaffected units, no
	# overwriting an in-progress attack for tempo effects.
	out = out.filter(func(u):
		if selector in ["guardian","duelista","tirador","mistico"] and u.class_id != selector: return false
		if selector == "burning" and u.burns.is_empty(): return false
		if selector == "stunned" and not u.is_stunned(b.step): return false
		if selector == "atk_debuff" and u.atk_debuffs.is_empty(): return false
		if selector == "armor_debuff" and u.armor_debuffs.is_empty(): return false
		if selector == "wait" and (not u.pending.is_empty() or u.is_stunned(b.step)): return false
		if op == "heal" and u.hp >= u.max_hp: return false
		if op == "mana" and u.mana >= AoDDefs.MANA_MAX: return false
		if op == "drain" and u.mana <= 0: return false
		return true)
	out.sort_custom(func(a,c):
		var aa := _score(a,selector,side)
		var cc := _score(c,selector,side)
		return aa < cc or (aa == cc and a.uid < c.uid))
	return out.slice(0,clampi(int(effect[2]),1,3))

func _score(u:AoDBattleUnit,selector:String,side:int) -> float:
	match selector:
		"front": return absf(float(u.pos.y)-3.5)
		"back": return -absf(float(u.pos.y)-3.5)
		"max_attack": return -float(u.effective_atk())
		"low_hp": return u.hp_pct()
		"low_armor": return float(u.effective_armor())
		"high_mana","near_cast": return -float(u.mana)
		"low_mana": return float(u.mana)
		"fast": return float(u.interval)
		"slow": return -float(u.interval)
		"wait": return -float(u.next_action_step)
		"guardian": return -float(u.max_hp)
		"duelista","tirador": return -float(u.effective_atk())
		"mistico": return float(u.mana)
	return u.hp_pct()

func _apply(b:AoDBattle,u:AoDBattleUnit,effect:Array,commander_side:int) -> bool:
	if not u.alive or u.hp <= 0: return false
	var amount := int(effect[4])
	var duration := int(effect[5])
	var source := -101-commander_side
	var before: int
	match str(effect[3]):
		"atk":
			u.atk += maxi(1,AoDDefs.pct(u.atk,amount))
		"health":
			var bump := maxi(1,AoDDefs.pct(u.max_hp,amount))
			u.max_hp += bump
			u.hp += bump
		"armor": u.armor += amount
		"speed":
			before = u.interval
			u.interval = maxi(1,roundi(float(u.interval)*(1.-float(amount)/100.)))
			if before == u.interval: return false
		"mana":
			before = u.mana
			u.mana = mini(AoDDefs.MANA_MAX,u.mana+amount)
			if before == u.mana: return false
		"drain":
			before = u.mana
			u.mana = maxi(0,u.mana-amount)
			if before == u.mana: return false
		"barrier": b.add_barrier(u,maxi(1,AoDDefs.pct(u.max_hp,amount)),duration,source,"captain")
		"heal":
			var healed := mini(u.max_hp-u.hp,AoDDefs.pct(u.max_hp,amount))
			if healed <= 0: return false
			u.hp += healed
			# Commander healing is not falsely counted in a hero's MVP stat.
			b._emit("heal",{"target":u.uid,"amount":healed,"source":source})
		"cleanse_burn":
			if u.burns.is_empty(): return false
			u.burns.clear()
		"cleanse_stun":
			if not u.is_stunned(b.step): return false
			u.stuns.clear()
			b._emit("stun_cleared",{"source":source,"target":u.uid})
			# Never restart an attack interrupted by the stun.
			u.next_action_step = mini(u.next_action_step,b.step+1)
		"cleanse_armor":
			if u.armor_debuffs.is_empty(): return false
			u.armor_debuffs.clear()
		"cleanse_atk":
			if u.atk_debuffs.is_empty(): return false
			u.atk_debuffs.clear()
		"atk_down": b.debuff_atk(u,amount,duration,source)
		"armor_down": b.debuff_armor(u,amount,duration,source)
		"stun": b.stun(u,amount,source)
		"advance":
			if not u.pending.is_empty() or u.is_stunned(b.step): return false
			before = u.next_action_step
			u.next_action_step = maxi(b.step+1,u.next_action_step-amount)
			if before <= u.next_action_step:
				u.next_action_step = before
				return false
		"delay":
			if not u.pending.is_empty() or u.is_stunned(b.step): return false
			u.next_action_step = maxi(b.step,u.next_action_step)+amount
		_: return false
	return true
