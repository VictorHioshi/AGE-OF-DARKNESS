extends RefCounted
var suite_name := "Armería gratuita por rondas"
const Kit = preload("res://tests/cases/test_helpers.gd")
func run() -> Dictionary:
	var checks := []
	var m := AoDMatch.create_new(19081,AoDDefs.Mode.EXPANSION)
	AoDPhases.start_match(m)
	for side in 2:
		if m.pending_card(side):
			Kit.cmd(m,side,"card_pick",{"card_id":m.card_drafts[side]["offers"][0]["id"]})
	checks.append(not m.pending_armory(0))
	var p: AoDPlayerState = m.players[0]
	var u := AoDUnit.new(m.next_uid,"yura")
	m.next_uid += 1
	u.location=AoDDefs.UnitLocation.BOARD
	u.board_pos=Vector2i(3,4)
	p.board[u.board_pos]=u
	for rnd in range(2,25):
		m.round_number=rnd
		if rnd%2==1:
			checks.append(AoDArmorySystem.open(m,0).is_empty())
			continue
		m.armory_drafts[0]=AoDArmorySystem.open(m,0)
		var draft: Dictionary=m.armory_drafts[0]
		checks.append(draft==AoDArmorySystem.open(m,0))
		var ids: Array=draft["offers"].map(func(o):return o["id"])
		var unique: Dictionary={}
		var roles: Dictionary={}
		for offer in draft["offers"]:
			unique[offer["id"]]=true
			roles[offer["role"]]=true
			checks.append(AoDArmoryData.odds(rnd)[AoDArmoryData.ITEM_TIERS[offer["id"]]]>0)
		checks.append(ids.size()==5 and unique.size()==5 and roles.size()==3)
		var gold:=p.gold
		var size:=p.armory.size()
		checks.append(not Kit.cmd(m,0,"armory_pick",{"item_id":"no_existe"})["ok"])
		checks.append(Kit.cmd(m,0,"armory_pick",{"item_id":ids[0]})["ok"])
		checks.append(not Kit.cmd(m,0,"armory_pick",{"item_id":ids[1]})["ok"])
		checks.append(p.gold==gold and p.armory.size()==size+1)
		checks.append(Kit.cmd(m,0,"equip",{"uid":u.uid,"part":ids[0]})["ok"] and p.gold==gold and p.armory.size()==size)
		checks.append(Kit.cmd(m,0,"unequip",{"uid":u.uid})["ok"] and p.gold==gold and p.armory.size()==size+1)
		checks.append(AoDMatch.from_dict(m.to_dict()).players[0].armory==p.armory)
		checks.append(not m.pending_armory(0))
	checks.append(AoDArmorySystem.open(AoDMatch.create_new(5),0).is_empty())
	checks.append(AoDArmoryData.odds(2)[5]==0 and AoDArmoryData.odds(24)[5]>0)
	var errors: Array=[]
	for i in checks.size():
		if not checks[i]: errors.append("Armería: %d" % i)
	return {"passed":checks.size()-errors.size(),"failed":errors.size(),"messages":errors}
