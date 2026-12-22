class_name AoDUnit
## Pieza individual de un héroe: identidad estable (uid), estrellas y ubicación.
## El estado individual vive aquí; las definiciones compartidas están en AoDHeroData.

var uid: int = 0
var hero_id: String = ""
var star: int = 1
var purchase_cost: int = 0
var copies: int = 1
var equipment: Array = []
var location: int = AoDDefs.UnitLocation.BENCH
var bench_index: int = -1
var board_pos := Vector2i(-1, -1)


func _init(p_uid: int = 0, p_hero: String = "") -> void:
	uid = p_uid
	hero_id = p_hero


func is_deployed() -> bool:
	return location == AoDDefs.UnitLocation.BOARD


func base_cost() -> int:
	return purchase_cost if purchase_cost > 0 else AoDHeroData.cost_of(hero_id)


func sell_value(free_gear: bool = false) -> int:
	return base_cost() * copies + (0 if free_gear else AoDEquipment.refund(equipment))


func display_name() -> String:
	var h: Dictionary = AoDHeroData.hero(hero_id)
	return "%s %d%s" % [str(h.get("nombre", hero_id)), star, "★"]


func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"hero_id": hero_id,
		"star": star,
		"purchase_cost": purchase_cost,
		"copies": copies,
		"equipment": equipment.duplicate(),
		"location": location,
		"bench_index": bench_index,
		"board_pos": [board_pos.x, board_pos.y],
	}


static func from_dict(d: Dictionary) -> AoDUnit:
	var u := AoDUnit.new()
	u.uid = int(d.get("uid", 0))
	u.hero_id = str(d.get("hero_id", ""))
	u.star = int(d.get("star", 1))
	u.purchase_cost = int(d.get("purchase_cost", 0))
	u.copies = int(d.get("copies", AoDDefs.STAR_COPIES[clampi(u.star - 1, 0, 2)]))
	u.equipment = AoDEquipment.clean(d.get("equipment", []))
	u.location = int(d.get("location", AoDDefs.UnitLocation.BENCH))
	u.bench_index = int(d.get("bench_index", -1))
	var bp: Array = d.get("board_pos", [-1, -1])
	u.board_pos = Vector2i(int(bp[0]), int(bp[1]))
	return u
