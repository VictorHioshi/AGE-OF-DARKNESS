class_name AoDMatch
## Estado completo de una partida: bandos, ronda, fase, registros de comandos
## y eventos, y punto de control de bloqueo para reanudar peleas interrumpidas.

var rules_version: int = AoDDefs.RULES_VERSION
var base_seed: int = 0
var mode: int = AoDDefs.Mode.NORMAL
var round_number: int = 1
var phase: int = AoDDefs.Phase.PREP
var players: Array = []
var event_log: Array = []
var command_log: Array = []
var accepted_command_ids: Dictionary = {}
var next_uid: int = 1
var next_offer_id: int = 1
var next_command_id: int = 1
var next_event_seq: int = 1
var resolution_applied: bool = false
var battle_snapshot: Dictionary = {}
var match_over: bool = false
var winner: int = -1
var last_round_winner: int = -1
var training: Dictionary = {}
var expansion_factions: Array = []
var preferred_factions: Array = []
var captain_ids: Array = ["",""]
var captain_chosen: Array = [false,false]
var card_drafts: Array = [{},{}]
var armory_drafts: Array = [{},{}]


static func create_new(p_seed: int, p_mode: int = AoDDefs.Mode.NORMAL, preferred: Array = []) -> AoDMatch:
	var m := AoDMatch.new()
	m.base_seed = p_seed
	m.mode = p_mode
	if p_mode == AoDDefs.Mode.EXPANSION:
		m.rules_version = AoDDefs.EXPANSION_RULES_VERSION
		m.preferred_factions = valid_preferences(preferred)
		m.expansion_factions = pick_factions(p_seed,m.preferred_factions)
		m.captain_ids[0] = AoDCaptainData.pick(p_seed)
		m.captain_ids[1] = AoDCaptainData.pick(p_seed+7,str(m.captain_ids[0]))
	for side in 2:
		var p := AoDPlayerState.new()
		p.index = side
		p.shop_seed_state = _derive_shop_seed(p_seed, side)
		m.players.append(p)
	return m


static func valid_preferences(requested: Array) -> Array:
	var allowed := []
	for f in AoDHeroData.EXPANSION_FACTIONS.values():
		allowed.append(str(f[0]))
	var out := []
	for id in requested:
		if id in allowed and id not in out and out.size() < 6:
			out.append(id)
	return out


static func pick_factions(seed: int, preferred: Array = []) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("age-of-darkness:facciones:%d" % seed)
	var factions := []
	for data in AoDHeroData.EXPANSION_FACTIONS.values():
		factions.append(str(data[0]))
	# A seeded, separate pool that never consumes the shop RNG.
	for i in range(factions.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var tmp: Variant = factions[i]
		factions[i] = factions[j]
		factions[j] = tmp
	var selected := valid_preferences(preferred)
	for faction in factions:
		if selected.size() >= 6: break
		if faction not in selected: selected.append(faction)
	return selected


static func _derive_shop_seed(seed: int, side: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("age-of-darkness:tienda:%d:%d" % [seed, side])
	return rng.state


func new_command_id() -> int:
	var id := next_command_id
	next_command_id += 1
	return id


func emit_event(type: String, data: Dictionary = {}) -> void:
	var ev := data.duplicate(true)
	ev["type"] = type
	ev["step"] = 0
	ev["seq"] = next_event_seq
	next_event_seq += 1
	event_log.append(ev)


func get_unit_by_uid(uid: int) -> AoDUnit:
	for p in players:
		for u in p.all_units():
			if u.uid == uid:
				return u
	return null


func player_units(side: int) -> Array:
	return players[side].all_units()


func deployed_units(side: int) -> Array:
	return players[side].deployed_units()


func is_training() -> bool:
	return mode in [AoDDefs.Mode.TRAINING,AoDDefs.Mode.EXPANSION_PRACTICE]


func to_dict() -> Dictionary:
	var players_arr: Array = []
	for p in players:
		players_arr.append(p.to_dict())
	return {
		"rules_version": rules_version,
		"base_seed": base_seed,
		"mode": mode,
		"round_number": round_number,
		"phase": phase,
		"players": players_arr,
		"command_log": command_log.duplicate(true),
		"next_uid": next_uid,
		"next_offer_id": next_offer_id,
		"next_command_id": next_command_id,
		"next_event_seq": next_event_seq,
		"resolution_applied": resolution_applied,
		"battle_snapshot": battle_snapshot.duplicate(true),
		"match_over": match_over,
		"winner": winner,
		"last_round_winner": last_round_winner,
		"training": training.duplicate(true),
		"expansion_factions": expansion_factions.duplicate(),
		"preferred_factions":preferred_factions.duplicate(),
		"captain_ids":captain_ids.duplicate(),
		"captain_chosen":captain_chosen.duplicate(),
		"card_drafts":card_drafts.duplicate(true),
		"armory_drafts":armory_drafts.duplicate(true),
	}


static func from_dict(d: Dictionary) -> AoDMatch:
	var m := AoDMatch.new()
	m.rules_version = int(d.get("rules_version", AoDDefs.RULES_VERSION))
	m.base_seed = int(d.get("base_seed", 0))
	m.mode = int(d.get("mode", AoDDefs.Mode.NORMAL))
	m.round_number = int(d.get("round_number", 1))
	m.phase = int(d.get("phase", AoDDefs.Phase.PREP))
	m.players = []
	for pd in d.get("players", []):
		m.players.append(AoDPlayerState.from_dict(pd))
	m.command_log = []
	for c in d.get("command_log", []):
		m.command_log.append(c)
		var cid := int(c.get("id", 0))
		if cid != 0:
			m.accepted_command_ids[cid] = true
	m.next_uid = int(d.get("next_uid", 1))
	m.next_offer_id = int(d.get("next_offer_id", 1))
	m.next_command_id = int(d.get("next_command_id", 1))
	m.next_event_seq = int(d.get("next_event_seq", 1))
	m.resolution_applied = bool(d.get("resolution_applied", false))
	m.battle_snapshot = d.get("battle_snapshot", {}).duplicate(true)
	m.match_over = bool(d.get("match_over", false))
	m.winner = int(d.get("winner", -1))
	m.last_round_winner = int(d.get("last_round_winner", -1))
	m.training = d.get("training", {}).duplicate(true)
	m.expansion_factions = d.get("expansion_factions", []).duplicate()
	m.preferred_factions = valid_preferences(d.get("preferred_factions", []))
	m.captain_ids = d.get("captain_ids", ["",""]).duplicate()
	m.captain_chosen = d.get("captain_chosen", [false,false]).duplicate()
	m.card_drafts = d.get("card_drafts", [{},{}]).duplicate(true)
	m.armory_drafts = d.get("armory_drafts", [{},{}]).duplicate(true)
	if m.mode == AoDDefs.Mode.EXPANSION and m.expansion_factions.is_empty():
		m.expansion_factions = pick_factions(m.base_seed,m.preferred_factions)
	if m.mode == AoDDefs.Mode.EXPANSION and str(m.captain_ids[0]).is_empty():
		m.captain_ids[0] = AoDCaptainData.pick(m.base_seed)
		m.captain_ids[1] = AoDCaptainData.pick(m.base_seed+7,str(m.captain_ids[0]))
	return m


## Huella determinista del estado para comparar repeticiones.
func state_hash() -> String:
	var parts: Array = []
	parts.append("r%d_p%d_o%d_w%d" % [round_number, phase, 1 if match_over else 0, winner])
	if mode == AoDDefs.Mode.EXPANSION:
		parts.append(",".join(expansion_factions))
		parts.append(",".join(captain_ids))
		parts.append(JSON.stringify(card_drafts,"",true))
		parts.append(JSON.stringify(armory_drafts,"",true))
		for player in players: parts.append(",".join(player.armory))
	for p in players:
		parts.append("P%d_hp%d_g%d_l%d_x%d_s%d" % [p.index, p.hp, p.gold, p.level, p.xp, p.seal_uid])
		var units: Array = []
		for u in p.all_units():
			units.append("%d:%s:%d:%d:%d:%d:%d" % [u.uid, u.hero_id, u.star, u.copies, u.location, u.bench_index, u.board_pos.x * 10 + u.board_pos.y])
		units.sort()
		parts.append("|".join(units))
		var offers: Array = []
		for o in p.shop:
			offers.append("%d:%s:%d" % [o.offer_id, o.hero_id, 1 if o.sold else 0])
		offers.sort()
		parts.append(";".join(offers))
	return "|".join(parts)

func pending_card(side: int) -> bool:
	return mode == AoDDefs.Mode.EXPANSION and side >= 0 and side < card_drafts.size() and AoDCardSystem.pending(card_drafts[side])

func pending_armory(side: int) -> bool:
	return mode == AoDDefs.Mode.EXPANSION and side >= 0 and side < armory_drafts.size() and AoDArmorySystem.pending(armory_drafts[side])
