class_name AoDTheme
## Tema visual de la interfaz: paneles de obsidiana, bordes de latón y acentos
## carmesí. Construido en código para que sea fácil de ajustar desde GitHub.

const INK := Color("#141222eb")
const INK_LIGHT := Color("#282039ee")
const BRASS := Color(0.72, 0.56, 0.28)
const BRASS_DIM := Color("#ae8951")
const CRIMSON := Color(0.70, 0.16, 0.24)
const PORCELAIN := Color(0.99, 0.98, 1.0)
const TEXT := Color(0.98, 0.97, 0.99)
const TEXT_DIM := Color("#b1b9cb")
const ALLY := Color(0.25, 0.65, 0.95)
const ENEMY := Color(0.85, 0.25, 0.35)
const GOLD := Color(0.95, 0.80, 0.35)


static func build() -> Theme:
	var theme := Theme.new()
	var heavy := FontVariation.new()
	heavy.base_font = preload("res://assets/fonts/AtriumSans.ttf")
	heavy.variation_embolden = 0.65
	theme.default_font = heavy
	theme.default_font_size = 30
	for type in ["Label", "Button"]:
		theme.set_constant("outline_size", type, 2)
		theme.set_color("font_outline_color", type, Color("#100b19"))

	var panel := StyleBoxFlat.new()
	panel.bg_color = INK
	panel.border_color = BRASS_DIM
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(8)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 4
	panel.content_margin_left = 12
	panel.content_margin_right = 12
	panel.content_margin_top = 10
	panel.content_margin_bottom = 10
	theme.set_stylebox("panel", "PanelContainer", panel)

	var button := StyleBoxFlat.new()
	button.bg_color = Color("#211b30e8")
	button.border_color = BRASS_DIM
	button.set_border_width_all(2)
	button.set_corner_radius_all(16)
	button.border_width_bottom = 4
	button.shadow_color = Color("#100a1eb0")
	button.shadow_size = 4
	button.content_margin_left = 14
	button.content_margin_right = 14
	button.content_margin_top = 5
	button.content_margin_bottom = 5
	theme.set_stylebox("normal", "Button", button)

	var hover := button.duplicate()
	hover.bg_color = Color(0.16, 0.12, 0.18, 0.98)
	hover.border_color = BRASS
	theme.set_stylebox("hover", "Button", hover)

	var pressed := button.duplicate()
	pressed.bg_color = Color(0.22, 0.10, 0.14, 0.98)
	pressed.border_color = CRIMSON
	theme.set_stylebox("pressed", "Button", pressed)

	var disabled := button.duplicate()
	disabled.bg_color = Color(0.07, 0.07, 0.10, 0.9)
	disabled.border_color = Color(0.25, 0.23, 0.28)
	theme.set_stylebox("disabled", "Button", disabled)

	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", PORCELAIN)
	theme.set_color("font_pressed_color", "Button", Color(1, 0.85, 0.9))
	theme.set_color("font_disabled_color", "Button", TEXT_DIM)

	var progress_bg := StyleBoxFlat.new()
	progress_bg.bg_color = Color(0.06, 0.06, 0.10, 0.95)
	progress_bg.border_color = BRASS_DIM
	progress_bg.set_border_width_all(2)
	progress_bg.set_corner_radius_all(3)
	theme.set_stylebox("background", "ProgressBar", progress_bg)

	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = CRIMSON
	progress_fill.set_corner_radius_all(3)
	theme.set_stylebox("fill", "ProgressBar", progress_fill)

	var line_edit := StyleBoxFlat.new()
	line_edit.bg_color = Color(0.07, 0.07, 0.11, 0.95)
	line_edit.border_color = BRASS_DIM
	line_edit.set_border_width_all(2)
	line_edit.set_corner_radius_all(8)
	line_edit.content_margin_left = 8
	line_edit.content_margin_right = 8
	line_edit.content_margin_top = 6
	line_edit.content_margin_bottom = 6
	theme.set_stylebox("normal", "LineEdit", line_edit)
	theme.set_color("font_color", "LineEdit", TEXT)

	theme.set_color("font_color", "Label", TEXT)
	return theme


static func panel_style(bg: Color = INK, border: Color = BRASS_DIM, radius: int = 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(maxi(radius, 12))
	style.border_width_bottom = 3
	style.shadow_color = Color("#100a1e80")
	style.shadow_size = 3
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


static func chip(text: String, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 22)
	return label


# Original heraldic glyphs; each icon is cached once and never allocated per frame.
static var _emblems: Dictionary = {}
static func emblem(key: String) -> Texture2D:
	if _emblems.has(key):
		return _emblems[key]
	var paths := {
		"abisal": '<path d="M12 9 L27 19 L32 8 L37 19 L52 9 L46 39 L32 53 L18 39 Z" fill="#8d274a"/><path d="M19 30 L29 34 M45 30 L35 34 M32 35 V47" fill="none"/>',
		"celestial": '<circle cx="32" cy="23" r="13" fill="none"/><path d="M32 7 V57 M13 29 L32 50 L51 29 M8 22 L22 38 M56 22 L42 38" fill="none"/>',
		"espectral": '<path d="M32 8 C17 11 13 25 18 38 L8 53 L26 46 L32 56 L38 46 L56 53 L46 38 C51 25 47 11 32 8 Z" fill="#6250a8"/><path d="M24 29 H27 M37 29 H40" fill="none"/>',
		"guardian": '<path d="M12 12 L32 7 L52 12 V30 Q49 46 32 56 Q15 46 12 30 Z" fill="#505f79"/><path d="M32 14 V48 M19 29 H45" fill="none"/>',
		"duelista": '<path d="M12 8 L46 42 L56 45 L45 56 L42 46 L8 12 Z M52 8 L18 42 L8 45 L19 56 L22 46 L56 12 Z" fill="#9c394f"/>',
		"tirador": '<path d="M12 10 Q56 32 12 54 L22 32 Z M14 32 H56 L47 23 M56 32 L47 41" fill="none"/>',
		"mistico": '<path d="M32 6 L48 30 L32 43 L16 30 Z" fill="#7957b0"/><path d="M32 43 V58 M10 22 L14 28 M54 22 L50 28" fill="none"/>',
		"blade": '<path d="M52 7 L46 25 L25 46 L17 38 L38 17 Z" fill="#b8c4e1"/><path d="M12 34 L30 52 M20 44 L10 54" fill="none"/>',
		"plate": '<path d="M15 11 L24 8 L32 18 L40 8 L49 11 L57 31 L46 35 V53 H18 V35 L7 31 Z" fill="#545f81"/><path d="M18 35 L32 43 L46 35 M32 18 V42" fill="none"/>',
		"gem": '<path d="M32 6 L53 27 L32 57 L11 27 Z" fill="#7754bc"/><path d="M11 27 H53 M32 6 L23 27 L32 57 L41 27 Z" fill="none"/>',
	}
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><path d="M32 2 L61 18 V46 L32 62 L3 46 V18 Z" fill="#20182d" stroke="#b28a56" stroke-width="2"/><g stroke="#f1d9aa" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">%s</g></svg>' % paths.get(key, paths["gem"])
	var image := Image.new()
	image.load_svg_from_string(svg)
	var texture := ImageTexture.create_from_image(image)
	_emblems[key] = texture
	return texture
