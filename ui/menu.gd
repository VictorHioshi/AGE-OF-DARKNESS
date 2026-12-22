class_name AoDMainMenu extends CanvasLayer
## Menú principal: Nueva partida, Entrenamiento, Ajustes y Salir.
## Los ajustes se guardan en user://settings.cfg con escritura segura.

signal new_game_requested
signal expansion_requested(captain_id: String, preferred: Array)
signal practice_hero_requested(hero_id: String, star: int)
signal training_requested
signal quit_requested
signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"

var root: Control
var settings_layer: CanvasLayer
var title_box: VBoxContainer
var collection: AoDCollection
var faction_selector: AoDFactionSelect
var captain_selector: AoDCaptainSelect
var buttons_box: VBoxContainer
var settings_panel: PanelContainer
var _panels: Array = []
var _binding_button: Button = null
var _binding_action := ""

var settings: Dictionary = {
	"master_volume": 0.8,
	"sfx_volume": 0.8,
	"music_volume": 0.6,
	"reduce_flash": false,
	"vibration": true,
	"profile": "alto",
	"yura_3d": true,
	"colorblind": false,
	"faction_preferences": [],
	"captain_choice": "",
	"key_reroll": KEY_R,
	"key_xp": KEY_X,
	"key_lock": KEY_L,
	"key_ready": KEY_SPACE,
}


func _ready() -> void:
	layer = 20
	root = Control.new()
	root.name = "MenuRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = AoDTheme.build()
	add_child(root)
	_build_background()
	_build_title()
	_build_buttons()
	collection = AoDCollection.new()
	root.add_child(collection)
	collection.practice_requested.connect(func(id,star): practice_hero_requested.emit(id,star))
	faction_selector = AoDFactionSelect.new()
	root.add_child(faction_selector)
	captain_selector = AoDCaptainSelect.new()
	root.add_child(captain_selector)
	faction_selector.pool_selected.connect(func(pool):
		settings["faction_preferences"] = pool
		save_settings()
		captain_selector.show_selector(str(settings["captain_choice"])))
	captain_selector.captain_selected.connect(func(id):
		settings["captain_choice"] = id
		save_settings()
		expansion_requested.emit(id,settings["faction_preferences"]))
	captain_selector.close_requested.connect(func(): faction_selector.open_pool(settings["faction_preferences"]))
	_build_settings()
	load_settings()
	_apply_settings()


func _build_background() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.03, 0.04, 0.08, 0.97), Color(0.10, 0.05, 0.12, 0.06)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(1, 0)
	var background := TextureRect.new()
	background.texture = texture
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)

	# Vignette inferior.
	var vignette := ColorRect.new()
	vignette.color = Color(0.02, 0.02, 0.04, 0.55)
	vignette.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	vignette.offset_top = -160
	root.add_child(vignette)


func _build_title() -> void:
	title_box = VBoxContainer.new()
	title_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title_box.position = Vector2(110, 150)
	title_box.custom_minimum_size = Vector2(800, 0)
	root.add_child(title_box)

	var title := Label.new()
	title.text = "AGE OF DARKNESS"
	title.add_theme_font_size_override("font_size", 74)
	title.add_theme_color_override("font_color", AoDTheme.PORCELAIN)
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	title_box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "AUTO CHESS"
	subtitle.add_theme_font_size_override("font_size", 30)
	subtitle.add_theme_color_override("font_color", AoDTheme.GOLD)
	subtitle.add_theme_constant_override("outline_size", 6)
	subtitle.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	title_box.add_child(subtitle)

	var tagline := Label.new()
	tagline.text = "Fortaleza de la Luna Roja · Versión 0.9.5 · Expansión beta"
	tagline.add_theme_font_size_override("font_size", 18)
	tagline.add_theme_color_override("font_color", AoDTheme.TEXT_DIM)
	title_box.add_child(tagline)


func _build_buttons() -> void:
	buttons_box = VBoxContainer.new()
	buttons_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	buttons_box.position = Vector2(140, 470)
	buttons_box.add_theme_constant_override("separation", 14)
	buttons_box.custom_minimum_size = Vector2(340, 0)
	root.add_child(buttons_box)

	var new_game := _menu_button("Clásico · 12 héroes")
	new_game.pressed.connect(func():
		_click()
		new_game_requested.emit())
	buttons_box.add_child(new_game)

	var expansion := _menu_button("Nueva partida · 48 héroes")
	expansion.tooltip_text = "6 facciones rotatorias · 48 héroes por partida · 136 en colección."
	expansion.pressed.connect(func():
		_click()
		faction_selector.open_pool(settings["faction_preferences"]))
	buttons_box.add_child(expansion)
	buttons_box.move_child(expansion,0)

	var catalog := _menu_button("Colección · 136 héroes")
	catalog.pressed.connect(func():
		_click()
		collection.open())
	buttons_box.add_child(catalog)
	buttons_box.move_child(catalog,1)

	var training := _menu_button("Entrenamiento")
	training.pressed.connect(func():
		_click()
		training_requested.emit())
	buttons_box.add_child(training)

	var settings := _menu_button("Ajustes")
	settings.pressed.connect(func():
		_click()
		open_settings())
	buttons_box.add_child(settings)

	var quit := _menu_button("Salir")
	quit.pressed.connect(func():
		_click()
		quit_requested.emit())
	buttons_box.add_child(quit)
	quit.visible = not OS.has_feature("web") and not OS.has_feature("android")


func _menu_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(340, 54)
	button.add_theme_font_size_override("font_size", 22)
	return button


func _click() -> void:
	var audio := get_node_or_null("/root/AoDAudioSingleton")
	if audio != null:
		audio.play("click")


func _build_settings() -> void:
	settings_layer = CanvasLayer.new()
	settings_layer.name = "CapaAjustes"
	settings_layer.layer = 30
	add_child(settings_layer)
	settings_panel = PanelContainer.new()
	settings_panel.name = "Ajustes"
	settings_panel.theme = root.theme
	settings_panel.position = (root.size - Vector2(1920, 1080)) * 0.5 + Vector2(680, 135)
	root.resized.connect(func(): settings_panel.position = (root.size - Vector2(1920, 1080)) * 0.5 + Vector2(680, 135))
	settings_panel.custom_minimum_size = Vector2(560, 0)
	settings_layer.add_child(settings_panel)
	settings_layer.visible = false
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	settings_panel.add_child(vbox)

	var title := Label.new()
	title.text = "AJUSTES"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", AoDTheme.GOLD)
	vbox.add_child(title)

	vbox.add_child(_slider_row("Volumen general", "master_volume"))
	vbox.add_child(_slider_row("Efectos", "sfx_volume"))
	vbox.add_child(_slider_row("Música", "music_volume"))

	var flash := CheckBox.new()
	flash.text = "Reducir destellos"
	flash.toggled.connect(func(on): settings["reduce_flash"] = on; save_settings())
	vbox.add_child(flash)
	_panels.append(flash)

	var vibration := CheckBox.new()
	vibration.text = "Vibración (Android)"
	vibration.toggled.connect(func(on): settings["vibration"] = on; save_settings())
	vbox.add_child(vibration)
	_panels.append(vibration)

	var profile_row := HBoxContainer.new()
	vbox.add_child(profile_row)
	profile_row.add_child(AoDTheme.chip("Perfil gráfico"))
	var option := OptionButton.new()
	for label in ["Alto", "Medio", "Bajo"]:
		option.add_item(label)
	option.item_selected.connect(func(index):
		settings["profile"] = ["alto", "medio", "bajo"][index]
		save_settings()
		settings_changed.emit())
	profile_row.add_child(option)
	_panels.append(option)

	var yura_option := CheckBox.new()
	yura_option.text = "Modelos 3D (siempre activos)"
	yura_option.disabled = true
	yura_option.toggled.connect(func(on): settings["yura_3d"] = on; save_settings(); settings_changed.emit())
	vbox.add_child(yura_option)
	_panels.append(yura_option)
	var cb := CheckBox.new()
	cb.text = "Equipos azul / ámbar"
	cb.toggled.connect(func(on): settings["colorblind"] = on; save_settings(); settings_changed.emit())
	vbox.add_child(cb)
	_panels.append(cb)

	vbox.add_child(HSeparator.new())
	var keys_title := Label.new()
	keys_title.text = "ATAJOS DE PC"
	keys_title.add_theme_font_size_override("font_size", 16)
	keys_title.add_theme_color_override("font_color", AoDTheme.GOLD)
	vbox.add_child(keys_title)
	for action in ["key_reroll", "key_xp", "key_lock", "key_ready"]:
		var row := HBoxContainer.new()
		vbox.add_child(row)
		var names := {"key_reroll": "Actualizar", "key_xp": "Comprar XP", "key_lock": "Bloquear", "key_ready": "Listo"}
		row.add_child(AoDTheme.chip(names[action]))
		var key_button := Button.new()
		key_button.text = OS.get_keycode_string(int(settings[action]))
		key_button.pressed.connect(_start_binding.bind(action, key_button))
		row.add_child(key_button)

	var close := Button.new()
	close.text = "Cerrar"
	close.pressed.connect(func(): close_settings())
	vbox.add_child(close)


func _slider_row(label_text: String, key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(AoDTheme.chip(label_text))
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = float(settings[key])
	slider.custom_minimum_size = Vector2(220, 0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(value):
		settings[key] = value
		save_settings()
		settings_changed.emit())
	row.add_child(slider)
	return row


func _start_binding(action: String, button: Button) -> void:
	_binding_action = action
	_binding_button = button
	button.text = "Pulsa una tecla..."


func _input(event: InputEvent) -> void:
	if _binding_action == "" or settings_panel == null or not settings_panel.visible:
		return
	if event is InputEventKey and event.pressed:
		settings[_binding_action] = event.keycode
		if _binding_button != null:
			_binding_button.text = OS.get_keycode_string(event.keycode)
		save_settings()
		settings_changed.emit()
		_binding_action = ""
		get_viewport().set_input_as_handled()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for key in settings:
		if config.has_section_key("ajustes", key):
			settings[key] = config.get_value("ajustes", key)


func save_settings() -> void:
	var config := ConfigFile.new()
	for key in settings:
		config.set_value("ajustes", key, settings[key])
	config.save(SETTINGS_PATH)


func _apply_settings() -> void:
	# Los paneles se sincronizan con los valores cargados.
	var index := 0
	for node in _panels:
		if node is CheckBox:
			node.set_pressed_no_signal(bool(settings["reduce_flash"]) if index == 0 else (bool(settings["vibration"]) if index == 1 else (bool(settings["yura_3d"]) if index == 3 else bool(settings["colorblind"]))))
		elif node is OptionButton:
			node.selected = ["alto", "medio", "bajo"].find(str(settings["profile"]))
		index += 1


func show_menu() -> void:
	root.visible = true
	close_settings()


func hide_menu() -> void:
	if collection != null:
		collection.dismiss()
	if faction_selector != null: faction_selector.hide()
	if captain_selector != null: captain_selector.dismiss()
	root.visible = false


func open_settings() -> void:
	settings_layer.visible = true


func close_settings() -> void:
	settings_layer.visible = false
