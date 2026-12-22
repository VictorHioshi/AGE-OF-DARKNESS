class_name AoDArmoryData
## Free armament rewards use a separate rarity ladder from hero/shop rarity.
const TIERS := ["Básico","Raro","Muy raro","Épico","Inmortal","EX"]
const ITEM_TIERS := {
	"blade":0,"plate":0,"gem":0,
	"thorn_quiver":1,"lunar_harness":1,"amulet":1,
	"thunder":2,"abyss":2,"violet_talisman":2,"dawn_lantern":2,
	"infernal":3,"scarlet_vow":3,"chronal_spur":3,
	"scythe":4,"seal_prism":4,"granite_aegis":4,"luminous_focus":4,"nova_bow":4,
	"eclipse":5,"starforged_edge":5,"sovereign_ward":5,"astral_chronicle":5
}
const COLOR := ["#d7d1c4","#78d8ad","#79bbff","#cda2fa","#ffc76d","#ff7a96"]

static func rarity(id: String) -> String:
	return TIERS[int(ITEM_TIERS.get(id,0))]

static func tint(id: String) -> Color:
	return Color(COLOR[int(ITEM_TIERS.get(id,0))])

static func odds(round: int) -> Array:
	# Stage one only low rarity; equipment power ramps alongside progression.
	match AoDDefs.stage(round):
		1:
			return [80,18,2,0,0,0] if round == 2 else ([65,25,10,0,0,0] if round == 4 else [50,30,18,2,0,0])
		2: return [40,31,19,9,1,0]
		3: return [20,30,24,20,5,1]
		_: return [10,16,23,28,17,6]

static func role(id: String) -> String:
	var item := AoDEquipment.item(id)
	if id=="gem": return "Apoyo"
	if int(item.get("mana",0))>0 or int(item.get("start_mana",0))>0 or int(item.get("pact",0))>0:
		return "Apoyo"
	if int(item.get("armor",0))>0 or int(item.get("hp",0))>=60:
		return "Defensa"
	if int(item.get("hp",0))>0:
		return "Defensa"
	return "Ofensiva"

static func all_items() -> Array:
	return ITEM_TIERS.keys()
