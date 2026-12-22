extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var keys := []
	for f in AoDHeroData.EXPANSION_FACTIONS.values():
		keys.append(str(f[0]))
	keys.append_array(AoDResonance.RECIPES.keys())
	var hashes := {}
	for key in keys:
		var texture := AoDTheme.emblem(key)
		if texture == null or texture.get_size() != Vector2(64,64) or texture != AoDTheme.emblem(key):
			print("FAIL emblema ",key)
			quit(1)
			return
		var fingerprint := texture.get_image().get_data().hex_encode().sha256_text()
		if hashes.has(fingerprint):
			print("FAIL emblema duplicado ",key)
			quit(1)
			return
		hashes[fingerprint] = true
	print("Emblemas: ", hashes.size()," texturas únicas.")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.menu.collection.open()
	await process_frame
	if main.menu.collection.faction_keys.size()!=17 or main.menu.collection.hero_ids.size()!=8:
		print("FAIL colección")
		quit(1)
		return
	main.menu.collection.practice_requested.emit("nyx",3)
	await process_frame
	if main.game_match.mode != AoDDefs.Mode.EXPANSION_PRACTICE or main.game_match.players[0].board.size() != 2 or main.game_match.training.get("hero_id") != "nyx":
		print("FAIL práctica de nuevo héroe")
		quit(1)
		return
	main.hud.ready_requested.emit()
	if main.battle == null or not main.battle.units[0].kit_enabled:
		print("FAIL práctica kit activo")
		quit(1)
		return
	main._go_to_menu()
	var preferred := ["abisal","celestial","espectral","draconico","astral","arcano"]
	main.menu.faction_selector.open_pool([])
	for faction in preferred:
		main.menu.faction_selector._toggle(faction,true)
	main.menu.faction_selector._toggle("oceanico",true)
	if main.menu.faction_selector.selected.size()!=6:
		print("FAIL máximo de facciones")
		quit(1)
		return
	main.menu.faction_selector.pool_selected.emit(preferred)
	var captain := str(AoDCaptainData.ids()[0])
	main.menu.captain_selector.captain_selected.emit(captain)
	await process_frame
	if main.game_match.mode!=AoDDefs.Mode.EXPANSION or main.game_match.expansion_factions!=preferred or main.game_match.captain_ids[0]!=captain:
		print("FAIL lobby")
		quit(1)
		return
	if not main.hud.card_draft.visible:
		print("FAIL oferta de cartas")
		quit(1)
		return
	main.hud.card_refresh_requested.emit()
	await process_frame
	if int(main.game_match.card_drafts[0]["refreshes"])!=1:
		print("FAIL renovación de cartas")
		quit(1)
		return
	var p: AoDPlayerState = main.game_match.players[0]
	var draft: Dictionary = main.game_match.card_drafts[0]
	var card: Dictionary = draft["offers"][0]
	for offer in draft["offers"]:
		if offer["kind"] in ["gold","xp","heal","bundle","shop"]:
			card = offer
			break
	main.hud.card_pick_requested.emit(str(card["id"]))
	await process_frame
	if main.game_match.pending_card(0):
		print("FAIL carta")
		quit(1)
		return
	var rival: AoDPlayerState = main.game_match.players[1]
	var rival_state := rival.to_dict()
	if rival.board.is_empty() or not rival.ready or main.scouted_round!=1:
		print("FAIL rival antes de combate")
		quit(1)
		return
	main._prepare_scoutable_rival()
	if rival.to_dict()!=rival_state:
		print("FAIL IA duplicada al explorar")
		quit(1)
		return
	main.hud.rival_preview.show_rival(rival)
	await process_frame
	if not main.hud.rival_preview.visible:
		print("FAIL explorador")
		quit(1)
		return
	main.hud.rival_preview.hide()
	var previous_count := p.bench_units().size()
	main.hud.buy_requested.emit(p.shop[0].offer_id)
	main.hud.buy_requested.emit(p.shop[1].offer_id)
	var u: Array = p.bench_units()
	if u.size()!=2+previous_count:
		print("FAIL compra")
		quit(1)
		return
	main.hud.place_requested.emit(u[-2].uid,"board",3,4,-1)
	main.hud.place_requested.emit(u[-1].uid,"board",4,4,-1)
	if p.board.size()!=2:
		print("FAIL despliegue")
		quit(1)
		return
	main.hud.show_unit_panel(u[0],main.game_match)
	main.hud._open_skill_kit(u[0])
	await process_frame
	for child in main.hud.root.get_children():
		if child is AcceptDialog: child.queue_free()
	main.hud.ready_requested.emit()
	if main.phase_state!="combat" or main.battle.units.size()<2:
		print("FAIL combate")
		quit(1)
		return
	if rival.to_dict()!=rival_state:
		print("FAIL rival no coincide al bloquear")
		quit(1)
		return
	for unit in main.battle.units:
		if not unit.kit_enabled:
			print("FAIL kit")
			quit(1)
			return
	if main.battle.specialty_system == null or main.battle.specialty_system.profiles.size()!=main.battle.units.size():
		print("FAIL especializaciones de combate")
		quit(1)
		return
	main.battle.run()
	main._on_battle_finished()
	if not main.hud.combat_report_button.visible:
		print("FAIL informe")
		quit(1)
		return
	main.hud.combat_report_button.pressed.emit()
	await process_frame
	var timer_before: float=main.continue_timer
	main._process(2.0)
	if not main.hud.rival_preview.visible or main.continue_timer!=timer_before:
		print("FAIL informe interrumpido")
		quit(1)
		return
	main.hud.rival_preview.hide()
	main._continue_after_result()
	await process_frame
	if main.game_match.round_number!=2 or main.scouted_round!=2 or main.game_match.pending_armory(1) or not main.hud.armory_draft.visible or main.hud.armory_draft.cards.get_child_count()!=5:
		print("FAIL selección gratuita ronda 2")
		quit(1)
		return
	var gold := p.gold
	var choice: String = str(main.game_match.armory_drafts[0]["offers"][0]["id"])
	main.hud.armory_pick_requested.emit(choice)
	await process_frame
	if main.hud.armory_draft.visible or p.gold!=gold or choice not in p.armory:
		print("FAIL armamento elegido")
		quit(1)
		return
	print("Armería: 5 opciones ronda 2, elección gratuita y guardada.")
	print("UI expansion: compra, despliegue, ficha 5 poderes y combate correctos.")
	main.queue_free()
	await process_frame
	quit()
