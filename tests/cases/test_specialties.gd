extends RefCounted
const Kit=preload("res://tests/cases/test_helpers.gd")
var suite_name:="Especialidades · 14 clases"
var passed:=0
var failed:=0
var messages:Array=[]
var members:Dictionary={}

func check(value:bool,msg:String) -> void:
	if value: passed+=1
	else:
		failed+=1
		messages.append(msg)

func _fixture(id:String) -> AoDBattle:
	var actor:=str(members[id][0])
	var snap:=Kit.make_snapshot(
		[Kit.spec(actor,1,2,4),Kit.spec("sena",1,3,4)],
		[Kit.spec("iori",1,2,3),Kit.spec("yura",1,2,2)])
	snap["expanded_kits"]=true
	return AoDBattle.create_from_snapshot(snap)

func _event_count(b:AoDBattle,u:AoDBattleUnit) -> int:
	return Kit.find_events(b.events,"specialty_proc",u.uid).size()+Kit.find_events(b.events,"specialty_summon",u.uid).size()

func _proc_test(id:String) -> void:
	var b:=_fixture(id)
	var sys:=b.specialty_system
	var u:AoDBattleUnit=b.units[0]
	var ally:AoDBattleUnit=b.units[1]
	var target:AoDBattleUnit=b.units[2]
	var other:AoDBattleUnit=b.units[3]
	check(sys!=null and str(sys.profile_for(u).get("id",""))==id,id+" not assigned in actual expanded battle")
	var before:=_event_count(b,u)
	u.basic_count=4 if id in ["guerrero","asesino","lancero","tirador"] else 3
	u.next_action_step=22
	ally.hp=1
	ally.mana=45
	target.hp=maxi(1,AoDDefs.pct(target.max_hp,22))
	target.barriers.clear()
	other.barriers.clear()
	u.mana=0
	match id:
		"guerrero","defensor","asesino","lancero","apoyo","tirador","duelista","alquimista":
			sys.after_basic(b,u,target,"base",20)
			check(_event_count(b,u)==before+1,id+" basic passive did not activate")
			var once:=_event_count(b,u)
			sys.after_basic(b,u,target,"base",20)
			check(_event_count(b,u)==once,id+" duplicate basic trigger")
			match id:
				"guerrero": check(u.barrier_total()>0,"Guerrero shield absent")
				"defensor": check(ally.barrier_total()>0,"Defensor ally shield absent")
				"asesino": check(target.hp<AoDDefs.pct(target.max_hp,22),"Asesino execute absent")
				"lancero","tirador": check(other.hp<other.max_hp,id+" secondary hit absent")
				"apoyo": check(ally.hp>1,"Apoyo heal absent")
				"duelista": check(u.next_action_step==19,"Duelista tempo absent")
				"alquimista": check(not target.armor_debuffs.is_empty(),"Alquimista corrosion absent")
		"robusto":
			u.hp=AoDDefs.pct(u.max_hp,49)
			b.step=1
			sys.tick(b)
			check(_event_count(b,u)==before+1 and u.barrier_total()>0,"Robusto threshold shield absent")
			b.step=2
			sys.tick(b)
			check(_event_count(b,u)==before+1,"Robusto repeated emergency shield")
		"mago","controlador","mistico":
			sys.after_ability(b,u,target,"spell",0)
			check(_event_count(b,u)==before+1,id+" skill passive absent")
			sys.after_ability(b,u,target,"spell",0)
			check(_event_count(b,u)==before+1,id+" duplicate ability trigger")
			if id=="mago": check(u.mana==8 and other.hp<other.max_hp,"Mago mana/echo absent")
			if id=="controlador": check(target.is_stunned(b.step),"Controlador stun absent")
			if id=="mistico": check(ally.mana==57,"Místico mana transfer absent")
		"nigromante":
			target.hp=0
			var count:=b.units.size()
			sys.after_basic(b,u,target,"kill",20)
			check(_event_count(b,u)==before+1 and sys._summons.size()==1,"Nigromante failed to queue soul")
			sys.after_basic(b,u,target,"kill2",20)
			check(sys._summons.size()==1,"Nigromante duplicated same victim")
			b.step=20
			sys.tick(b)
			check(other.hp<other.max_hp and b.units.size()==count and sys._summons.is_empty(),"Nigromante echo hit/cleanup/board limit")
		"invocador":
			var count:=b.units.size()
			sys.after_ability(b,u,target,"summon1",0)
			sys.after_ability(b,u,target,"summon2",0)
			check(sys._summons.size()==2,"Invocador stacked another sentinel")
			b.step=20
			sys.tick(b)
			b.step=40
			sys.tick(b)
			check(sys._summons.is_empty() and _event_count(b,u)==before+3 and b.units.size()==count,"Invocador delayed hits/cleanup")
			sys.after_ability(b,u,target,"summon3",0)
			b.step=80
			sys.tick(b)
			sys.after_ability(b,u,target,"summon4",0)
			check(sys._summons.is_empty(),"Invocador exceeded two summons per round")
	for unit in b.units:
		check(unit.mana>=0 and unit.mana<=AoDDefs.MANA_MAX and unit.hp>=0 and unit.hp<=unit.max_hp,id+" invalid health/mana")

func _synergy(sid:String,count:int,duplicated:bool=false) -> AoDBattle:
	var units:= []
	for i in count:
		var id:String=str(members[sid][0 if duplicated else i])
		units.append(Kit.spec(id,1,i,4))
	var snap:=Kit.make_snapshot(units,[Kit.spec("iori",1,1,3)])
	snap["expanded_kits"]=true
	return AoDBattle.create_from_snapshot(snap)

func run() -> Dictionary:
	var ids:=[]
	var roster:=AoDHeroData.expansion_roster()
	for entry in roster:
		var id:=str(entry["id"])
		ids.append(id)
		var sid:=AoDSpecialtyData.id_for(id)
		if not members.has(sid): members[sid]=[]
		members[sid].append(id)
		var base:=AoDSpecialtyData.stats(id)
		var rank3:=AoDSpecialtyData.stats(id,3)
		var final_stats:=AoDSpecialtyData.combat_stats(id,3)
		check(not base.is_empty() and base["base_role"]==AoDHeroData.class_of(id),id+" mapping changed rig role")
		check(base["hp"]==rank3["hp"] and base["atk"]==rank3["atk"] and final_stats["hp"]==AoDDefs.round_half_up(float(base["hp"])*AoDDefs.STAR_MULT[2]),id+" star applied twice or omitted")
		check(rank3["armor"]>=base["armor"] and rank3["interval"]<=base["interval"],id+" armor / AS regressed with stars")
		if sid in ["defensor","robusto"]: check(rank3["armor"]-base["armor"]>=8,id+" tank did not gain armor")
		if sid in ["asesino","duelista","tirador"]: check(rank3["interval"]<base["interval"],id+" offensive class did not gain attack speed")
		check(rank3["crit_chance"]==int(base["crit_chance"])+4 and rank3["crit_damage"]==int(base["crit_damage"])+10 and is_equal_approx(float(rank3["hp_regen"]),float(base["hp_regen"])+.3) and is_equal_approx(float(rank3["mana_regen"]),float(base["mana_regen"])+.5),id+" invalid specialty progression")
	check(ids.size()==roster.size() and ids.size()>=120 and members.size()==14,"Incomplete hero/class mapping")
	var counts:=AoDSpecialtyData.count_for_heroes(ids)
	for sid in AoDSpecialtyData.class_ids():
		check(int(counts.get(sid,0))>=4,"Four-piece bonus impossible: "+str(sid))
		check(not AoDSpecialtyData.synergy_description(sid,1).is_empty() and not AoDSpecialtyData.synergy_description(sid,2).is_empty(),sid+" synergy missing")
		var b2:=_synergy(sid,2)
		var b4:=_synergy(sid,4)
		var duplicate:=_synergy(sid,4,true)
		check(b2.specialty_system.tier_for(b2.units[0])==1 and b4.specialty_system.tier_for(b4.units[0])==2 and duplicate.specialty_system.tier_for(duplicate.units[0])==0,sid+" 2/4 unique-identity count failed")
		_proc_test(sid)
	var b:=_fixture("asesino")
	var actor:AoDBattleUnit=b.units[0]
	var target:AoDBattleUnit=b.units[2]
	var crits:=0
	actor.critical_every=0
	for i in range(1,1001):
		actor.basic_count=i
		b.step=i
		var result:=b.specialty_system.before_basic(b,actor,target)
		check(result==b.specialty_system.before_basic(b,actor,target),"Crit roll not deterministic")
		if result["critical"]: crits+=1
	check(crits>=170 and crits<=270,"Asesino crit rate implausible: "+str(crits))
	actor.basic_count=5
	actor.critical_every=5
	check(bool(b.specialty_system.before_basic(b,actor,target)["critical"]),"Guaranteed legacy/gear critical lost")
	var regen:=_fixture("robusto")
	var unit:AoDBattleUnit=regen.units[0]
	unit.hp=AoDDefs.pct(unit.max_hp,65)
	unit.mana=0
	var original_hp:=unit.hp
	for i in range(1,81):
		regen.step=i
		regen.specialty_system.tick(regen)
		regen.specialty_system.tick(regen)
	check(unit.hp>original_hp and unit.mana>0,"HP/mana regeneration absent")
	var classic:=AoDBattle.create_from_snapshot(Kit.make_snapshot([Kit.spec("yura",1,1,4)],[Kit.spec("iori",1,1,3)]))
	check(classic.specialty_system==null and classic.units[0].max_hp==720,"Classic mode altered")
	return {"passed":passed,"failed":failed,"messages":messages}
