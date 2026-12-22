class_name AoDCollection extends Control
## The full collection is separate from the match UI. Only one faction and one
## articulated model are displayed at a time; no 120 simultaneous previews.
signal practice_requested(hero_id: String, star: int)
signal close_requested
var factions: OptionButton
var heroes: ItemList
var stars: OptionButton
var details: RichTextLabel
var portrait: TextureRect
var preview_bank: AoDYuraPreviews
var selected_id := ""
var faction_keys: Array = []
var hero_ids: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("#11101af5")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var frame := MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		frame.add_theme_constant_override("margin_"+side,136 if side=="right" else 44)
	add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",14)
	frame.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "COLECCIÓN · 136 HÉROES"
	title.add_theme_font_size_override("font_size",48)
	title.add_theme_color_override("font_color",AoDTheme.GOLD)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "Volver"
	close.custom_minimum_size = Vector2(190,52)
	close.pressed.connect(func(): dismiss(); close_requested.emit())
	header.add_child(close)
	var help := Label.new()
	help.text = "17 facciones · Elige un héroe y pruébalo a 1, 2 o 3 estrellas."
	help.add_theme_font_size_override("font_size",26)
	column.add_child(help)
	var body := HBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",25)
	column.add_child(body)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 465
	body.add_child(left)
	factions = OptionButton.new()
	factions.custom_minimum_size.y = 55
	for key in AoDHeroData.EXPANSION_FACTIONS:
		var data: Array = AoDHeroData.EXPANSION_FACTIONS[key]
		faction_keys.append(data[0])
		factions.add_icon_item(AoDTheme.emblem(str(data[0])),key)
	left.add_child(factions)
	heroes = ItemList.new()
	heroes.size_flags_vertical = SIZE_EXPAND_FILL
	heroes.add_theme_font_size_override("font_size",30)
	heroes.add_theme_constant_override("v_separation",13)
	heroes.fixed_icon_size = Vector2i(45,45)
	left.add_child(heroes)
	var center := VBoxContainer.new()
	center.custom_minimum_size.x = 465
	body.add_child(center)
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(465,490)
	portrait.size_flags_vertical = SIZE_EXPAND_FILL
	center.add_child(portrait)
	stars = OptionButton.new()
	for n in 3:
		stars.add_item("%d★" % (n+1),n+1)
	stars.custom_minimum_size.y = 55
	center.add_child(stars)
	var practice := Button.new()
	practice.text = "Probar en combate"
	practice.custom_minimum_size.y = 64
	practice.add_theme_font_size_override("font_size",28)
	practice.pressed.connect(func():
		if not selected_id.is_empty():
			var id := selected_id
			var star := stars.get_selected_id()
			dismiss()
			practice_requested.emit(id,star))
	center.add_child(practice)
	details = RichTextLabel.new()
	details.bbcode_enabled = true
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.size_flags_vertical = SIZE_EXPAND_FILL
	details.add_theme_font_size_override("normal_font_size",27)
	details.add_theme_font_size_override("bold_font_size",32)
	details.scroll_following = false
	body.add_child(details)
	preview_bank = AoDYuraPreviews.new()
	preview_bank.preview_size = 448
	add_child(preview_bank)
	factions.item_selected.connect(_select_faction)
	heroes.item_selected.connect(_select_hero)
	stars.item_selected.connect(func(_i): _refresh_details())
	hide()

func open() -> void:
	show()
	stars.select(0)
	_select_faction(factions.selected)

func dismiss() -> void:
	preview_bank.set_active({})
	hide()

func _select_faction(index: int) -> void:
	hero_ids = AoDHeroData.expansion_ids_for_faction(str(faction_keys[index]))
	heroes.clear()
	for id in hero_ids:
		var h := AoDHeroData.hero(id)
		var cost := AoDHeroData.cost_of(id,true)
		heroes.add_item("%s  ·  %d oro" % [h["nombre"],cost],AoDTheme.emblem(AoDHeroData.class_of(id)))
		heroes.set_item_custom_fg_color(heroes.item_count-1,AoDPedestal.rarity(cost))
	if not hero_ids.is_empty():
		heroes.select(0)
		_select_hero(0)

func _select_hero(index: int) -> void:
	selected_id = str(hero_ids[index])
	_refresh_details()

func _refresh_details() -> void:
	if selected_id.is_empty():
		return
	var id := selected_id
	var h := AoDHeroData.hero(id)
	var kit := AoDSkillKit.kit(id)
	var star := stars.get_selected_id()
	var key := "%s:%d" % [id,star]
	var tex := preview_bank.texture(id,star)
	preview_bank.set_active({key:true})
	portrait.texture = tex if tex != null else AoDTheme.emblem(AoDHeroData.faction_of(id))
	var role := str(AoDHeroData.CLASSES[h["clase"]]["nombre"])
	var fac := str(AoDHeroData.faction_data(h["faccion"])["nombre"])
	var data: Array = AoDHeroData.expansion_roster().filter(func(e): return e["id"] == id)
	var rank := str(data[0]["rango"]).capitalize() if not data.is_empty() else ""
	details.text = "[b]%s  %d★[/b]\n%s · %s · %s\n" % [h["nombre"],star,fac,role,rank]
	var st := AoDSpecialtyData.combat_stats(id,star)
	details.append_text("[b]%s[/b] · Vida %d · ATQ %d · DEF %d\nCrítico %d%% · Daño crítico %d%% · %.2f ataques/s\nReg. PV %.2f%%/s · Reg. maná %.2f/s\n%s\n" % [st["name"],st["hp"],st["atk"],st["armor"],st["crit_chance"],st["crit_damage"],st["attack_speed"],st["hp_regen"],st["mana_regen"],st["passive"]])
	if AoDHeroArtProfiles.has_profile(id):
		details.append_text("[color=#a8ddff]Remodelación 3D por identidad · rig base compartido[/color]\n")
	elif AoDHeroData.is_new_hero(id):
		details.append_text("[color=#cdb9a1]Modelo provisional articulado[/color]\n")
	details.append_text("\n[b]ACTIVAS[/b]\n")
	for a in kit["active"]:
		details.append_text("[color=#e6c083]%s[/color]\n%s\n" % [str(a.get("name",a.get("nombre",""))),a["desc"]])
	details.append_text("\n[b]PASIVAS[/b]\n")
	for passive in kit["passive"]:
		details.append_text("%s · %s\n" % [passive["name"],passive["desc"]])
	details.append_text("\n[b]EX · %s[/b]\n%s\n%s" % ["Disponible" if star==3 else "Requiere 3★",kit["ex"]["name"],kit["ex"]["desc"]])
