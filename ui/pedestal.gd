class_name AoDPedestal extends Button
## A transparent, clickable display stand. The illustration and original textures
## are composited directly over the arena; no card or rectangular backdrop.
var hero_id := ""
var title := ""
var subtitle := ""
var detail := ""
var cost := ""
var tint := Color("#bc965e")
var compact := false
var sold := false
var selected := false
var art: Texture2D
var preview_bank: AoDYuraPreviews
var display_star := 1
var elapsed := 0.0
var _frame := -1
var affordable := true
var _tick := 0.0
static var _textures: Dictionary = {}

static func hero_texture(id: String) -> Texture2D:
	if not _textures.has(id):
		if id == "yura":
			_textures[id] = preload("res://assets/sprites/yura_atlas.webp")
		else:
			_textures[id] = load("res://assets/sprites/%s.webp" % id)
	return _textures[id]

static func rarity(value: int) -> Color:
	return [Color("#d3c9bf"), Color("#7de1ae"), Color("#86b6ff"), Color("#d3a0ff"), Color("#ffd568")][clampi(value - 1, 0, 4)]

func _ready() -> void:
	for key in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	visibility_changed.connect(_visibility)
	_visibility()

func _visibility() -> void:
	set_process(is_visible_in_tree() and not hero_id.is_empty() and not sold)

func present(id: String, caption: String, sub: String, extra: String, price: String, color: Color, is_sold: bool = false, is_selected: bool = false) -> void:
	if hero_id != id:
		elapsed = float(get_index()) * 0.17
	hero_id = id
	title = caption
	subtitle = sub
	detail = extra
	cost = price
	tint = color
	sold = is_sold
	selected = is_selected
	art = hero_texture(id) if not id.is_empty() and not sold else null
	tooltip_text = "%s %s %s %s" % [caption, sub, extra, price]
	_visibility()
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	_tick += delta
	# A small capped animation clock, no nodes or textures recreated per frame.
	if _tick >= 1.0 / 24.0:
		_tick = 0.0
		queue_redraw()

func _oval(center: Vector2, radii: Vector2, color: Color, outline: bool = false, line_width: float = 2.0) -> void:
	var points := PackedVector2Array()
	for i in range(49):
		var a := TAU * float(i) / 48.0
		points.append(center + Vector2(cos(a), sin(a)) * radii)
	if outline:
		draw_polyline(points, color, line_width, true)
	else:
		draw_colored_polygon(points, color)

func _caption(value: String, y: float, px: int, color: Color) -> void:
	if value.is_empty():
		return
	var font := get_theme_default_font()
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	while width > size.x - 12 and px > 16:
		px -= 1
		width = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2((size.x - width) * 0.5, y)
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7 if not compact else 4, Color("#120d1c"))
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y - (36.0 if compact else 155.0))
	var rx := size.x * (0.39 if compact else 0.43)
	var ry := (12.0 if compact else 24.0)
	var bright := selected or is_hovered() or has_focus()
	var color := tint if not sold else Color("#847b88")
	var strength := 0.85 if bright else 0.55
	if compact and hero_id.is_empty():
		strength = 0.3 if not bright else 0.75
	# Layered elliptical stone plinth with brass lip, shadow and rune highlights.
	_oval(center + Vector2(0, ry * 0.65), Vector2(rx * 1.12, ry * 1.35), Color(0.025, 0.015, 0.05, 0.50))
	_oval(center + Vector2(0, ry * 0.36), Vector2(rx, ry), Color("#211829df"))
	_oval(center, Vector2(rx, ry), Color("#2b2234db"))
	_oval(center, Vector2(rx, ry), Color(color, strength), true, 2.5 if compact else 4.0)
	_oval(center, Vector2(rx * 0.76, ry * 0.65), Color(color, strength * 0.75), true, 1.5)
	if not compact:
		for i in 6:
			var angle := TAU * float(i) / 6.0
			var point := center + Vector2(cos(angle) * rx * 0.91, sin(angle) * ry * 0.88)
			draw_circle(point, 3.0, Color(color, 0.9))
	if art != null:
		var breathe := sin(elapsed * 2.5) * (1.0 if compact else 3.0)
		var extent := (116.0 if compact else 316.0) + breathe
		var target := Rect2(center.x - extent * 0.5, center.y - extent + 5.0, extent, extent)
		if not compact:
			# Feathered rarity aura under the hero, not a solid tile.
			for j in range(4, 0, -1):
				_oval(center - Vector2(0, 16), Vector2(rx * (0.54 + j * 0.12), 12.0 + j * 7.0), Color(color, 0.035 + 0.02 * (4 - j)))
		var preview: Texture2D = preview_bank.views[display_star].get_texture() if hero_id == "yura" and preview_bank != null and preview_bank.enabled and preview_bank.views.has(display_star) else null
		if preview != null:
			draw_texture_rect(preview,target,false)
		elif hero_id == "yura":
			_frame = posmod(int(elapsed * 4.0), 4)
			draw_texture_rect_region(art, target, Rect2(_frame * 320, 0, 320, 320))
		else:
			draw_texture_rect(art, target, false)
	if compact:
		_caption(title, size.y - 5, 23, color.lightened(0.17))
	else:
		_caption(title, center.y + 40, 39, color.lightened(0.15))
		_caption(cost, center.y + 72, 32, AoDTheme.GOLD if affordable else Color("#ff9d95"))
		var traits := subtitle.split(" · ")
		if traits.size() == 2:
			_caption(traits[0], center.y + 101, 28, Color("#f0e5f2"))
			_caption(traits[1], center.y + 130, 28, Color("#cdb8e5"))
		else:
			_caption(subtitle, center.y + 101, 28, Color("#f0e5f2"))
		_caption(detail, center.y + 151, 23, Color("#9bf0be"))
