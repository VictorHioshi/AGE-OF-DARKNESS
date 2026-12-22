class_name AoDBattleReport
## Read-only explanation of the actual combat, not an estimate from stats.
## Shield attribution credits the source that supplied absorbed protection;
## overlapping stuns credit only their new contribution and stop at death or cleanse.
static func build(b: AoDBattle) -> Array:
	var rows: Dictionary = {}
	for u in b.units:
		rows[u.uid] = {"uid":u.uid,"hero_id":u.hero_id,"star":u.star,"side":u.side,"damage":u.damage_done,"healing":u.healing_done,"shield":0,"control":0.0,"received":u.damage_taken}
	var periods := {}
	for ev in b.events:
		var source := int(ev.get("source",-1))
		var target := int(ev.get("target",-1))
		var tick := int(ev.get("step",0))
		match str(ev.get("type","")):
			"shield_absorbed":
				if rows.has(source): rows[source]["shield"] += int(ev.get("amount",0))
			"stun":
				if not periods.has(target): periods[target] = []
				var until := mini(b.step,int(ev.get("until",tick)))
				# The existing intervals include all sources (also commanders).
				var occupied := tick
				for period in periods[target]:
					occupied = maxi(occupied,int(period["end"]))
				if until>occupied:
					periods[target].append({"source":source,"start":occupied,"end":until})
			"death","stun_cleared":
				var victim := source if ev["type"]=="death" else target
				for period in periods.get(victim,[]):
					period["end"]=mini(int(period["end"]),tick)
	for list in periods.values():
		for period in list:
			var source := int(period["source"])
			if rows.has(source):
				rows[source]["control"] += maxf(0.0,float(int(period["end"])-int(period["start"])) / AoDDefs.STEPS_PER_SECOND)
	var result: Array = rows.values()
	result.sort_custom(func(a,c):
		if a["side"] != c["side"]: return a["side"] < c["side"]
		var av: int = int(a["damage"])+int(a["healing"])+int(a["shield"])
		var cv: int = int(c["damage"])+int(c["healing"])+int(c["shield"])
		return av>cv or (av==cv and int(a["uid"])<int(c["uid"])))
	return result
