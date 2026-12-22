extends RefCounted
## Data completeness, bounded effects, actual battle support and deterministic targeting.
const Kit = preload("res://tests/cases/test_helpers.gd")
var suite_name := "Capitanes"
var passed := 0
var failed := 0
var messages: Array = []

func check(condition:bool, message:String) -> void:
	if condition: passed += 1
	else:
		failed += 1
		messages.append(message)

func _battle() -> AoDBattle:
	return AoDBattle.create_from_snapshot(Kit.make_snapshot([
		Kit.spec("iori",1,1,4),Kit.spec("yura",1,2,4),Kit.spec("veyra",1,3,5),Kit.spec("sena",1,4,5)
	],[
		Kit.spec("iori",1,1,3),Kit.spec("yura",1,2,3),Kit.spec("veyra",1,3,2),Kit.spec("sena",1,4,2)
	]))

func _state(b:AoDBattle) -> String:
	var signature := []
	for u in b.units:
		signature.append([u.uid,u.hp,u.max_hp,u.atk,u.armor,u.interval,u.mana,u.next_action_step,u.barrier_total(),u.stuns.size(),u.burns.size(),u.atk_debuffs.size(),u.armor_debuffs.size()])
	return str(signature)

func _prepare_ex(b:AoDBattle) -> void:
	b.step = AoDCaptainData.EX_TRIGGER_STEP-1
	for u in b.units:
		u.hp = roundi(float(u.max_hp)*.55)
		u.mana = 45+u.uid
		u.next_action_step = b.step+20
		u.burns = [{"source":-999,"power":5,"until":b.step+90,"next":b.step+20}]
		u.atk_debuffs = [{"source":-999,"pct":10,"expires":b.step+90}]
		u.armor_debuffs = [{"source":-999,"amount":10,"expires":b.step+90}]
		# One stunned unit per team; tempo targets remain available.
		if u.class_id == "guardian":
			u.stuns = [{"source":-999,"until":b.step+14}]

func run() -> Dictionary:
	var ids := AoDCaptainData.ids()
	check(ids.size()==36,"The roster must contain 36 commanders")
	var unique_ids := {}
	var unique_ex := {}
	var factions := {}
	for id in ids:
		var cap := AoDCaptainData.get_captain(id)
		unique_ids[id] = true
		unique_ex[cap["fx"]] = true
		factions[cap["faction"]] = true
		check(not str(cap["name"]).is_empty() and not str(cap["passive_desc"]).is_empty() and not str(cap["ex_desc"]).is_empty(),id+" missing description")
		var bounded := true
		for op in cap["passive"]+cap["ex"]:
			bounded = bounded and int(op[2]) >= 1 and int(op[2]) <= 3 and int(op[4]) <= 23 and int(op[5]) <= 80
		check(bounded,id+" exceeds effect limits")
		var b := _battle()
		var system := AoDCaptainSystem.new()
		var before := _state(b)
		system.begin(b,[id,""])
		check(_state(b)!=before,id+" opening does not change anything")
		check(Kit.find_events(b.events,"captain_support").size()==1,id+" opening event absent")
		var once := _state(b)
		system.begin(b,[id,""])
		check(_state(b)==once,id+" opening applied twice")
		_prepare_ex(b)
		system.tick(b)
		check(Kit.find_events(b.events,"captain_ex").is_empty(),id+" premature EX")
		b.step += 1
		before = _state(b)
		system.tick(b)
		var ex_events := Kit.find_events(b.events,"captain_ex")
		check(ex_events.size()==1,id+" EX event absent/duplicate")
		check(_state(b)!=before,id+" EX has no gameplay effect")
		check(not ex_events.is_empty() and not ex_events[0]["successful"].is_empty(),id+" EX affected no units")
		once = _state(b)
		b.step += 1
		system.tick(b)
		check(_state(b)==once and Kit.find_events(b.events,"captain_ex").size()==1,id+" EX repeated")
		var safe := b.units.size()==8
		for u in b.units:
			safe = safe and u.hp>=0 and u.hp<=u.max_hp and u.mana>=0 and u.mana<=100 and u.damage_done==0 and u.damage_taken==0
		check(safe,id+" invalid health/mana/damage/unit count")
	check(unique_ids.size()==36 and unique_ex.size()==36,"IDs/EX designs must be unique")
	check(factions.size()==AoDHeroData.EXPANSION_FACTIONS.size(),"Faction coverage missing")
	check(AoDCaptainData.get_captain("does_not_exist").is_empty(),"Invalid ID accepted")
	check(AoDCaptainData.pick(81)==AoDCaptainData.pick(81),"Bot pick is not deterministic")
	var first := AoDCaptainData.pick(81)
	check(AoDCaptainData.pick(81,first)!=first,"Bot exclusion failed")
	var b1 := _battle()
	var b2 := _battle()
	var sys1 := AoDCaptainSystem.new()
	var sys2 := AoDCaptainSystem.new()
	sys1.begin(b1,["vaelmar","ysendra"])
	sys2.begin(b2,["vaelmar","ysendra"])
	_prepare_ex(b1)
	_prepare_ex(b2)
	b1.step += 1
	b2.step += 1
	sys1.tick(b1)
	sys2.tick(b2)
	check(_state(b1)==_state(b2) and str(b1.events)==str(b2.events),"Deterministic captain events differ")
	var defeated := _battle()
	var sys3 := AoDCaptainSystem.new()
	sys3.begin(defeated,["vaelmar","ysendra"])
	for u in defeated.units:
		if u.side == 1: u.alive=false;u.hp=0
	defeated.step=AoDCaptainData.EX_TRIGGER_STEP
	sys3.tick(defeated)
	check(Kit.find_events(defeated.events,"captain_ex").is_empty(),"EX fired on defeated enemy army")
	return {"passed":passed,"failed":failed,"messages":messages}
