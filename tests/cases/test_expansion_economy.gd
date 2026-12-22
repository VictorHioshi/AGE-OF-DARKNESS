extends RefCounted
const Kit = preload("res://tests/cases/test_helpers.gd")
var suite_name := "Economía de expansión y equilibrio"
func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages := []
	var checks := []
	for level in range(2,12):
		checks.append(AoDDefs.xp_needed(level,AoDDefs.Mode.EXPANSION)>0)
		var total := 0
		for odd in AoDDefs.EXPANSION_SHOP_ODDS[level]: total += odd
		checks.append(total == 100)
	checks.append(AoDDefs.level_cap(AoDDefs.Mode.EXPANSION)==12)
	checks.append(AoDDefs.level_cap(AoDDefs.Mode.NORMAL)==8)
	for round in [1,7,13,19]:
		checks.append(AoDDefs.wave(round)==1)
		checks.append(AoDDefs.expansion_income(round,50,false,0)>=AoDDefs.expansion_income(1,50,false,0))
	var preferred := ["abisal","celestial","espectral","draconico","astral","arcano"]
	var match_seed := AoDMatch.create_new(100,AoDDefs.Mode.EXPANSION,preferred)
	checks.append(match_seed.expansion_factions==preferred)
	checks.append(AoDMatch.create_new(100,AoDDefs.Mode.EXPANSION,["abisal","abisal","bad"]).expansion_factions.size()==6)
	checks.append(AoDMatch.from_dict(match_seed.to_dict()).preferred_factions==preferred)
	AoDPhases.start_match(match_seed)
	checks.append(match_seed.pending_card(0))
	for refresh in 4:
		Kit.cmd(match_seed,0,"card_refresh")
		for offer in match_seed.card_drafts[0]["offers"]:
			checks.append(offer["rarity"] not in ["Inmortal","EX"])
	Kit.cmd(match_seed,0,"card_pick",{"card_id":match_seed.card_drafts[0]["offers"][0]["id"]})
	checks.append(not match_seed.pending_card(0))
	AoDPhases.open_next_round(match_seed)
	checks.append(not match_seed.pending_card(0))
	match_seed.round_number = 6
	AoDPhases.open_next_round(match_seed)
	checks.append(match_seed.pending_card(0) and int(match_seed.card_drafts[0]["stage"])==2)
	var leveler := AoDPlayerState.new()
	leveler.xp = 1000
	AoDCommands.apply_level_ups(leveler,true)
	checks.append(leveler.level==12 and leveler.xp==0)
	for i in checks.size():
		if checks[i]: passed+=1
		else: failed+=1;messages.append("regla %d"%i)
	var rounds_sum := 0
	var stage3 := 0
	var wins := [0,0,0]
	var max_level := 0
	# Small deterministic mirrored-bot soak through the real new systems.
	for i in 24:
		var seed_value := 2027+i*21
		var m := AoDMatch.create_new(seed_value,AoDDefs.Mode.EXPANSION,preferred.slice(0,i%7))
		AoDPhases.start_match(m)
		var bots := [AoDBot.new(seed_value+7,0),AoDBot.new(seed_value+13,1)]
		var healthy := true
		while not m.match_over and m.round_number <= AoDDefs.EXPANSION_MAX_ROUNDS:
			for side in 2:
				bots[side].act(m)
				var p: AoDPlayerState = m.players[side]
				healthy = healthy and not m.pending_card(side) and p.gold>=0 and p.level<=12 and p.board.size()<=p.level
				for u in p.deployed_units():
					healthy = healthy and AoDDefs.row_for_side(side,u.board_pos.y) and m.expansion_factions.has(AoDHeroData.faction_of(u.hero_id))
				max_level = maxi(max_level,p.level)
			AoDPhases.lock_formation(m)
			if m.battle_snapshot.is_empty():
				healthy = false
				break
			var b := AoDBattle.create_from_snapshot(m.battle_snapshot)
			AoDPhases.resolve_round(m,b.run())
			if not m.match_over: AoDPhases.open_next_round(m)
		if healthy and m.match_over:
			passed += 1
			rounds_sum += m.round_number
			if m.round_number>=13: stage3+=1
			wins[clampi(m.winner,0,2)]+=1
		else:
			failed += 1
			messages.append("partida inválida semilla %d"%seed_value)
	print("Expansión 24 simulaciones · rondas medias ",rounds_sum/24.0," · llegaron etapa 3: ",stage3," · victorias ",wins," · máximo nivel IA ",max_level)
	return {"passed":passed,"failed":failed,"messages":messages}
