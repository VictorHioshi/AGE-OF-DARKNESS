extends RefCounted
var suite_name := "Draft de bendiciones"
var passed := 0
var failed := 0
var messages: Array = []

func _check(ok: bool, detail: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		messages.append(detail)

func _match(seed: int = 808) -> AoDMatch:
	return AoDMatch.create_new(seed,AoDDefs.Mode.EXPANSION)

func _offer_draft(m: AoDMatch, id: String, additions: Dictionary = {}) -> Dictionary:
	var offer: Dictionary = AoDCardData.CARDS[id].duplicate(true)
	offer["id"] = id
	offer.merge(additions,true)
	offer["description"] = AoDCardData.description(offer)
	return {"stage":int((m.round_number - 1) / 6)+1,"actor":0,"refreshes":0,"picked":"","offers":[offer]}

func _add(m: AoDMatch,id: String,stars: int = 1) -> AoDUnit:
	var p: AoDPlayerState = m.players[0]
	var u := AoDUnit.new(m.next_uid,id)
	m.next_uid += 1
	u.star = stars
	u.copies = AoDDefs.STAR_COPIES[stars-1]
	u.purchase_cost = AoDHeroData.cost_of(id,true)
	u.bench_index = AoDBoard.first_free_bench(p.bench)
	p.bench[u.bench_index] = u
	return u

func run() -> Dictionary:
	passed = 0
	failed = 0
	messages.clear()
	var prior_ex := -1
	for stage in range(1,9):
		var odds := AoDCardData.odds(stage)
		var total := 0
		for n in odds: total += int(n)
		_check(total == 100 and int(odds[3]) >= prior_ex,"probabilidades inválidas etapa %d" % stage)
		prior_ex = int(odds[3])
	var m := _match()
	var twin := _match()
	for stage in [1,2,3,4]:
		m.round_number = (stage-1)*6+1
		twin.round_number = m.round_number
		var draft := AoDCardSystem.open(m,0,stage)
		var replay := AoDCardSystem.open(twin,0,stage)
		_check(draft == replay,"ofertas no deterministas")
		_check(AoDCardSystem.pending(draft) and draft["offers"].size()==4,"ofertas iniciales incompletas")
		for attempt in range(5):
			var ids := []
			for offer in draft["offers"]:
				ids.append(offer["id"])
				if str(offer["kind"]) == "hero":
					_check(AoDHeroData.faction_of(str(offer["hero_id"])) in m.expansion_factions,"héroe fuera de rotación")
				elif str(offer["kind"]) in ["equip","upgrade"]:
					_check(not AoDEquipment.item(str(offer["item_id"])).is_empty(),"equipo desconocido")
			var unique := {}
			for key in ids: unique[key] = true
			_check(ids.size()==4 and unique.size()==4,"cartas duplicadas")
			if attempt < 4:
				var result := AoDCardSystem.refresh(m,0,draft)
				var result2 := AoDCardSystem.refresh(twin,0,replay)
				_check(result["ok"] and result2["ok"] and draft==replay,"renovación no determinista")
				var no_repeat := true
				for offer in draft["offers"]:
					if offer["id"] in ids: no_repeat = false
				_check(no_repeat,"renovación repite oferta inmediata")
		var snapshot := JSON.stringify(draft)
		_check(not AoDCardSystem.refresh(m,0,draft)["ok"] and JSON.stringify(draft)==snapshot,"quinta renovación aceptada")
		_check(not AoDCardSystem.pick(m,1,draft,str(draft["offers"][0]["id"]))["ok"],"otro actor roba carta")
		_check(not AoDCardSystem.pick(m,0,draft,"missing")["ok"],"carta inexistente aceptada")
		var chosen := AoDCardSystem.choose_bot(m,0,draft)
		_check(not chosen.is_empty() and AoDCardSystem.pick(m,0,draft,chosen)["ok"],"selección válida rechazada")
		_check(not AoDCardSystem.pending(draft) and not AoDCardSystem.pick(m,0,draft,chosen)["ok"],"elección repetida")
	var p: AoDPlayerState
	m = _match()
	p = m.players[0]
	var old_gold := p.gold
	_check(AoDCardSystem.pick(m,0,_offer_draft(m,"rare_coins"),"rare_coins")["ok"] and p.gold == old_gold + 4,"oro no aplicado")
	_check(AoDCardSystem.pick(m,0,_offer_draft(m,"rare_exp"),"rare_exp")["ok"] and p.level>AoDDefs.START_LEVEL,"EXP no sube nivel")
	p.level = AoDDefs.level_cap(AoDDefs.Mode.EXPANSION)
	old_gold = p.gold
	AoDCardSystem.pick(m,0,_offer_draft(m,"rare_exp"),"rare_exp")
	_check(p.gold == old_gold + 4,"EXP máxima sin oro sustituto")
	p.hp = 91
	AoDCardSystem.pick(m,0,_offer_draft(m,"epic_heal"),"epic_heal")
	_check(p.hp == AoDDefs.START_HP,"curación no respeta límite")
	old_gold = p.gold
	AoDCardSystem.pick(m,0,_offer_draft(m,"epic_heal"),"epic_heal")
	_check(p.gold == old_gold + 4,"curación completa sin sustituto")
	# Exact hero identity, two-star copies and a full bench merging safely.
	m = _match()
	p = m.players[0]
	var heroes := AoDHeroData.heroes_of_cost(2,true,m.expansion_factions)
	var id := str(heroes[0])
	var offer := _offer_draft(m,"immortal_pair",{"hero_id":id,"fallback":4})
	AoDCardSystem.pick(m,0,offer,"immortal_pair")
	_check(p.all_units().size()==1 and p.all_units()[0].hero_id==id and p.all_units()[0].star==2 and p.all_units()[0].copies==3,"héroe 2 estrellas inválido")
	m = _match()
	p = m.players[0]
	_add(m,id); _add(m,id)
	for other in heroes.slice(1,7): _add(m,str(other))
	_check(p.free_bench_slots()==0," preparación de reserva llena inválida")
	var first := AoDCardSystem.pick(m,0,_offer_draft(m,"rare_hero",{"hero_id":id,"fallback":2}),"rare_hero")
	_check(first["ok"] and p.bench.size()==AoDDefs.BENCH_SIZE and p.free_bench_slots()>0 and p.all_units().any(func(u):return u.hero_id==id and u.star==2),"reserva llena no fusiona")
	while p.free_bench_slots()>0: _add(m,str(heroes.back()))
	var unowned := str(heroes[8])
	old_gold = p.gold
	AoDCardSystem.pick(m,0,_offer_draft(m,"rare_hero",{"hero_id":unowned,"fallback":2}),"rare_hero")
	_check(p.gold==old_gold+2 and p.free_bench_slots()==0 and p.bench.size()==AoDDefs.BENCH_SIZE,"reserva llena sin fusión no compensa")
	m = _match()
	p = m.players[0]
	var u := _add(m,id)
	AoDCardSystem.pick(m,0,_offer_draft(m,"rare_equip",{"item_id":"blade"}),"rare_equip")
	_check(u.equipment == ["blade"],"equipo gratis no aplicado")
	AoDCardSystem.pick(m,0,_offer_draft(m,"epic_upgrade",{"item_id":"abyss"}),"epic_upgrade")
	_check(u.equipment == ["thunder"],"mejora común no aplicada")
	u.equipment = ["thunder","abyss","infernal"]
	old_gold = p.gold
	AoDCardSystem.pick(m,0,_offer_draft(m,"ex_equip",{"item_id":"eclipse"}),"ex_equip")
	_check(p.gold==old_gold and u.equipment.size()==3 and "eclipse" in p.armory,"equipo lleno no guarda en armería")
	var old_shop_seed := p.shop_seed_state
	AoDCardSystem.pick(m,0,_offer_draft(m,"rare_trade"),"rare_trade")
	_check(p.shop.size()==AoDDefs.SHOP_SIZE and p.shop_seed_state!=old_shop_seed,"renovación gratuita no aplicada")
	_check(AoDCardSystem.open(AoDMatch.create_new(808),0,1).is_empty(),"draft activado en modo clásico")
	return {"passed":passed,"failed":failed,"messages":messages}
