class_name AoDShop
## Tienda de cinco ofertas: probabilidades por nivel, bloqueo y reposición.
## Cada bando tiene su propio generador con semilla derivada de la partida.

static func _odds_for_level(level: int, expanded: bool = false) -> Array:
	if expanded:
		return AoDDefs.EXPANSION_SHOP_ODDS[clampi(level, 2, AoDDefs.EXPANSION_MAX_LEVEL)]
	return AoDDefs.SHOP_ODDS[clampi(level, 2, 8)]


static func _draw_cost(rng: RandomNumberGenerator, level: int, expanded: bool = false) -> int:
	var odds: Array = _odds_for_level(level, expanded)
	var roll := rng.randi_range(1, 100)
	var cumulative := 0
	for i in odds.size():
		cumulative += int(odds[i])
		if roll <= cumulative:
			return i + 1
	return 1


static func roll(m: AoDMatch, player: AoDPlayerState, guaranteed: Array = []) -> void:
	var expanded := m.mode in [AoDDefs.Mode.EXPANSION,AoDDefs.Mode.EXPANSION_PRACTICE]
	var faction_pool: Array = m.expansion_factions if m.mode == AoDDefs.Mode.EXPANSION else []
	var rng := RandomNumberGenerator.new()
	rng.state = player.shop_seed_state
	player.shop.clear()
	# Las ofertas garantizadas (primera tienda) ocupan los primeros huecos.
	for i in guaranteed.size():
		var hero_id := str(guaranteed[i])
		var offer := AoDShopOffer.new()
		offer.offer_id = m.next_offer_id
		m.next_offer_id += 1
		offer.hero_id = hero_id
		offer.cost = AoDHeroData.cost_of(hero_id, expanded)
		player.shop.append(offer)
	while player.shop.size() < AoDDefs.SHOP_SIZE:
		var cost := _draw_cost(rng, player.level, expanded)
		var pool: Array = AoDHeroData.heroes_of_cost(cost, expanded, faction_pool)
		if pool.is_empty():
			push_error("La rotación no tiene héroes para el coste %d" % cost)
			break
		var hero_id := str(pool[rng.randi_range(0, pool.size() - 1)])
		var offer := AoDShopOffer.new()
		offer.offer_id = m.next_offer_id
		m.next_offer_id += 1
		offer.hero_id = hero_id
		offer.cost = cost
		player.shop.append(offer)
	player.shop_seed_state = rng.state


## Abre la tienda de una ronda respetando el bloqueo: conserva las ofertas
## exactamente como estaban (huecos comprados vacíos) y consume el bloqueo.
static func open_for_round(m: AoDMatch, player: AoDPlayerState) -> void:
	if player.shop_locked:
		player.shop_locked = false
		return
	roll(m, player)
