extends RefCounted
var suite_name := "Informe táctico de combate"
const Kit = preload("res://tests/cases/test_helpers.gd")

func run() -> Dictionary:
	var snapshot := Kit.make_snapshot([Kit.spec("iori",1,3,4),Kit.spec("yura",1,4,4)],[Kit.spec("sair",1,3,3)])
	snapshot["expanded_kits"]=true
	var b := AoDBattle.create_from_snapshot(snapshot)
	var guard: AoDBattleUnit = b.units[0]
	var ally: AoDBattleUnit = b.units[1]
	var enemy: AoDBattleUnit = b.units[2]
	guard.hp-=100
	b.heal(guard,40,ally)
	b.add_barrier(ally,30,100,guard.uid,"report")
	b.apply_damage(enemy,ally,100,"report:hit","basic")
	b.step=10
	b.stun(enemy,40,guard.uid)
	b.step=20
	b.stun(enemy,40,ally.uid)
	b.step=45
	enemy.stuns.clear()
	b._emit("stun_cleared",{"target":enemy.uid})
	b.step=50
	b.stun(enemy,30,ally.uid)
	b.step=70
	enemy.hp=0
	b._confirm_deaths()
	b.step=100
	var rows: Array=AoDBattleReport.build(b)
	var by_uid: Dictionary={}
	for row in rows: by_uid[row["uid"]]=row
	var checks := [
		rows.size()==3,
		by_uid[guard.uid]["shield"]==30,
		by_uid[ally.uid]["healing"]==40,
		by_uid[enemy.uid]["damage"]==enemy.damage_done,
		by_uid[ally.uid]["received"]==enemy.damage_done,
		is_equal_approx(float(by_uid[guard.uid]["control"]),35.0/20.0),
		is_equal_approx(float(by_uid[ally.uid]["control"]),20.0/20.0),
		by_uid[enemy.uid]["side"]==1,
		AoDBattleReport.build(b)==rows,
	]
	var errors: Array=[]
	for i in checks.size():
		if not checks[i]: errors.append("Informe: %d" % i)
	return {"passed":checks.size()-errors.size(),"failed":errors.size(),"messages":errors}
