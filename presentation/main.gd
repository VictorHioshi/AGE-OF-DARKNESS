extends Node3D
## Controlador principal de Age of Darkness: construye el mundo, une el dominio
## con la presentación y gestiona el flujo de menú, preparación, combate y
## resultado. Las vistas reproducen eventos confirmados; nunca deciden el daño.

const PREP_STEP := 0.05

var board_view: AoDBoardView
var camera_rig: AoDCameraRig
var vfx: AoDVFX
var audio: AoDAudio
var hud: AoDHud
var menu: AoDMainMenu
var sun: DirectionalLight3D

var game_match: AoDMatch
var battle: AoDBattle
var hero_views: Dictionary = {}
var menu_views: Array = []

var phase_state := "menu"
var prep_time := 0.0
var battle_speed := 1.0
var battle_accumulator := 0.0
var battle_result: Dictionary = {}
var bot: AoDBot
var scouted_round := -1
var training := false
var hints: Array = []
var selected_uid := -1
var drag_uid := -1
var _hold_elapsed := 0.0
var _hold_candidate := false
var _hold_fired := false
var drag_origin := Vector2i(-1, -1)
var drag_started := false
var press_screen := Vector2.ZERO
var range_visible := false
var event_index := 0
var awaiting_continue := false
var continue_timer := 0.0
var training_log_lines: Array = []
var last_link_sound_step := -100


func _ready() -> void:
	_build_world()
	_build_menu_backdrop()
	menu.show_menu()
	hud.show_menu()
	set_process(true)


func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_canvas_max_layer = -1
	var art_layer := CanvasLayer.new()
	art_layer.layer = -1
	add_child(art_layer)
	var arena_art := AoDArenaArt.new()
	art_layer.add_child(arena_art)
	environment.background_color = Color("#151829")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a6a7d5")
	environment.ambient_light_energy = 0.46
	environment.fog_enabled = false
	environment.fog_light_color = Color(0.12, 0.08, 0.18)
	environment.fog_density = 0.012
	environment.glow_enabled = not OS.has_feature("web")
	environment.glow_intensity = 0.25
	environment.glow_bloom = 0.02
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_color = Color("#dce6ff")
	sun.light_energy = 0.76
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, -140, 0)
	fill.light_color = Color("#b3a0f1")
	fill.light_energy = 0.28
	add_child(fill)

	board_view = AoDBoardView.new()
	board_view.name = "AtrioDeLaLunaRota"
	add_child(board_view)

	camera_rig = AoDCameraRig.new()
	camera_rig.name = "Camara"
	add_child(camera_rig)
	camera_rig.zoom_changed.connect(arena_art.set_zoom)
	arena_art.set_zoom(camera_rig.zoom_factor)

	vfx = AoDVFX.new()
	vfx.name = "Efectos"
	add_child(vfx)

	audio = AoDAudio.new()
	audio.name = "Audio"
	add_child(audio)

	hud = AoDHud.new()
	hud.name = "Hud"
	add_child(hud)
	_connect_hud()

	menu = AoDMainMenu.new()
	menu.name = "Menu"
	add_child(menu)
	menu.new_game_requested.connect(func(): start_game(_random_seed(), AoDDefs.Mode.NORMAL))
	menu.expansion_requested.connect(func(captain_id,pool): start_game(_random_seed(), AoDDefs.Mode.EXPANSION,"yura",3,captain_id,pool))
	menu.practice_hero_requested.connect(func(id,star): start_game(808,AoDDefs.Mode.EXPANSION_PRACTICE,id,star))
	menu.training_requested.connect(func(): start_game(808, AoDDefs.Mode.TRAINING))
	menu.quit_requested.connect(func(): get_tree().quit())
	menu.settings_changed.connect(_apply_graphics_profile)
	_apply_graphics_profile()


func _connect_hud() -> void:
	hud.shop_visibility_changed.connect(_on_shop_visibility)
	hud.card_refresh_requested.connect(func(): _command({"type":"card_refresh"}))
	hud.card_pick_requested.connect(func(id): _command({"type":"card_pick","card_id":id}))
	hud.armory_pick_requested.connect(func(id): _command({"type":"armory_pick","item_id":id}))
	hud.buy_requested.connect(func(offer_id): _command({"type": "buy", "offer_id": offer_id}))
	hud.sell_requested.connect(func(uid, confirmed): _command({"type": "sell", "uid": uid, "confirm": confirmed}))
	hud.place_requested.connect(_on_place_requested)
	hud.reroll_requested.connect(func(): _command({"type": "reroll"}))
	hud.lock_requested.connect(func(): _command({"type": "lock"}))
	hud.xp_requested.connect(func(): _command({"type": "buy_xp"}))
	hud.seal_requested.connect(func(uid, partner_uid): _command({"type": "seal", "uid": uid, "partner_uid": partner_uid}))
	hud.ready_requested.connect(func(): _finish_prep())
	hud.training_scenario_requested.connect(func(diagonal): _start_training_scenario(diagonal))
	hud.training_repeat_requested.connect(func(): _repeat_training())
	hud.range_toggled.connect(func(enabled):
		range_visible = enabled
		_refresh_range())
	hud.unit_selected.connect(func(uid): _select_unit(uid))
	hud.unit_inspect_requested.connect(_inspect_unit)
	hud.continue_requested.connect(func(): _continue_after_result())
	hud.restart_requested.connect(func():
		if game_match != null and game_match.mode == AoDDefs.Mode.EXPANSION_PRACTICE:
			_start_training_scenario(false)
		else:
			_restart_with_preferences())
	hud.menu_requested.connect(func(): _go_to_menu())
	hud.settings_requested.connect(func(): menu.open_settings())
	hud.equip_requested.connect(func(uid, part): _command({"type": "equip", "uid": uid, "part": part}))
	hud.unequip_requested.connect(func(uid): _command({"type": "unequip", "uid": uid}))
	hud.speed_changed.connect(func(multiplier):
		battle_speed = multiplier
		vfx.visual_speed = multiplier
		for view in hero_views.values():
			view.set_visual_speed(multiplier))


func _random_seed() -> int:
	return int(Time.get_unix_time_from_system()) % 1000000 + 1


func _build_menu_backdrop() -> void:
	for entry in [["yura", Vector2i(5, 5), 3], ["iori", Vector2i(6, 5), 2]]:
		var view := AoDHeroView.new()
		add_child(view)
		view.setup(entry[0], entry[2], 0)
		view.position = board_view.tile_world(entry[1])
		menu_views.append(view)


func _go_to_menu() -> void:
	selected_uid = -1
	drag_uid = -1
	drag_started = false
	phase_state = "menu"
	board_view.hide_link()
	board_view.clear_highlights()
	camera_rig.set_combat_zoom(false, false)
	_clear_views()
	menu.show_menu()
	hud.show_menu()
	_build_menu_backdrop()
	awaiting_continue = false
	continue_timer = 0.0


# ---------------------------------------------------------------- partida

func start_game(seed_value: int, mode: int, practice_id: String = "yura", practice_star: int = 3, captain_id: String = "", preferred: Array = []) -> void:
	selected_uid = -1
	drag_uid = -1
	drag_started = false
	menu.hide_menu()
	_clear_views()
	_clear_menu_views()
	training = mode in [AoDDefs.Mode.TRAINING,AoDDefs.Mode.EXPANSION_PRACTICE]
	game_match = AoDMatch.create_new(seed_value, mode,preferred)
	if mode == AoDDefs.Mode.EXPANSION and not captain_id.is_empty():
		AoDCommands.apply(game_match,0,{"id":game_match.new_command_id(),"round":1,"type":"captain_pick","captain_id":captain_id})
	AoDPhases.start_match(game_match)
	bot = AoDBot.new(seed_value * 31 + 7, AoDDefs.Side.ENEMY)
	scouted_round = -1
	if mode == AoDDefs.Mode.EXPANSION_PRACTICE:
		AoDPhases.setup_expansion_practice(game_match,practice_id,practice_star)
	elif training:
		AoDPhases.setup_training_scenario(game_match, false)
	hints = [
		{"text": "· Compra a Yura e Iori: juntos activan el vínculo abisal.", "done": false},
		{"text": "· Despliégalos en casillas adyacentes para que el pacto se vincule.", "done": false},
		{"text": "· Marca a Yura con el sello del eclipse.", "done": false},
	]
	if mode == AoDDefs.Mode.EXPANSION:
		hints = [
			{"text":"Compra dos héroes y toca sus posiciones en la reserva.","done":false},
			{"text":"Toca una casilla de tu lado para desplegar. Empieza con dos del mismo grupo.","done":false},
			{"text":"Toca un héroe y abre sus habilidades. Marca un sello junto a su compañero de facción.","done":false}
		]
	elif mode == AoDDefs.Mode.EXPANSION_PRACTICE:
		hints.clear()
	_prepare_scoutable_rival()
	hud.show_game(game_match, training)
	if mode == AoDDefs.Mode.EXPANSION:
		hud.toast("6 facciones · Compra y despliega dos héroes.")
	phase_state = "prep"
	camera_rig.set_combat_zoom(false)
	prep_time = 0.0 if training else AoDDefs.PREP_TIME
	hud.set_timer(prep_time)
	_refresh_prep_views()
	_refresh_link_preview()
	_show_hints()
	if mode == AoDDefs.Mode.EXPANSION_PRACTICE:
		_log_training("Práctica libre: %s %d★. Pulsa Listo." % [AoDHeroData.hero(practice_id)["nombre"],practice_star])
	elif training:
		_log_training("Escenario «Dos hojas bajo la luna» listo. Pulsa Listo para pelear.")
	audio.play("round_start")


func _start_training_scenario(diagonal: bool) -> void:
	if game_match == null or not training:
		return
	if game_match.mode == AoDDefs.Mode.EXPANSION_PRACTICE:
		AoDPhases.setup_expansion_practice(game_match,str(game_match.training.get("hero_id","yura")),int(game_match.training.get("star",3)),diagonal)
	else:
		AoDPhases.setup_training_scenario(game_match, diagonal)
	selected_uid = -1
	drag_uid = -1
	drag_started = false
	hud.hide_unit_panel()
	training_log_lines.clear()
	_log_training("Escenario reiniciado%s." % (" con Iori en diagonal (vínculo inactivo)" if diagonal else ""))
	phase_state = "prep"
	camera_rig.set_combat_zoom(false)
	prep_time = 0.0
	hud.hide_result()
	hud.set_combat(false)
	hud.update_all(game_match)
	_refresh_prep_views()
	_refresh_link_preview()


func _repeat_training() -> void:
	if game_match == null:
		return
	if phase_state == "combat":
		return
	phase_state = "prep"
	camera_rig.set_combat_zoom(false)
	prep_time = 0.0
	hud.hide_result()
	hud.set_combat(false)
	_reset_views_after_combat()
	_refresh_prep_views()
	_finish_prep()


func _command(cmd: Dictionary) -> void:
	if game_match == null:
		return
	cmd["id"] = game_match.new_command_id()
	cmd["round"] = game_match.round_number
	var before_events := game_match.event_log.size()
	var result := AoDCommands.apply(game_match, 0, cmd)
	if not result["ok"]:
		audio.play("error")
		hud.toast(_error_text(str(result.get("error", ""))))
		return
	_after_command(str(cmd["type"]))
	for ev in game_match.event_log.slice(before_events):
		if ev["type"] != "fusion" or int(ev.get("actor",-1)) != 0: continue
		var unit := game_match.get_unit_by_uid(int(ev["uid"]))
		if unit == null: continue
		audio.play("fuse")
		hud.toast("%s · ¡%d estrellas!" % [unit.display_name(),unit.star])
		if unit.is_deployed():
			vfx.awaken_effect(_unit_world(unit),Color("#ffd376"))
		else:
			hud.pulse_bench(unit.bench_index)


func _after_command(type: String) -> void:
	audio.play("click")
	_refresh_prep_views()
	hud.update_all(game_match)
	_refresh_link_preview()
	match type:
		"buy":
			audio.play("buy")
			_dismiss_hint(0)
		"place":
			hud.close_for_board()
			audio.play("place")
			_dismiss_hint(1)
		"seal":
			audio.play("link")
			_dismiss_hint(2)
		"sell":
			audio.play("sell")
		"reroll":
			audio.play("click")
		"buy_xp":
			audio.play("fuse")
	_show_hints()
	if selected_uid != -1:
		var unit := game_match.get_unit_by_uid(selected_uid)
		if unit != null:
			if type != "place" and hud.unit_panel.visible:
				hud.show_unit_panel(unit, game_match)
		else:
			hud.hide_unit_panel()
			selected_uid = -1
	board_view.clear_highlights()


func _on_place_requested(uid: int, target: String, x: int, y: int, bench_index: int) -> void:
	hud.close_for_board()
	var cmd := {"type": "place", "uid": uid, "target": target}
	if target == "board":
		cmd["x"] = x
		cmd["y"] = y
	else:
		if bench_index < 0:
			bench_index = AoDBoard.first_free_bench(game_match.players[0].bench)
		if bench_index < 0:
			hud.toast("La reserva está llena.")
			return
		cmd["bench_index"] = bench_index
	_command(cmd)


func _error_text(error: String) -> String:
	match error:
		"equipo_lleno": return "Este héroe ya tiene tres objetos."
		"objeto_invalido": return "Objeto no disponible."
		"oro_insuficiente": return "No tienes oro suficiente."
		"reserva_llena": return "La reserva está llena y la compra no cabe."
		"oferta_invalida": return "Esa oferta ya no está disponible."
		"unidad_invalida": return "Esa unidad ya no existe."
		"casilla_invalida": return "No puedes colocar la unidad ahí."
		"nivel_insuficiente": return "Has alcanzado el límite de unidades de tu nivel."
		"confirmacion_requerida": return "Confirma la venta de la pieza evolucionada."
		"fase_invalida": return "La fase actual no permite esa acción."
		"nivel_maximo": return "Ya has alcanzado el nivel máximo."
		"elige_carta": return "Elige una carta para comenzar la etapa."
		"elige_armamento": return "Elige un objeto gratuito."
		"objeto_no_disponible": return "Ese objeto no está en tu armería."
		"carta_invalida": return "Esa carta no está disponible."
		"renovaciones_agotadas": return "Ya usaste las cuatro renovaciones."
		"borrador_no_disponible": return "Ya elegiste la carta de esta etapa."
		"comando_duplicado": return "Esa orden ya se aplicó."
		_: return "Acción rechazada."


func _prepare_scoutable_rival() -> void:
	# The rival commits to its own real formation at the beginning of each
	# expansion prep. The player can inspect it without triggering another AI.
	if game_match == null or game_match.mode != AoDDefs.Mode.EXPANSION or bot == null or scouted_round == game_match.round_number:
		return
	bot.act(game_match)
	scouted_round = game_match.round_number


func _finish_prep() -> void:
	if game_match == null or phase_state != "prep" or game_match.pending_card(0) or game_match.pending_armory(0):
		return
	# Expansion enemy has already committed; classic/training preserve their previous flow.
	if game_match.mode == AoDDefs.Mode.EXPANSION:
		_prepare_scoutable_rival()
	else:
		bot.act(game_match)
	# Reconcile views after the AI purchases/deploys, before freezing combat.
	_refresh_prep_views()
	AoDPhases.lock_formation(game_match)
	if game_match.phase != AoDDefs.Phase.COMBAT:
		return
	battle = AoDBattle.create_from_snapshot(game_match.battle_snapshot)
	event_index = 0
	battle_accumulator = 0.0
	phase_state = "combat"
	camera_rig.set_combat_zoom(true)
	drag_uid = -1
	drag_started = false
	selected_uid = -1
	hud.set_combat(true)
	hud.update_top(game_match)
	hud.set_timer(float(AoDDefs.MAX_COMBAT_STEPS) * PREP_STEP)
	hud.hide_unit_panel()
	board_view.set_combat(true)
	board_view.clear_highlights()
	board_view.hide_link()
	_refresh_battle_views_start()
	audio.play("round_start")
	if training:
		_log_training("Combate iniciado. Carga del pacto: 0/100.")


func _refresh_battle_views_start() -> void:
	for side in 2:
		for u in game_match.players[side].all_units():
			if not hero_views.has(u.uid):
				continue
			var view: AoDHeroView = hero_views[u.uid]
			view.visible = u.is_deployed()
			view.reset_for_preparation()
			view.set_visual_speed(battle_speed)
			view.set_seal_marker(false)


# ---------------------------------------------------------------- combate

func _process(delta: float) -> void:
	match phase_state:
		"prep":
			if game_match != null and (game_match.pending_card(0) or game_match.pending_armory(0)):
				return
			if _hold_candidate and not _hold_fired and not drag_started and drag_uid != -1:
				_hold_elapsed += delta
				if _hold_elapsed >= 0.45:
					_hold_fired = true
					_inspect_unit(drag_uid)
			if not training and prep_time > 0.0:
				prep_time -= delta
				hud.set_timer(prep_time)
				if prep_time <= 0.0:
					_finish_prep()
		"combat":
			_process_combat(delta)
		"resolution":
			if awaiting_continue and not (is_instance_valid(hud.rival_preview) and hud.rival_preview.visible):
				continue_timer -= delta
				if continue_timer <= 0.0:
					_continue_after_result()


func _process_combat(delta: float) -> void:
	if battle == null or battle.finished:
		return
	battle_accumulator += delta * battle_speed
	var guard := 0
	while battle_accumulator >= PREP_STEP and guard < 10:
		battle_accumulator -= PREP_STEP
		guard += 1
		battle.step_once()
		_process_battle_events()
		if battle.finished:
			break
	_update_battle_views(delta)
	hud.set_timer(float(AoDDefs.MAX_COMBAT_STEPS - battle.step) * PREP_STEP)
	hud.set_combat_stats("A %d · R %d · Pacto %d%% · Links %d:%d" % [
		battle._living_count(0), battle._living_count(1),
		int(battle.pacts[0]["charge"]),battle.link_count[0],battle.link_count[1],
	])
	if battle.finished:
		_on_battle_finished()


func _process_battle_events() -> void:
	var events: Array = battle.events
	while event_index < events.size():
		var ev: Dictionary = events[event_index]
		event_index += 1
		_handle_battle_event(ev)


func _handle_battle_event(ev: Dictionary) -> void:
	var type := str(ev.get("type", ""))
	match type:
		"action_start":
			var view: AoDHeroView = hero_views.get(int(ev.get("source", -1)))
			if view != null:
				var basic := str(ev.get("kind", "")) == "basic"
				var actor := battle.find_unit(int(ev.get("source",-1))) if battle != null else null
				var slot := actor.active_slot() if not basic and actor != null else 0
				view.play_state("attack" if basic else "cast")
				view.hero_rig.set_action_variant(slot,view.attack_side)
				var target_view: AoDHeroView = hero_views.get(int(ev.get("target", -1)))
				if target_view != null:
					view.face_point(target_view.global_position)
					if basic:
						vfx.hero_windup(view.hero_id,view.global_position,target_view.global_position,view.awakened)
				if not basic:
					var tint := Color(str(AoDHeroData.hero(view.hero_id).get("visual",{}).get("acento","#bda2ff")))
					vfx.skill_charge(view.hero_id,view.global_position,tint,slot)
		"tactical_target":
			var flanker: AoDHeroView = hero_views.get(int(ev.get("source",-1)))
			if flanker != null:
				vfx.tactical_label(flanker.global_position,"FLANQUEO",Color("#ead1ff"))
		"tactical_intercept":
			var defender: AoDHeroView = hero_views.get(int(ev.get("source",-1)))
			if defender != null:
				vfx.tactical_label(defender.global_position,"INTERCEPTA",Color("#a8e7ff"))
		"specialty_proc":
			if str(ev.get("kind",""))=="pierce":
				var lancer: AoDHeroView = hero_views.get(int(ev.get("source",-1)))
				if lancer != null: vfx.tactical_label(lancer.global_position,"PERFORA",Color("#ffe0a2"))
		"damage":
			var target_view: AoDHeroView = hero_views.get(int(ev.get("target", -1)))
			var source_view: AoDHeroView = hero_views.get(int(ev.get("source", -1)))
			if target_view != null:
				if str(ev.get("kind", "")) == "zone":
					vfx.impact(target_view.global_position, Color(0.7, 0.45, 0.95))
				elif bool(ev.get("critical", false)):
					vfx.critical_impact(target_view.global_position)
				else:
					vfx.impact(target_view.global_position)
				if int(ev.get("hp_removed", 0)) > 0:
					target_view.flash_hit()
			if target_view != null:
				vfx.damage_number(target_view.global_position, int(ev.get("hp_removed", 0)), int(ev.get("absorbed", 0)), bool(ev.get("critical", false)),target_view.side)
			if source_view != null and target_view != null and str(ev.get("kind", "")) == "basic":
				vfx.hero_attack(source_view.hero_id, source_view.global_position, target_view.global_position, source_view.awakened,source_view.star)
			audio.play("hit")
		"heal":
			var heal_view: AoDHeroView = hero_views.get(int(ev.get("target", -1)))
			if heal_view != null:
				vfx.heal_effect(heal_view.global_position)
		"barrier":
			var barrier_view: AoDHeroView = hero_views.get(int(ev.get("target", -1)))
			if barrier_view != null:
				vfx.barrier_effect(barrier_view.global_position)
		"stun":
			var stun_view: AoDHeroView = hero_views.get(int(ev.get("target", -1)))
			if stun_view != null:
				vfx.stun_effect(stun_view.global_position)
		"death":
			var death_view: AoDHeroView = hero_views.get(int(ev.get("source", -1)))
			if death_view != null:
				death_view.play_state("death")
				vfx.death_effect(death_view.global_position)
		"awaken":
			var awaken_view: AoDHeroView = hero_views.get(int(ev.get("source", -1)))
			if awaken_view != null:
				awaken_view.set_awakened(true)
				vfx.hero_awaken(awaken_view.hero_id,awaken_view.global_position)
				camera_rig.shake(0.10)
				camera_rig.focus_awaken(awaken_view.global_position)
				audio.play("awaken")
				hud.toast("¡Awakening Burst! %s despierta." % str(AoDHeroData.hero(awaken_view.hero_id)["nombre"]))
				if training:
					_log_training("Paso %d: AWAKENING BURST de %s." % [int(ev.get("step", 0)), str(AoDHeroData.hero(awaken_view.hero_id)["nombre"])])
		"pact_charge":
			var charge := int(ev.get("charge", 0))
			if int(ev.get("step", 0)) - last_link_sound_step > 8:
				last_link_sound_step = int(ev.get("step", 0))
				audio.play("link", -6.0)
			if training:
				_log_training("Paso %d: carga del pacto %d/100." % [int(ev.get("step", 0)), charge])
		"ability":
			var cast_view: AoDHeroView = hero_views.get(int(ev.get("source", -1)))
			if cast_view != null:
				var target_view: AoDHeroView = hero_views.get(int(ev.get("target", -1)))
				var visual: Dictionary = AoDHeroData.hero(cast_view.hero_id).get("visual", {})
				var tint := Color(str(visual.get("acento", "#bda2ff")))
				var impact_pos := target_view.global_position if target_view != null else cast_view.global_position
				var slot := int(ev.get("slot",0))
				if slot > 0:
					var kit := AoDSkillKit.kit(cast_view.hero_id)
					var kind := str(kit["ex"]["kind"]) if slot == 2 else str(kit["active"][1]["kind"])
					vfx.kit_skill(cast_view.global_position,impact_pos,tint,kind,slot == 2,cast_view.hero_id)
					if slot == 2:
						camera_rig.shake(.08)
						hud.toast("EX · "+str(ev.get("name","")))
				else:
					vfx.hero_skill(cast_view.hero_id, cast_view.global_position, impact_pos, tint)
			audio.play("cast")
		"link_skill":
			var a: AoDHeroView = hero_views.get(int(ev["source"]))
			var b: AoDHeroView = hero_views.get(int(ev["partner"]))
			var tint := Color(str(ev["color"]))
			if a != null and b != null:
				a.play_state("cast")
				b.play_state("cast")
				a.hero_rig.set_action_variant(1)
				b.hero_rig.set_action_variant(1)
				vfx.resonance(a.global_position,b.global_position,tint)
				for uid in ev["targets"]:
					var target: AoDHeroView = hero_views.get(int(uid))
					if target != null:
						a.face_point(target.global_position)
						b.face_point(target.global_position)
						vfx.link_impact(str(ev["key"]),(a.global_position+b.global_position)*.5,target.global_position,tint)
			hud.toast("%s · %s" % ["TU LINK" if int(ev["side"])==0 else "LINK RIVAL",ev["name"]])
			audio.play("awaken")
		"passive":
			var passive_view: AoDHeroView = hero_views.get(int(ev.get("source",-1)))
			if passive_view != null:
				var passive_target: AoDHeroView = hero_views.get(int(ev.get("target",-1)))
				var location := passive_target.global_position if passive_target != null else passive_view.global_position
				vfx.passive_effect(passive_view.hero_id,passive_view.global_position,location,passive_view.star)
		"captain_support","captain_ex":
			var side := int(ev.get("side",0))
			var captain_id := str(ev.get("captain_id",""))
			var positions := []
			for uid in ev.get("targets",[]):
				var affected: AoDHeroView = hero_views.get(int(uid))
				if affected != null: positions.append(affected.global_position)
			var origin := board_view.tile_world(Vector2i(3,6 if side==0 else 1))
			AoDCaptainFX.play(vfx,captain_id,origin,positions,type=="captain_ex")
			if type == "captain_ex":
				hud.toast("EX · %s" % str(ev.get("name","")))
		"zone_open":
			var pos := board_view.tile_world(Vector2i(int(ev.get("x", 0)), int(ev.get("y", 0))))
			vfx.zone_effect(pos)
		"move":
			pass


func _update_battle_views(delta: float) -> void:
	if battle == null:
		return
	for unit in battle.units:
		var view: AoDHeroView = hero_views.get(unit.uid)
		if view == null:
			continue
		if not unit.alive:
			continue
		var target := board_view.tile_world(unit.pos)
		var distance := view.position.distance_to(target)
		view.position = view.position.lerp(target, minf(1.0, delta * 14.0 * battle_speed))
		view.set_moving(distance > 0.08)
		var shield: int = unit.barrier_total()
		view.set_hp_ratio(float(unit.hp) / float(unit.max_hp), float(shield) / float(unit.max_hp))
		view.set_mana_ratio(float(unit.mana) / float(AoDDefs.MANA_MAX))
		var energy := -1
		for pair in battle.links:
			if unit.uid in [pair["a"],pair["b"]] and not pair["used"]:
				energy = int(pair["energy"])
		view.set_status(unit,battle.step,energy)
		if unit.awakened and not view.awakened:
			view.set_awakened(true)
		# El portador del pacto conserva su marca de sello.
		view.set_seal_marker(unit.bearer)

	var pact: Dictionary = battle.pacts[0]
	var bearer: AoDHeroView = hero_views.get(int(pact.get("bearer_uid", -1)))
	var partner: AoDHeroView = hero_views.get(int(pact.get("partner_uid", -1)))
	if bool(pact.get("active", false)) and bearer != null and partner != null and not bearer.dead and not partner.dead:
		board_view.move_link(bearer.position, partner.position, float(pact["charge"]))
	else:
		board_view.hide_link()


func _on_battle_finished() -> void:
	if phase_state != "combat":
		return
	phase_state = "resolution"
	battle_result = {
		"winner": battle.winner,
		"survivors": battle.survivors.duplicate(),
		"steps": battle.step,
		"events": battle.events,
		"bursts": battle.burst_count.duplicate(),
	}
	var summary := AoDPhases.resolve_round(game_match, battle_result) if game_match.mode != AoDDefs.Mode.EXPANSION_PRACTICE else {"summary":{"round":1,"match_over":false}}
	board_view.set_combat(false)
	board_view.hide_link()
	hud.set_combat(true)
	hud.update_top(game_match)
	hud.phase_label.text = "RESOLUCIÓN"
	hud.timer_label.text = "—"
	var title := "EMPATE"
	if int(battle_result["winner"]) == 0:
		title = "VICTORIA"
	elif int(battle_result["winner"]) == 1:
		title = "DERROTA"
	var lines: Array = []
	var s: Dictionary = summary.get("summary", {})
	lines.append("Ronda %d · %d pasos de combate" % [int(s.get("round", game_match.round_number)), int(battle_result["steps"])])
	var stats := battle.stats_for(0)
	var enemy_stats := battle.stats_for(1)
	var mvp := str(stats["mvp"])
	lines.append("Daño real %d · Recibido %d · Curación %d" % [stats["damage"],stats["taken"],stats["healing"]])
	lines.append("Rival: %d daño · %d curación" % [enemy_stats["damage"],enemy_stats["healing"]])
	lines.append("Links: %d tuyos · %d rival" % [battle.link_count[0],battle.link_count[1]])
	if not mvp.is_empty():
		lines.append("MVP: %s · %d daño · %d curación" % [AoDHeroData.hero(mvp)["nombre"],stats["rows"][0]["damage"],stats["rows"][0]["healing"]])
		if stats["rows"].size() > 1:
			var second: Dictionary = stats["rows"][1]
			lines.append("%s · %d daño · %d curación" % [AoDHeroData.hero(second["hero"])["nombre"],second["damage"],second["healing"]])
	lines.append("Supervivientes: %d tuyos · %d rivales" % [int(battle_result["survivors"][0]), int(battle_result["survivors"][1])])
	lines.append("Despertares: %d tuyo · %d rival" % [int(battle_result["bursts"][0]), int(battle_result["bursts"][1])])
	if game_match.mode == AoDDefs.Mode.EXPANSION_PRACTICE:
		hud.show_result(title,lines,[{"text":"Repetir práctica","callback":func(): _start_training_scenario(false)},{"text":"Colección","callback":func(): _go_to_menu(); menu.collection.open()}],mvp)
		awaiting_continue = false
	elif int(s.get("match_over", false)):
		var match_title := "EMPATE"
		if int(s.get("match_winner", 2)) == 0:
			match_title = "HAS GANADO EL DUELO"
		elif int(s.get("match_winner", 2)) == 1:
			match_title = "HAS PERDIDO EL DUELO"
		lines.append("")
		lines.append(match_title)
		hud.show_result(title, lines, [
			{"text": "Revancha", "callback": func(): _restart_with_preferences()},
			{"text": "Menú", "callback": func(): _go_to_menu()},
		], mvp)
		awaiting_continue = false
		audio.play("victory" if int(s.get("match_winner", 2)) == 0 else "defeat")
	else:
		hud.show_result(title, lines, [
			{"text": "Continuar", "callback": func(): _continue_after_result()},
		], mvp)
		awaiting_continue = true
		continue_timer = 10.0
		if int(battle_result["winner"]) == 0:
			audio.play("victory")
		elif int(battle_result["winner"]) == 1:
			audio.play("defeat")
	hud.show_combat_report(AoDBattleReport.build(battle))
	if training:
		_log_training("Fin del combate en el paso %d. Resultado: %s." % [int(battle_result["steps"]), title])


func _reset_views_after_combat() -> void:
	# Las vistas vuelven al estado de preparación (vida completa, sin despertar).
	for side in 2:
		for u in game_match.players[side].all_units():
			var view: AoDHeroView = hero_views.get(u.uid)
			if view == null:
				continue
			view.reset_for_preparation()
			view.position = _unit_world(u)
	_refresh_link_preview()


func _continue_after_result() -> void:
	if phase_state != "resolution":
		return
	awaiting_continue = false
	hud.hide_result()
	hud.set_combat(false)
	_reset_views_after_combat()
	AoDPhases.open_next_round(game_match)
	_prepare_scoutable_rival()
	phase_state = "prep"
	camera_rig.set_combat_zoom(false)
	prep_time = 0.0 if training else AoDDefs.PREP_TIME
	hud.set_timer(prep_time)
	hud.update_all(game_match)
	hud.set_shop_open(not training)
	_refresh_prep_views()
	_refresh_link_preview()
	audio.play("round_start")
	if training:
		_log_training("Ronda %d: formación restaurada." % game_match.round_number)


# ---------------------------------------------------------------- vistas

func _clear_views() -> void:
	for uid in hero_views:
		var view: AoDHeroView = hero_views[uid]
		if is_instance_valid(view):
			view.queue_free()
	hero_views.clear()


func _clear_menu_views() -> void:
	for view in menu_views:
		if is_instance_valid(view):
			view.queue_free()
	menu_views.clear()


func _on_shop_visibility(open: bool) -> void:
	if game_match == null or phase_state != "prep":
		return
	board_view.clear_highlights()
	# Present shop stock on the arena; actual deployed units remain intact.
	for side in 2:
		for unit in game_match.players[side].deployed_units():
			var view: AoDHeroView = hero_views.get(unit.uid)
			if view != null:
				view.visible = not open
	if board_view.link_arc != null:
		board_view.link_arc.visible = board_view.link_active and not open


func _refresh_prep_views() -> void:
	if game_match == null:
		return
	var seen: Dictionary = {}
	for side in 2:
		var player: AoDPlayerState = game_match.players[side]
		for u in player.all_units():
			seen[u.uid] = true
			if not hero_views.has(u.uid):
				var view := AoDHeroView.new()
				add_child(view)
				view.setup(u.hero_id, u.star, side)
				hero_views[u.uid] = view
			var view: AoDHeroView = hero_views[u.uid]
			view.set_star(u.star)
			view.set_selected_glow(u.uid == selected_uid)
			view.position = _unit_world(u)
			view.visible = u.is_deployed() and not hud.shop_panel.visible
			view.set_seal_marker(u.uid == player.seal_uid)
	for uid in hero_views.keys():
		if not seen.has(uid):
			if is_instance_valid(hero_views[uid]):
				hero_views[uid].queue_free()
			hero_views.erase(uid)
	# La marca del sello solo en el portador.
	for side in 2:
		var player: AoDPlayerState = game_match.players[side]
		for u in player.all_units():
			var view: AoDHeroView = hero_views.get(u.uid)
			if view != null:
				view.set_seal_marker(u.uid == player.seal_uid)


func _unit_world(unit: AoDUnit) -> Vector3:
	if unit.is_deployed():
		return board_view.tile_world(unit.board_pos)
	return board_view.bench_world(maxi(0, unit.bench_index))


func _refresh_link_preview() -> void:
	if game_match == null:
		return
	var player: AoDPlayerState = game_match.players[0]
	var link := AoDPhases.resolve_link(player)
	if bool(link.get("active", false)):
		var bearer_unit: AoDUnit = null
		var partner_unit: AoDUnit = null
		for u in player.deployed_units():
			if u.uid == int(link["bearer_uid"]):
				bearer_unit = u
			if u.uid == int(link["partner_uid"]):
				partner_unit = u
		if bearer_unit != null and partner_unit != null:
			board_view.show_link(bearer_unit.board_pos, partner_unit.board_pos, 0.0)
			board_view.link_arc.visible = not hud.shop_panel.visible
			hud.toast("Vínculo del eclipse activo entre %s y %s." % [
				str(AoDHeroData.hero(bearer_unit.hero_id)["nombre"]),
				str(AoDHeroData.hero(partner_unit.hero_id)["nombre"]),
			])
	else:
		board_view.hide_link()
		if player.seal_uid != -1:
			hud.toast("El sello no tiene compañero adyacente de la misma facción.")


# ---------------------------------------------------------------- entrada

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		drag_uid = -1
		drag_started = false
		if is_instance_valid(board_view):
			board_view.clear_highlights()

# Capture a drag release even when it ends over a HUD button. Initial
# presses still use unhandled_input so normal shop/buttons keep priority.
func _input(event: InputEvent) -> void:
	if phase_state != "prep" or drag_uid == -1:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_release_at(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		_drag_motion(event.position)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if phase_state != "prep" or game_match == null:
		return
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			if mouse.pressed:
				_press_at(mouse.position)
			else:
				_release_at(mouse.position)
		elif mouse.button_index == MOUSE_BUTTON_RIGHT and mouse.pressed:
			_right_click_at(mouse.position)
	elif event is InputEventMouseMotion and drag_uid != -1:
		_drag_motion(event.position)


func _press_at(screen: Vector2) -> void:
	hud.close_for_board()
	_hold_candidate = false
	_hold_fired = false
	_hold_elapsed = 0.0
	drag_uid = -1
	drag_started = false
	press_screen = screen
	var world = _screen_to_world(screen)
	if world == null:
		return
	var tile := board_view.world_to_tile(world)
	var bench_index := board_view.world_to_bench(world)
	var player: AoDPlayerState = game_match.players[0]
	var unit: AoDUnit = _hero_at_screen(screen)
	if unit == null and tile != Vector2i(-1, -1):
		unit = player.board.get(tile)
	if unit != null:
		drag_uid = unit.uid
		drag_started = false
		_hold_candidate = true
		_select_unit(unit.uid)
		_refresh_range()
	elif selected_uid != -1 and game_match.get_unit_by_uid(selected_uid) != null:
		# Un toque en un destino vacío coloca la unidad previamente seleccionada.
		drag_uid = selected_uid


func _release_at(screen: Vector2) -> void:
	if drag_uid == -1:
		return
	var moved := screen.distance_to(press_screen) > 10.0
	var touched_hero := _hold_candidate
	_hold_candidate = false
	if _hold_fired and not moved:
		drag_uid = -1
		drag_started = false
		_hold_fired = false
		board_view.clear_highlights()
		return
	_hold_fired = false
	if touched_hero and not moved:
		drag_uid = -1
		drag_started = false
		return
	var ui_bench := hud.bench_index_at(screen)
	if ui_bench >= 0 and moved:
		_on_place_requested(drag_uid, "bench", -1, -1, ui_bench)
		drag_uid = -1
		drag_started = false
		board_view.clear_highlights()
		return
	var world = _screen_to_world(screen)
	var unit := game_match.get_unit_by_uid(drag_uid)
	if world != null and unit != null:
		var tile := board_view.world_to_tile(world)
		var bench_index := board_view.world_to_bench(world)
		var player: AoDPlayerState = game_match.players[0]
		if tile != Vector2i(-1, -1) and (moved or player.board.get(tile) == null):
			_command({"type": "place", "uid": unit.uid, "target": "board", "x": tile.x, "y": tile.y})
		elif bench_index != -1 and (moved or player.bench[bench_index] == null):
			_command({"type": "place", "uid": unit.uid, "target": "bench", "bench_index": bench_index})
	drag_uid = -1
	drag_started = false
	board_view.clear_highlights()


func _drag_motion(screen: Vector2) -> void:
	if screen.distance_to(press_screen) > 10.0:
		if not drag_started:
			hud.close_for_board()
		drag_started = true
		_hold_candidate = false
	var world = _screen_to_world(screen)
	board_view.clear_highlights()
	board_view.set_tactical_grid(true)
	if world == null:
		return
	var tile := board_view.world_to_tile(world)
	if tile == Vector2i(-1, -1):
		var bench_index := board_view.world_to_bench(world)
		if bench_index != -1:
			board_view.set_bench_highlight(bench_index, Color(0.3, 0.8, 0.5))
		return
	var unit := game_match.get_unit_by_uid(drag_uid)
	if unit == null:
		return
	var valid := AoDBoard.is_valid_deploy(0, tile)
	if valid and not unit.is_deployed() and game_match.players[0].board.get(tile) == null:
		valid = game_match.players[0].board.size() < game_match.players[0].level
	board_view.highlight_tile(tile, Color(0.3, 0.9, 0.5) if valid else Color(0.95, 0.3, 0.35))


func _hero_at_screen(screen: Vector2) -> AoDUnit:
	if game_match == null:
		return null
	var camera := camera_rig.camera
	var best: AoDUnit = null
	var closest := INF
	for unit in game_match.players[0].deployed_units():
		var view: AoDHeroView = hero_views.get(unit.uid)
		if view == null or not view.visible:
			continue
		var feet := camera.unproject_position(view.global_position)
		var head := camera.unproject_position(view.global_position + AoDHeroView.CAMERA_UP * (AoDHeroView.BAR_HEIGHT + 0.12))
		var height := feet.y - head.y
		if Rect2(Vector2(feet.x - height * 0.32, head.y), Vector2(height * 0.64, height + 9.0)).has_point(screen):
			var distance := camera.global_position.distance_to(view.global_position)
			if distance < closest:
				closest = distance
				best = unit
	return best


func _right_click_at(screen: Vector2) -> void:
	var hit := _hero_at_screen(screen)
	if hit != null:
		_inspect_unit(hit.uid)
		return
	var world = _screen_to_world(screen)
	if world == null:
		return
	var tile := board_view.world_to_tile(world)
	var bench_index := board_view.world_to_bench(world)
	var player: AoDPlayerState = game_match.players[0]
	var unit: AoDUnit = null
	if tile != Vector2i(-1, -1):
		unit = player.board.get(tile)
	elif bench_index != -1 and bench_index < player.bench.size():
		unit = player.bench[bench_index]
	if unit != null:
		_inspect_unit(unit.uid)


func _select_unit(uid: int) -> void:
	selected_uid = uid
	for id in hero_views:
		hero_views[id].set_selected_glow(id == uid)
	hud.set_selected(uid)
	_refresh_range()


func _inspect_unit(uid: int) -> void:
	hud.close_for_board()
	_select_unit(uid)
	var unit := game_match.get_unit_by_uid(uid)
	if unit != null:
		hud.show_unit_panel(unit, game_match)


func _screen_to_world(screen: Vector2):
	var camera := camera_rig.camera
	var origin := camera.project_ray_origin(screen)
	var direction := camera_rig.pick_ray(screen)
	if absf(direction.y) < 0.0001:
		return null
	var t := -origin.y / direction.y
	if t < 0.0:
		return null
	return origin + direction * t


func _refresh_range() -> void:
	board_view.clear_highlights()
	if selected_uid == -1 or game_match == null or phase_state != "prep":
		return
	var unit := game_match.get_unit_by_uid(selected_uid)
	if unit == null:
		return
	board_view.set_tactical_grid(true)
	var player: AoDPlayerState = game_match.players[0]
	if unit.is_deployed():
		var cls: Dictionary = AoDSpecialtyData.stats(unit.hero_id,unit.star) if AoDDefs.expanded(game_match.mode) else AoDHeroData.CLASSES[AoDHeroData.class_of(unit.hero_id)]
		board_view.show_range(unit.board_pos, int(cls["alcance"]), Color(.35,.8,1.0,.4))
		board_view.show_direction(unit.board_pos)
	for y in AoDDefs.PLAYER_ROWS:
		for x in AoDDefs.BOARD_SIZE:
			var tile := Vector2i(x, y)
			if tile != unit.board_pos or not unit.is_deployed():
				if unit.is_deployed() or player.board.size() < player.level or player.board.has(tile):
					board_view.highlight_tile(tile, Color(0.08, 0.25, 0.13, 0.18))
	if range_visible and unit.is_deployed():
		var cls: Dictionary = AoDSpecialtyData.stats(unit.hero_id,unit.star) if AoDDefs.expanded(game_match.mode) else AoDHeroData.CLASSES[AoDHeroData.class_of(unit.hero_id)]
		board_view.show_range(unit.board_pos, int(cls["alcance"]), Color(0.35, 0.8, 1.0, 0.4))


func _show_hints() -> void:
	var lines: Array = []
	for hint in hints:
		if not bool(hint["done"]):
			lines.append(str(hint["text"]))
	hud.show_hints(lines)


func _dismiss_hint(index: int) -> void:
	if index < hints.size() and not bool(hints[index]["done"]):
		hints[index]["done"] = true


func _log_training(text: String) -> void:
	training_log_lines.append(text)
	if training_log_lines.size() > 10:
		training_log_lines.pop_front()
	hud.show_training_log("\n".join(training_log_lines))


func _apply_graphics_profile() -> void:
	if menu == null:
		return
	var profile := str(menu.settings.get("profile", "alto"))
	AoDHeroView.use_yura_3d = true
	AoDHeroView.colorblind = bool(menu.settings.get("colorblind",false))
	for view in hero_views.values():
		view.refresh_visual_mode()
		view.refresh_team()
	for view in menu_views:
		view.refresh_visual_mode()
		view.refresh_team()
	if hud != null:
		hud.refresh_visual_mode()
	match profile:
		"medio":
			sun.shadow_enabled = true
			if not OS.has_feature("web"):
				get_viewport().scaling_3d_scale = 0.85
		"bajo":
			sun.shadow_enabled = false
			if not OS.has_feature("web"):
				get_viewport().scaling_3d_scale = 0.7
		_:
			sun.shadow_enabled = true
			if not OS.has_feature("web"):
				get_viewport().scaling_3d_scale = 1.0
	audio.set_master_volume(float(menu.settings.get("master_volume", 0.8)))
	audio.set_sfx_volume(float(menu.settings.get("sfx_volume", 0.8)))

func _restart_with_preferences() -> void:
	if game_match != null and game_match.mode == AoDDefs.Mode.EXPANSION:
		start_game(_random_seed(),game_match.mode,"yura",3,str(game_match.captain_ids[0]),game_match.preferred_factions)
	else:
		start_game(_random_seed(),game_match.mode if game_match != null else AoDDefs.Mode.NORMAL)
