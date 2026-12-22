extends RefCounted
const Kit=preload("res://tests/cases/test_helpers.gd")
var suite_name:="Posicionamiento táctico"
var passed:=0
var failed:=0
var messages:Array=[]
func check(value:bool,msg:String)->void:
	if value: passed+=1
	else: failed+=1; messages.append(msg)
func fixture(a:Array,e:Array,expanded:bool=true)->AoDBattle:
	var snap:=Kit.make_snapshot(a,e)
	snap["expanded_kits"]=expanded
	var b:=AoDBattle.create_from_snapshot(snap)
	for u in b.units:
		u.next_action_step=999
		u.mana=0
		u.barriers.clear()
	b.units[0].next_action_step=0
	return b
func advance(b:AoDBattle,n:int)->void:
	for i in n:
		if not b.finished: b.step_once()
func first(b:AoDBattle,kind:String,source:int)->Dictionary:
	var list:=Kit.find_events(b.events,kind,source)
	return list[0] if not list.is_empty() else {}
func run()->Dictionary:
	# Actual decision/movement/impact loop; freeze opposing units solely to
	# isolate formations in these deterministic scenarios.
	var a:=[Kit.spec("rika",1,3,4)]
	var e:=[Kit.spec("yura",1,3,3),Kit.spec("veyra",1,3,1)]
	var b:=fixture(a,e)
	advance(b,28)
	check(int(first(b,"tactical_target",1).get("target",-1))==3,"Assassin did not prefer reachable rear")
	check(int(first(b,"action_start",1).get("target",-1))==3,"Assassin never attacked rear")
	var prev:=Vector2i(3,4)
	for event in Kit.find_events(b.events,"move",1):
		var next:=Vector2i(event.x,event.y)
		check(AoDDefs.manhattan(prev,next)==1 and next!=Vector2i(3,3) and next!=Vector2i(3,1),"Assassin teleported/overlapped")
		prev=next
	var again:=fixture(a,e)
	advance(again,28)
	check(b.events==again.events,"Tactical movement not deterministic")
	var classic:=fixture(a,e,false)
	advance(classic,28)
	check(first(classic,"tactical_target",1).is_empty() and int(first(classic,"action_start",1).get("target",-1))==2,"Classic target selection changed")
	var distant:=fixture(a,[Kit.spec("yura",1,3,3),Kit.spec("veyra",1,7,0)])
	advance(distant,3)
	check(int(first(distant,"action_start",1).get("target",-1))==2,"Assassin chased distant target beyond flank budget")
	# A completely blocked route to a corner backline cannot be selected.
	var blocked:=fixture([Kit.spec("rika",1,3,4)],[Kit.spec("yura",1,3,3),Kit.spec("veyra",1,0,0),Kit.spec("yura",1,1,0),Kit.spec("yura",1,0,1)])
	advance(blocked,3)
	check(int(first(blocked,"action_start",1).get("target",-1))==2,"Assassin chose unreachable corner")
	# Guard intercepts an actual primary basic, no HP damage to protected ally.
	var guard:=fixture([Kit.spec("yura",1,3,4)],[Kit.spec("veyra",1,3,3),Kit.spec("iori",1,4,3)])
	guard.units[1].max_hp=100000
	guard.units[1].hp=100000
	guard.units[2].max_hp=100000
	guard.units[2].hp=100000
	guard.units[0].interval=12
	advance(guard,180)
	var interceptions:=Kit.find_events(guard.events,"tactical_intercept",3)
	check(interceptions.size()==3,"Guard cooldown/cap wrong: "+str(interceptions.size()))
	if interceptions.size()==3:
		check(interceptions[1].step-interceptions[0].step>=60 and interceptions[2].step-interceptions[1].step>=60,"Guard ignored cooldown")
		check(interceptions[0].target==2 and interceptions[0].attacker==1,"Guard event mismatch")
	check(int(first(guard,"action_start",1).get("target",-1))==3 and int(first(guard,"damage",1).get("target",-1))==3,"Guard didn't receive redirected hit")
	check(Kit.total_damage(guard.events,2)>0,"Guard made ally invulnerable")
	check(Kit.find_events(guard.events,"move",3).is_empty(),"Guard teleported")
	var remote:=fixture([Kit.spec("yura",1,3,4)],[Kit.spec("veyra",1,3,3),Kit.spec("iori",1,5,3)])
	advance(remote,6)
	check(first(remote,"tactical_intercept",3).is_empty() and int(first(remote,"action_start",1).get("target",-1))==2,"Remote guard intercepted")
	var stunned:=fixture([Kit.spec("yura",1,3,4)],[Kit.spec("veyra",1,3,3),Kit.spec("iori",1,4,3)])
	stunned.stun(stunned.units[2],100,1)
	advance(stunned,6)
	check(first(stunned,"tactical_intercept",3).is_empty(),"Stunned guard intercepted")
	# Lance fourth hit: actual damage event to second enemy on straight ray.
	var l:=fixture([Kit.spec("sair",1,3,5)],[Kit.spec("yura",1,3,3),Kit.spec("veyra",1,3,2)])
	l.units[0].basic_count=3
	advance(l,8)
	check(int(first(l,"specialty_proc",1).get("target",-1))==3 and Kit.total_damage(l.events,3)>0,"Fourth lance attack did not penetrate second row")
	var diagonal:=fixture([Kit.spec("sair",1,3,5)],[Kit.spec("yura",1,4,4),Kit.spec("veyra",1,5,4)])
	diagonal.units[0].basic_count=3
	advance(diagonal,8)
	check(first(diagonal,"specialty_proc",1).is_empty(),"Diagonal basic unjustly penetrated wrong row")
	# Absorption attribution and regen are real, not nominal.
	var shield:=fixture([Kit.spec("yura",1,3,4)],[Kit.spec("veyra",1,3,3)])
	shield.add_barrier(shield.units[1],10,100,2,"test")
	advance(shield,6)
	var absorbed:=first(shield,"shield_absorbed",2)
	check(int(absorbed.get("amount",0))==10 and int(absorbed.get("target",-1))==2,"Barrier consumption attribution absent")
	var regen:=fixture([Kit.spec("iori",1,3,4)],[Kit.spec("veyra",1,3,1)])
	regen.units[0].next_action_step=999
	regen.units[0].hp-=30
	var hp:int=regen.units[0].hp
	advance(regen,80)
	check(regen.units[0].healing_done==regen.units[0].hp-hp and regen.units[0].healing_done>0,"HP regeneration not credited as actual healing")
	# End-to-end phase lock emits expanded snapshot in both actual modes.
	for mode in [AoDDefs.Mode.EXPANSION,AoDDefs.Mode.EXPANSION_PRACTICE]:
		var m:=AoDMatch.create_new(911,mode)
		AoDPhases.setup_expansion_practice(m,"rika",1)
		AoDPhases.lock_formation(m)
		check(bool(m.battle_snapshot.get("expanded_kits",false)),"Phase lock omitted tactical expansion rules")
		var actual:=AoDBattle.create_from_snapshot(m.battle_snapshot)
		actual.run()
		check(actual.finished and actual.specialty_system!=null and not Kit.find_events(actual.events,"tactical_target").is_empty(),"Tactics absent from actual phase-lock battle")
	return {"passed":passed,"failed":failed,"messages":messages}
