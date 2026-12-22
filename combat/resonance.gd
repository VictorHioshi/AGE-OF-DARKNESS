class_name AoDResonance
## Links are chosen deterministically from the initial orthogonally adjacent
## formation. Each hero can participate in one pair. Both must land two actions.
const ELEMENTS := {"yura":"fuego","iori":"tierra","veyra":"oscuridad","kael":"oscuridad","sena":"agua","ruen":"viento","airi":"trueno","orien":"luz","nami":"agua","sair":"hielo","rika":"trueno","eiden":"fuego"}
const COLORS := {"fuego":"#ff7040","tierra":"#d8a76b","oscuridad":"#a78bfa","agua":"#63c5ff","viento":"#87e3bb","trueno":"#e9d05c","luz":"#fff4ab","hielo":"#9de4ff"}
const RECIPES := {
	"agua+trueno": {"name":"Dragón de la Tempestad","desc":"Rayo en cadena sobre hasta 3 enemigos mojados","color":"#70dfff"},
	"fuego+viento": {"name":"Huracán Infernal","desc":"Tornado y quemadura en área","color":"#ff8850"},
	"agua+hielo": {"name":"Prisión Glacial","desc":"Congela a enemigos cercanos","color":"#a1e5ff"},
	"fuego+oscuridad": {"name":"Llamas del Abismo","desc":"Quemadura y -20% ATQ","color":"#d16bfb"},
	"agua+luz": {"name":"Santuario Divino","desc":"Cura y protege a 3 aliados","color":"#ffe79a"},
	"trueno+viento": {"name":"Juicio Celeste","desc":"Tormenta eléctrica en área","color":"#dfdf79"},
	"fuego+tierra": {"name":"Cataclismo Volcánico","desc":"Erupción y aturdimiento","color":"#ff9750"},
	"luz+oscuridad": {"name":"Eclipse Absoluto","desc":"Explosión dual en área","color":"#f0b9ff"},
	"hielo+trueno": {"name":"Ruptura Cristalina","desc":"Daño y -18 de armadura","color":"#ace7ff"},
}
static func element(hero: String) -> String:
	return ELEMENTS.get(hero,AoDHeroData.hero(hero).get("elemento",""))
static func key_for(a: String,b: String) -> String:
	var keys := [element(a),element(b)]
	keys.sort()
	return "+".join(keys)
static func recipe_for(a: String,b: String) -> Dictionary:
	return RECIPES.get(key_for(a,b),{})
static func pairs_for(units: Array) -> Array:
	var sorted := units.duplicate()
	sorted.sort_custom(func(a,b): return a.uid < b.uid)
	var used := {}
	var pairs := []
	for a in sorted:
		if used.has(a.uid):
			continue
		for b in sorted:
			if a.uid == b.uid or used.has(b.uid):
				continue
			var apos: Vector2i = a.pos if a is AoDBattleUnit else a.board_pos
			var bpos: Vector2i = b.pos if b is AoDBattleUnit else b.board_pos
			var key := key_for(a.hero_id,b.hero_id)
			if AoDDefs.manhattan(apos,bpos) != 1 or not RECIPES.has(key):
				continue
			used[a.uid] = true
			used[b.uid] = true
			pairs.append({"a":a.uid,"b":b.uid,"key":key,"energy":0,"hits_a":0,"hits_b":0,"used":false})
			break
	return pairs

static func execute(battle: AoDBattle, a: AoDBattleUnit,b: AoDBattleUnit,key: String) -> void:
	var enemies := battle.living_enemies(a.side)
	enemies = enemies.filter(func(e): return e.hp > 0)
	enemies.sort_custom(func(x,y):
		var dx := mini(AoDDefs.manhattan(x.pos,a.pos),AoDDefs.manhattan(x.pos,b.pos))
		var dy := mini(AoDDefs.manhattan(y.pos,a.pos),AoDDefs.manhattan(y.pos,b.pos))
		return dx < dy or (dx == dy and x.uid < y.uid))
	if enemies.is_empty():
		return
	var primary: AoDBattleUnit = enemies[0]
	var power := int((a.effective_atk()+b.effective_atk())/2)
	var action := "link:%d:%d:%d" % [a.uid,b.uid,battle.step]
	var targets := []
	if key == "agua+luz":
		targets = battle.living_allies(a.side).filter(func(u): return u.hp>0)
		targets.sort_custom(func(x,y): return x.hp_pct() < y.hp_pct() or (x.hp_pct() == y.hp_pct() and x.uid < y.uid))
		targets = targets.slice(0,3)
		for u in targets:
			battle.heal(u,AoDDefs.pct(power,110),a)
			battle.add_barrier(u,AoDDefs.pct(power,70),60,a.uid,"resonance")
	else:
		if key == "agua+trueno":
			# Water wets the closest three victims before the electrical discharge.
			targets = enemies.slice(0,3)
			for u in targets:
				u.wet_until = battle.step+80
		else:
			targets = enemies.filter(func(u): return AoDDefs.manhattan(u.pos,primary.pos)<=2).slice(0,4)
		var pct := 125 if key == "luz+oscuridad" else 95
		for u in targets:
			if key == "agua+trueno":
				pct = 115 if u.wet_until > battle.step else 80
			battle.apply_damage(a,u,AoDDefs.pct(power,pct),action,"link")
			if u.hp <= 0: continue
			match key:
				"fuego+viento","fuego+oscuridad":
					u.burns.append({"source":a.uid,"power":AoDDefs.pct(power,30),"next":battle.step+20,"until":battle.step+60})
					if key == "fuego+oscuridad": battle.debuff_atk(u,20,60,a.uid)
				"agua+hielo":
					u.frozen_until=battle.step+24
					battle.stun(u,24,a.uid)
				"fuego+tierra": battle.stun(u,16,a.uid)
				"hielo+trueno": battle.debuff_armor(u,18,80,a.uid)
				"trueno+viento": battle.stun(u,8,a.uid)
	battle._emit("link_skill",{"source":a.uid,"partner":b.uid,"side":a.side,"key":key,"name":RECIPES[key]["name"],"color":RECIPES[key]["color"],"targets":targets.map(func(u): return u.uid)})
