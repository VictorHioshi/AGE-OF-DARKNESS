class_name AoDShopOffer
## Oferta individual de la tienda. Se identifica por ID estable para que
## comprarla dos veces o pulsar una oferta ya vendida sea rechazado.

var offer_id: int = 0
var hero_id: String = ""
var cost: int = 0
var sold: bool = false


func to_dict() -> Dictionary:
	return {"offer_id": offer_id, "hero_id": hero_id, "cost": cost, "sold": sold}


static func from_dict(d: Dictionary) -> AoDShopOffer:
	var o := AoDShopOffer.new()
	o.offer_id = int(d.get("offer_id", 0))
	o.hero_id = str(d.get("hero_id", ""))
	o.cost = int(d.get("cost", 0))
	o.sold = bool(d.get("sold", false))
	return o
