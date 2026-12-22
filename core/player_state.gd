class_name AoDPlayerState
## Estado de un bando: vida, oro, nivel, reserva, tablero, tienda y sello.

var index: int = 0
var hp: int = AoDDefs.START_HP
var gold: int = AoDDefs.START_GOLD
var level: int = AoDDefs.START_LEVEL
var xp: int = 0
var win_streak := 0
var loss_streak := 0
var armory: Array = []
var bench: Array = []
var board: Dictionary = {}
var shop: Array = []
var shop_locked: bool = false
var seal_uid: int = -1
var seal_partner_uid: int = -1
var ready: bool = false
var shop_seed_state: int = 0
var stats: Dictionary = {"damage_dealt": 0, "damage_taken": 0, "bursts": 0}


func _init() -> void:
	bench.resize(AoDDefs.BENCH_SIZE)


func deployed_units() -> Array:
	var out: Array = []
	for pos in board:
		out.append(board[pos])
	out.sort_custom(func(a, b): return a.uid < b.uid)
	return out


func bench_units() -> Array:
	var out: Array = []
	for u in bench:
		if u != null:
			out.append(u)
	out.sort_custom(func(a, b): return a.uid < b.uid)
	return out


func all_units() -> Array:
	return deployed_units() + bench_units()


func free_bench_slots() -> int:
	var n := 0
	for u in bench:
		if u == null:
			n += 1
	return n


func unit_at(pos: Vector2i):
	return board.get(pos)


func to_dict() -> Dictionary:
	var bench_arr: Array = []
	for u in bench:
		bench_arr.append({} if u == null else u.to_dict())
	var board_arr: Array = []
	for pos in board:
		board_arr.append({"x": pos.x, "y": pos.y, "unit": board[pos].to_dict()})
	var shop_arr: Array = []
	for o in shop:
		shop_arr.append(o.to_dict())
	return {
		"index": index,
		"hp": hp,
		"gold": gold,
		"level": level,
		"xp": xp,
		"win_streak": win_streak,
		"loss_streak": loss_streak,
		"bench": bench_arr,
		"armory":armory.duplicate(),
		"board": board_arr,
		"shop": shop_arr,
		"shop_locked": shop_locked,
		"seal_uid": seal_uid,
		"seal_partner_uid": seal_partner_uid,
		"ready": ready,
		"shop_seed_state": shop_seed_state,
		"stats": stats.duplicate(true),
	}


static func from_dict(d: Dictionary) -> AoDPlayerState:
	var p := AoDPlayerState.new()
	p.index = int(d.get("index", 0))
	p.hp = int(d.get("hp", AoDDefs.START_HP))
	p.gold = int(d.get("gold", AoDDefs.START_GOLD))
	p.level = int(d.get("level", AoDDefs.START_LEVEL))
	p.xp = int(d.get("xp", 0))
	p.win_streak = int(d.get("win_streak",0))
	p.loss_streak = int(d.get("loss_streak",0))
	p.armory = d.get("armory", []).filter(func(id): return AoDEquipment.price(str(id))>0)
	p.bench = []
	for entry in d.get("bench", []):
		if entry is Dictionary and not entry.is_empty():
			p.bench.append(AoDUnit.from_dict(entry))
		else:
			p.bench.append(null)
	while p.bench.size() < AoDDefs.BENCH_SIZE:
		p.bench.append(null)
	p.board = {}
	for entry in d.get("board", []):
		var pos := Vector2i(int(entry["x"]), int(entry["y"]))
		p.board[pos] = AoDUnit.from_dict(entry["unit"])
	p.shop = []
	for entry in d.get("shop", []):
		p.shop.append(AoDShopOffer.from_dict(entry))
	p.shop_locked = bool(d.get("shop_locked", false))
	p.seal_uid = int(d.get("seal_uid", -1))
	p.seal_partner_uid = int(d.get("seal_partner_uid", -1))
	p.ready = bool(d.get("ready", false))
	p.shop_seed_state = int(d.get("shop_seed_state", 0))
	var stats: Dictionary = d.get("stats", {})
	for key in ["damage_dealt", "damage_taken", "bursts"]:
		p.stats[key] = int(stats.get(key, 0))
	return p
