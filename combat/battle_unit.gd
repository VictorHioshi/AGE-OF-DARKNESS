class_name AoDBattleUnit
## Unidad de la simulación de combate. Es una copia independiente de la pieza
## compras en la reserva: lo que le ocurra aquí nunca modifica la formación.

var uid: int = 0
var side: int = 0
var hero_id: String = ""
var star: int = 1
var class_id: String = ""
var faction_id: String = ""
var ability_id: String = ""
var kit_enabled := false
var skill_kit: Dictionary = {}
var active_casts := 0
var ex_used := false

var pos := Vector2i.ZERO

var max_hp: int = 1
var hp: int = 1
var atk: int = 1
var armor: int = 0
var range: int = 1
var interval: int = 20

var alive: bool = true
var mana: int = 0
var next_action_step: int = 0
var next_move_step: int = 0
var pending: Dictionary = {}
var move_intent = null
var target_uid: int = -1

var barriers: Array = []
var stuns: Array = []
var atk_debuffs: Array = []
var armor_debuffs: Array = []

var lifesteal: int = 0
var mana_on_hit: int = 0
var pact_bonus: int = 0
var wet_until: int = 0
var frozen_until: int = 0
var burns: Array = []
var damage_done: int = 0
var damage_taken: int = 0
var healing_done: int = 0
var critical_every: int = 0
var basic_count: int = 0
var awakened: bool = false
var bearer: bool = false
var partner: bool = false


func is_stunned(step: int) -> bool:
	for s in stuns:
		if step < int(s["until"]):
			return true
	return false


func effective_armor() -> int:
	var total := armor
	for d in armor_debuffs:
		total -= int(d["amount"])
	return maxi(0, total)


func effective_atk() -> int:
	var pct := 0
	for d in atk_debuffs:
		pct += int(d["pct"])
	pct = clampi(pct, 0, 90)
	return maxi(1, int(atk * (100 - pct) / 100))


func hp_pct() -> float:
	return float(hp) / float(max_hp)


func has_barrier() -> bool:
	for b in barriers:
		if int(b["amount"]) > 0:
			return true
	return false


func barrier_total() -> int:
	var total := 0
	for b in barriers:
		total += int(b["amount"])
	return total


func active_slot() -> int:
	if not kit_enabled:
		return 0
	if star >= 3 and active_casts >= 2 and not ex_used:
		return 2
	return active_casts % 2
