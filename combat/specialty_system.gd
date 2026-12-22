class_name AoDSpecialtySystem extends RefCounted
## Deterministic battle-local specialty rules. The four original class IDs
## remain on AoDBattleUnit for animation/role targeting and old skill kits.
## Neither summons nor specialty effects change the deployed board roster.
var _started := false
var profiles: Dictionary = {}
var counts: Array = [{},{}]
var _summons: Array = []
var _claimed_deaths: Dictionary = {}
var _last_tick := -1
var _last_regen_step := 0
var _formation_origins: Dictionary = {}
const FLANK_EXTRA_STEPS := 4
const INTERCEPT_COOLDOWN := 60
const INTERCEPT_LIMIT := 3

func begin(battle:AoDBattle) -> void:
	if _started: return
	_started=true
	_last_regen_step=battle.step
	for side in 2:
		var ids := []
		for u in battle.living_allies(side): ids.append(u.hero_id)
		counts[side]=AoDSpecialtyData.count_for_heroes(ids)
	for u in battle.units:
		_formation_origins[u.uid] = u.pos
		var stats := AoDSpecialtyData.stats(u.hero_id,u.star)
		if stats.is_empty(): continue
		var sid := str(stats["specialty"])
		var tier := AoDSpecialtyData.tier_for_count(int(counts[u.side].get(sid,0)))
		var p := {"id":sid,"tier":tier,"crit_chance":int(stats["crit_chance"]),"crit_damage":int(stats["crit_damage"]),
			"hp_regen":float(stats["hp_regen"]),"mana_regen":float(stats["mana_regen"]),
			"hp_remainder":0.,"mana_remainder":0.,"procs":0,"next_proc":0,"summon_until":0,
			"summon_bonus":0,"corrosion_bonus":0,"transfer_bonus":0,"last_basic":"","last_ability":"","intercepts":0,"next_intercept":0}
		profiles[u.uid]=p
		if tier > 0:
			var synergy: Array = AoDSpecialtyData.SPECIALTIES[sid]["synergy"]
			var value:=float(synergy[tier])
			match str(synergy[0]):
				"armor": u.armor+=int(value)
				"crit": p["crit_chance"]=mini(45,int(p["crit_chance"])+int(value))
				"attack": u.atk+=AoDDefs.pct(u.atk,int(value))
				"mana_regen": p["mana_regen"]=float(p["mana_regen"])+value
				"lifesteal": u.lifesteal+=int(value)
				"health":
					var hp_gain:=AoDDefs.pct(u.max_hp,int(value))
					u.max_hp+=hp_gain
					u.hp+=hp_gain
				"hp_regen": p["hp_regen"]=float(p["hp_regen"])+value
				"crit_damage": p["crit_damage"]=mini(200,int(p["crit_damage"])+int(value))
				"speed": u.interval=maxi(1,roundi(float(u.interval)*(1.-value/100.)))
				"start_mana": u.mana=mini(AoDDefs.MANA_MAX,u.mana+int(value))
				"summon_power": p["summon_bonus"]=int(value)
				"corrosion": p["corrosion_bonus"]=int(value)
				"mana_transfer": p["transfer_bonus"]=int(value)

func profile_for(unit:AoDBattleUnit) -> Dictionary:
	return profiles.get(unit.uid,{}).duplicate(true) if unit!=null else {}

func tier_for(unit:AoDBattleUnit) -> int:
	return int(profiles.get(unit.uid,{}).get("tier",0)) if unit!=null else 0

## Prefer a reachable backline target without jumping over occupied tiles.
## A flank is only chosen when its true BFS cost exceeds the nearest route by
## at most four steps; lock-on in battle prevents oscillation every tick.
func tactical_target(b:AoDBattle,u:AoDBattleUnit,enemies:Array,occupied:Dictionary) -> AoDBattleUnit:
	if str(profiles.get(u.uid,{}).get("id",""))!="asesino": return null
	var dist:=AoDNavigation.reachable_tiles(u.pos,occupied)
	var candidates:=[]
	var nearest:=999
	for e in enemies:
		if e.hp<=0: continue
		var steps:=AoDNavigation.steps_to_range(dist,e.pos,u.range)
		if steps<0: continue
		nearest=mini(nearest,steps)
		var origin:Vector2i=_formation_origins.get(e.uid,e.pos)
		var depth:=origin.y if e.side==AoDDefs.Side.PLAYER else AoDDefs.BOARD_SIZE-1-origin.y
		var ranged:=1 if e.range>=3 else 0
		candidates.append({"unit":e,"steps":steps,"score":depth*2+ranged})
	candidates=candidates.filter(func(c):return int(c["steps"])<=nearest+FLANK_EXTRA_STEPS)
	candidates.sort_custom(func(a,c):
		if a["score"]!=c["score"]: return a["score"]>c["score"]
		if a["steps"]!=c["steps"]: return a["steps"]<c["steps"]
		if a["unit"].hp_pct()!=c["unit"].hp_pct(): return a["unit"].hp_pct()<c["unit"].hp_pct()
		return a["unit"].uid<c["unit"].uid)
	if candidates.is_empty(): return null
	var chosen:AoDBattleUnit=candidates[0]["unit"]
	b._emit("tactical_target",{"source":u.uid,"target":chosen.uid,"strategy":"flank","path_steps":candidates[0]["steps"]})
	return chosen

## Only direct primary basics are redirected. No teleport, second attack,
## extra damage or interception of AoE, skills, status ticks or summons.
## Adjacent living guards may step into the attack animation's reach
## (one-cell tolerance). Cooldown/cap prevents permanent immunity.
func intercept_basic(b:AoDBattle,attacker:AoDBattleUnit,ally:AoDBattleUnit) -> AoDBattleUnit:
	if ally==null or attacker.side==ally.side or str(profiles.get(ally.uid,{}).get("id",""))=="defensor": return ally
	var candidates:=[]
	for guard in b.living_allies(ally.side):
		if guard.uid==ally.uid or guard.hp<=0 or guard.is_stunned(b.step): continue
		var p:Dictionary=profiles.get(guard.uid,{})
		if str(p.get("id",""))!="defensor": continue
		if int(p["intercepts"])>=INTERCEPT_LIMIT or b.step<int(p["next_intercept"]): continue
		if AoDDefs.manhattan(guard.pos,ally.pos)!=1: continue
		if AoDDefs.manhattan(guard.pos,attacker.pos)>attacker.range+1: continue
		candidates.append(guard)
	candidates.sort_custom(func(a,c):
		var da:=AoDDefs.manhattan(a.pos,attacker.pos)
		var dc:=AoDDefs.manhattan(c.pos,attacker.pos)
		if da!=dc: return da<dc
		if a.hp_pct()!=c.hp_pct(): return a.hp_pct()>c.hp_pct()
		return a.uid<c.uid)
	if candidates.is_empty(): return ally
	var guard:AoDBattleUnit=candidates[0]
	var p:Dictionary=profiles[guard.uid]
	p["intercepts"]=int(p["intercepts"])+1
	p["next_intercept"]=b.step+INTERCEPT_COOLDOWN
	b._emit("tactical_intercept",{"source":guard.uid,"target":ally.uid,"attacker":attacker.uid,"remaining":INTERCEPT_LIMIT-int(p["intercepts"])})
	return guard

func before_basic(b:AoDBattle,u:AoDBattleUnit,target:AoDBattleUnit) -> Dictionary:
	if u==null: return {"critical":false,"multiplier":150}
	var gear_crit := u.critical_every>0 and u.basic_count%u.critical_every==0
	var profile:Dictionary = profiles.get(u.uid,{})
	if profile.is_empty(): return {"critical":gear_crit,"multiplier":150}
	# A stable per-event roll, not shared global RNG; replay never depends on
	# render FPS, iteration order, or the number of particles on screen.
	var target_uid:int = target.uid if target!=null else -1
	var roll:=posmod(hash("crit:%d:%d:%d:%d" % [u.uid,target_uid,b.step,u.basic_count]),100)
	return {"critical":gear_crit or roll<int(profile["crit_chance"]),"multiplier":int(profile["crit_damage"])}

func tick(b:AoDBattle) -> void:
	if not _started or b.finished or b.step==_last_tick: return
	_last_tick=b.step
	if b.step-_last_regen_step>=20:
		var cycles:=int((b.step-_last_regen_step)/20.0)
		_last_regen_step+=cycles*20
		for u in b.units:
			if not u.alive or u.hp<=0 or not profiles.has(u.uid): continue
			_regenerate(u,profiles[u.uid],cycles)
	for u in b.units:
		if not u.alive or u.hp<=0 or not profiles.has(u.uid): continue
		var p:Dictionary = profiles[u.uid]
		if p["id"]=="robusto" and int(p["procs"])==0 and u.hp_pct()<=.50:
			p["procs"]=1
			b.add_barrier(u,maxi(1,AoDDefs.pct(u.max_hp,10)),80,u.uid,"specialty_robusto")
			_emit(b,u,u,"fortitude")
	_resolve_summons(b)

func _regenerate(u:AoDBattleUnit,p:Dictionary,cycles:int) -> void:
	# Sub-integer rates accrue at one exact simulation second, then clamp.
	var hp_sum:=float(p["hp_remainder"])+float(u.max_hp)*float(p["hp_regen"])/100.*cycles
	var mana_sum:=float(p["mana_remainder"])+float(p["mana_regen"])*cycles
	var hp_gain:=floori(hp_sum)
	var mana_gain:=floori(mana_sum)
	p["hp_remainder"]=hp_sum-float(hp_gain) if u.hp<u.max_hp else 0.
	p["mana_remainder"]=mana_sum-float(mana_gain) if u.mana<AoDDefs.MANA_MAX else 0.
	var real_heal:=mini(hp_gain,maxi(0,u.max_hp-u.hp))
	u.hp+=real_heal
	u.healing_done+=real_heal
	u.mana=mini(AoDDefs.MANA_MAX,u.mana+mana_gain)

func after_basic(b:AoDBattle,u:AoDBattleUnit,target:AoDBattleUnit,action_key:String,hp_removed:int) -> void:
	if u==null or target==null or not u.alive or u.hp<=0 or not profiles.has(u.uid): return
	var p:Dictionary = profiles[u.uid]
	if p["last_basic"]==action_key: return
	p["last_basic"]=action_key
	var id:=str(p["id"])
	# Basic hooks are per confirmed action, never per projectile/multi-hit.
	if id=="nigromante":
		if hp_removed>0 and target.hp<=0: _claim_death(b,u,target,p,action_key)
		return
	if hp_removed<=0 or int(p["procs"])>=5: return
	var count:=u.basic_count
	match id:
		"guerrero":
			if count%4==0:
				b.add_barrier(u,maxi(1,AoDDefs.pct(u.effective_atk(),30)),40,u.uid,"specialty_guerrero")
				_used(b,u,u,p,"guard")
		"asesino":
			if count%4==0 and int(p["procs"])<3 and target.hp>0 and target.hp_pct()<=.35:
				_bonus_damage(b,u,target,35,action_key+":execute")
				_used(b,u,target,p,"execute")
		"lancero":
			if count%4==0:
				var victim:=_pierced(b,u,target)
				if victim!=null:
					_bonus_damage(b,u,victim,45,action_key+":pierce")
					_used(b,u,victim,p,"pierce")
		"defensor":
			if count%3==0:
				var ally:=_weakest(b,u,false)
				if ally!=null:
					b.add_barrier(ally,maxi(1,AoDDefs.pct(u.effective_atk(),60)),60,u.uid,"specialty_defensor")
					_used(b,u,ally,p,"guard_ally")
		"apoyo":
			if count%3==0:
				var ally:=_weakest(b,u,true)
				if ally!=null:
					b.heal(ally,maxi(1,AoDDefs.pct(u.effective_atk(),60)),u)
					_used(b,u,ally,p,"aid")
		"tirador":
			if count%4==0:
				var victim:=_farthest(b,u,target)
				if victim!=null:
					_bonus_damage(b,u,victim,45,action_key+":volley")
					_used(b,u,victim,p,"volley")
		"duelista":
			if count%3==0 and u.next_action_step>b.step+1:
				u.next_action_step=maxi(b.step+1,u.next_action_step-3)
				_used(b,u,u,p,"tempo")
		"alquimista":
			if count%3==0 and target.hp>0:
				# Reserved negative source avoids shortening the existing kit's
				# armor debuff from the actual hero UID.
				b.debuff_armor(target,7+int(p["corrosion_bonus"]),60,-1000-u.uid)
				_used(b,u,target,p,"corrosion")

func after_ability(b:AoDBattle,u:AoDBattleUnit,target:AoDBattleUnit,action_key:String,slot:int) -> void:
	if u==null or target==null or not u.alive or u.hp<=0 or not profiles.has(u.uid): return
	var p:Dictionary = profiles[u.uid]
	if p["last_ability"]==action_key: return
	p["last_ability"]=action_key
	var id:=str(p["id"])
	match id:
		"mago":
			if target.side!=u.side and int(p["procs"])<3:
				u.mana=mini(AoDDefs.MANA_MAX,u.mana+8)
				var adjacent:=_adjacent(b,u,target)
				if adjacent!=null:
					_bonus_damage(b,u,adjacent,25,action_key+":echo")
				_used(b,u,adjacent if adjacent!=null else u,p,"spell_echo")
		"nigromante":
			# Only a direct kill attributable to this caster opens the grave;
			# inspect the final damage event of the round step, never resurrect.
			for victim in b.units:
				if victim.side==u.side or victim.hp>0 or not victim.alive: continue
				if _last_damage_source(b,victim.uid)==u.uid:
					_claim_death(b,u,victim,p,action_key)
		"controlador":
			if target.side!=u.side and target.hp>0 and not target.is_stunned(b.step) and int(p["procs"])<2 and b.step>=int(p["next_proc"]):
				b.stun(target,8,u.uid)
				p["next_proc"]=b.step+80
				_used(b,u,target,p,"binding")
		"invocador":
			if slot<2 and int(p["procs"])<2 and b.step>=int(p["summon_until"]):
				p["summon_until"]=b.step+40
				p["procs"]=int(p["procs"])+1
				var power:=35+int(p["summon_bonus"])
				_summons.append({"uid":u.uid,"due":b.step+20,"power":power,"kind":"sentinel","key":action_key+":sentinel1"})
				_summons.append({"uid":u.uid,"due":b.step+40,"power":power,"kind":"sentinel","key":action_key+":sentinel2"})
				_emit(b,u,u,"summon",true)
		"mistico":
			if int(p["procs"])<4:
				var ally:=_mana_ally(b,u)
				if ally!=null:
					ally.mana=mini(AoDDefs.MANA_MAX,ally.mana+12+int(p["transfer_bonus"]))
					_used(b,u,ally,p,"mana_transfer")

func _used(b:AoDBattle,u:AoDBattleUnit,target:AoDBattleUnit,p:Dictionary,kind:String) -> void:
	p["procs"]=int(p["procs"])+1
	_emit(b,u,target,kind)

func _emit(b:AoDBattle,u:AoDBattleUnit,target:AoDBattleUnit,kind:String,summon:bool=false) -> void:
	b._emit("specialty_summon" if summon else "specialty_proc",{"source":u.uid,"target":target.uid,
		"specialty_id":str(profiles[u.uid]["id"]),"kind":kind,"temporary":summon})

func _bonus_damage(b:AoDBattle,u:AoDBattleUnit,target:AoDBattleUnit,pct:int,key:String) -> int:
	if target==null or not target.alive or target.hp<=0: return 0
	# Standard armor/barriers/damage accounting; this does not recursively
	# produce an additional attack action, passive, pact charge or Link charge.
	return b.apply_damage(u,target,maxi(1,AoDDefs.pct(u.effective_atk(),pct)),key,"specialty")

func _last_damage_source(b:AoDBattle,target_uid:int) -> int:
	for i in range(b.events.size()-1,-1,-1):
		var ev:Dictionary=b.events[i]
		if int(ev.get("step",0))!=b.step: break
		if ev.get("type","")=="damage" and int(ev.get("target",-1))==target_uid and int(ev.get("hp_removed",0))>0:
			return int(ev.get("source",-1))
	return -1

func _claim_death(b:AoDBattle,u:AoDBattleUnit,target:AoDBattleUnit,p:Dictionary,key:String) -> void:
	if int(p["procs"])>=2 or _claimed_deaths.has(target.uid): return
	_claimed_deaths[target.uid]=true
	p["procs"]=int(p["procs"])+1
	_summons.append({"uid":u.uid,"due":b.step+20,"power":40,"kind":"soul","key":key+":soul"})
	_emit(b,u,target,"soul_echo",true)

func _resolve_summons(b:AoDBattle) -> void:
	var kept := []
	for echo in _summons:
		if int(echo["due"])>b.step:
			kept.append(echo)
			continue
		var u:=b.find_unit(int(echo["uid"]))
		if u==null or not u.alive or u.hp<=0: continue
		var victim:=_nearest(b,u)
		if victim==null: continue
		var removed:=_bonus_damage(b,u,victim,int(echo["power"]),str(echo["key"]))
		if str(echo["kind"])=="soul" and removed>0:
			b.heal(u,AoDDefs.pct(removed,30),u)
		_emit(b,u,victim,"summon_hit")
	_summons=kept

func _weakest(b:AoDBattle,u:AoDBattleUnit,injured:bool) -> AoDBattleUnit:
	var out:=b.living_allies(u.side).filter(func(v):return v.hp>0 and (not injured or v.hp<v.max_hp))
	out.sort_custom(func(a,c):return a.hp_pct()<c.hp_pct() or (a.hp_pct()==c.hp_pct() and a.uid<c.uid))
	return out[0] if not out.is_empty() else null

func _nearest(b:AoDBattle,u:AoDBattleUnit) -> AoDBattleUnit:
	var out:=b.living_enemies(u.side).filter(func(v):return v.hp>0 and AoDDefs.manhattan(v.pos,u.pos)<=u.range+1)
	out.sort_custom(func(a,c):
		var da:=AoDDefs.manhattan(a.pos,u.pos)
		var dc:=AoDDefs.manhattan(c.pos,u.pos)
		return da<dc or (da==dc and a.uid<c.uid))
	return out[0] if not out.is_empty() else null

func _farthest(b:AoDBattle,u:AoDBattleUnit,primary:AoDBattleUnit) -> AoDBattleUnit:
	var out:=b.living_enemies(u.side).filter(func(v):return v.uid!=primary.uid and v.hp>0 and AoDDefs.manhattan(v.pos,u.pos)<=u.range)
	out.sort_custom(func(a,c):
		var da:=AoDDefs.manhattan(a.pos,u.pos)
		var dc:=AoDDefs.manhattan(c.pos,u.pos)
		return da>dc or (da==dc and a.uid<c.uid))
	return out[0] if not out.is_empty() else null

func _adjacent(b:AoDBattle,u:AoDBattleUnit,primary:AoDBattleUnit) -> AoDBattleUnit:
	var out:=b.living_enemies(u.side).filter(func(v):return v.uid!=primary.uid and v.hp>0 and AoDDefs.manhattan(v.pos,primary.pos)<=1)
	out.sort_custom(func(a,c):return a.uid<c.uid)
	return out[0] if not out.is_empty() else null

func _pierced(b:AoDBattle,u:AoDBattleUnit,primary:AoDBattleUnit) -> AoDBattleUnit:
	var delta:=primary.pos-u.pos
	if delta==Vector2i.ZERO or (delta.x!=0 and delta.y!=0) or AoDDefs.manhattan(u.pos,primary.pos)>u.range: return null
	var dir:=Vector2i(signi(delta.x),signi(delta.y))
	# The entire thrust must be an unobstructed orthogonal line.
	var t:=u.pos+dir
	while t!=primary.pos:
		for blocker in b.living_units():
			if blocker.pos==t and blocker.hp>0: return null
		t+=dir
	var behind:=primary.pos+dir
	for victim in b.living_enemies(u.side):
		if victim.pos==behind and victim.hp>0: return victim
	return null

func _mana_ally(b:AoDBattle,u:AoDBattleUnit) -> AoDBattleUnit:
	var out:=b.living_allies(u.side).filter(func(v):return v.uid!=u.uid and v.hp>0 and v.mana<AoDDefs.MANA_MAX)
	out.sort_custom(func(a,c):return a.mana>c.mana or (a.mana==c.mana and a.uid<c.uid))
	return out[0] if not out.is_empty() else null
