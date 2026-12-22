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


# Original heraldic glyphs. Each icon is rasterized from its small vector shape once.
# Factions have distinct silhouettes; elemental links use the actual recipe keys.
static var _emblems: Dictionary = {}
const _HERALDRY := {
	"abisal": ["#ac2447", "#ffccaa", '<path d="M14 9 L26 20 32 13 38 20 50 9 47 33 41 45 32 53 23 45 17 33Z" fill="#8e2949"/><path d="M13 11 26 22 23 35 17 30M51 11 38 22 41 35 47 30" fill="#c74860"/><path d="M21 32 29 35 25 39M43 32 35 35 39 39" fill="#ffead0" stroke-width="1.6"/><path d="M32 26 28 43 32 50 36 43Z" fill="#562445" stroke="#ffcfad" stroke-width="1.5"/>'],
	"celestial": ["#dba44b", "#fff6bd", '<circle cx="32" cy="17" r="8" fill="none" stroke="#fff9d5"/><path d="M32 19 29 30 13 20 16 35 25 43 32 54 39 43 48 35 51 20 35 30Z" fill="#fcdf90"/><path d="M17 25 24 36 30 39M47 25 40 36 34 39M32 29V48" fill="none" stroke="#8f6a42" stroke-width="1.8"/><path d="M30 8 32 4 34 8" fill="none" stroke-width="1.7"/>'],
	"espectral": ["#7d5cc4", "#d9c7ff", '<path d="M32 10 Q11 15 15 38 L7 49 23 45 32 54 40 46 57 49 49 37 Q53 16 32 10Z" fill="#654f99"/><path d="M32 17 Q19 25 22 37 Q32 45 42 37 Q45 25 32 17Z" fill="#252039"/><path d="M25 30H28M36 30H39M30 37H34" stroke="#e8d7ff" stroke-width="2.5"/><path d="M14 43 21 39M50 43 43 39" fill="none" stroke="#bb9af7"/>'],
	"draconico": ["#bf5b36", "#ffe2ae", '<path d="M13 48 19 36 14 26 22 29 25 17 23 10 33 19 37 12 40 26 51 28 46 35 39 35 43 44 36 51 30 43 25 51Z" fill="#994f3b"/><path d="M21 32 28 29 29 23 36 26 47 30 42 32 35 32 31 41 25 42Z" fill="#e5a057"/><path d="M33 28 38 27" stroke="#fff4be"/><path d="M46 37 51 41 46 45" fill="none" stroke="#ffad6e"/>'],
	"tecnomante": ["#2683b4", "#a4efff", '<path d="M18 18H46V46H18Z" fill="#2c617d"/><path d="M24 11V18M32 11V18M40 11V18M24 46V53M32 46V53M40 46V53M11 24H18M11 32H18M11 40H18M46 24H53M46 32H53M46 40H53" fill="none" stroke="#5bddee" stroke-width="2.5"/><path d="M33 20 24 34H31L29 44 41 29H34Z" fill="#e7fbff" stroke="#b3faff" stroke-width="1.4"/>'],
	"primordial": ["#3e9b51", "#c1ef9d", '<path d="M32 9 42 19 40 24 53 28 44 37 36 37 36 45 45 51 35 49 32 55 29 49 19 51 28 45 28 37 20 37 11 28 24 24 22 19Z" fill="#417b45"/><path d="M32 14V48M32 29 24 22M32 29 40 22M31 36 21 29M33 36 43 29" stroke="#d2f0a9" fill="none" stroke-width="2"/><path d="M17 16 20 12M47 16 44 12M10 38 14 41M54 38 50 41" stroke="#75cf82" stroke-width="1.5"/>'],
	"glacial": ["#4d9ec2", "#d9f8ff", '<path d="M32 8 45 23 44 40 32 55 20 40 19 23Z" fill="#76cee6"/><path d="M32 8 32 55M19 23 32 31 45 23M20 40 32 31 44 40" fill="none" stroke="#ecfdff" stroke-width="1.8"/><path d="M10 25 19 29M10 39 20 35M54 25 45 29M54 39 44 35" fill="none" stroke="#9de4ff"/><path d="M32 13 43 24 32 31Z" fill="#d8f9ff" stroke="none"/>'],
	"infernal": ["#df4b36", "#ffd186", '<path d="M33 9 Q39 19 37 27 Q45 23 47 17 Q53 30 48 39 Q57 37 50 49 Q32 59 17 47 Q10 39 17 27 Q17 35 24 35 Q20 22 33 9Z" fill="#dc4836"/><path d="M32 30 Q38 38 37 42 Q45 39 42 48 Q32 55 24 47 Q20 41 27 36 27 43 32 43Z" fill="#ffd171" stroke="#ffdd99" stroke-width="1.8"/>'],
	"tempestario": ["#8ea630", "#e7f9a8", '<path d="M13 38 Q8 18 29 11 47 9 54 28 Q39 15 24 25 16 31 20 39 25 47 37 44 Q27 56 16 48Z" fill="#abc255"/><path d="M51 26 Q56 46 35 53 17 55 10 36 Q25 49 40 39 48 33 44 25 39 17 27 20 Q37 8 48 16Z" fill="#5a823e"/><path d="M32 25 39 32 32 39 25 32Z" fill="#f1ffd7" stroke="#d5ef9a" stroke-width="1.6"/>'],
	"oceanico": ["#2f71bd", "#9cdeff", '<path d="M9 43 Q14 30 27 25 Q39 22 39 15 Q51 18 51 32 Q46 30 43 35 Q54 37 54 44 Q44 52 36 48 Q29 43 24 48 Q16 53 9 43Z" fill="#347fba"/><path d="M15 39 Q25 29 35 32 Q47 30 42 20 Q52 25 46 35 M11 44 Q20 51 28 43 Q34 39 42 46 Q48 50 54 44" fill="none" stroke="#b6edff"/><path d="M31 12V25M25 13V19L31 22 37 19V13" fill="none" stroke="#d5f3ff" stroke-width="2"/>'],
	"astral": ["#9255b1", "#f4cdfa", '<path d="M32 9 37 24 52 32 37 40 32 55 27 40 12 32 27 24Z" fill="#b57bd1"/><path d="M51 23 Q58 33 39 46 Q20 54 12 42 Q7 34 24 20 Q43 10 51 23Z" fill="none" stroke="#efc7ff" stroke-width="1.7"/><circle cx="32" cy="32" r="7" fill="#fff2f9" stroke="none"/><circle cx="49" cy="15" r="2" fill="#f6d9ff" stroke="none"/>'],
	"sanguinario": ["#ae2d53", "#ffa8bd", '<path d="M32 9 Q38 21 46 29 Q55 41 44 50 Q32 58 20 50 Q9 41 18 29 Q26 20 32 9Z" fill="#a7284c"/><path d="M15 25 25 33 22 43 29 37 32 47 35 37 42 43 39 33 49 25" fill="#ffe0c8" stroke-width="1.6"/><path d="M31 14 25 26 27 30" fill="none" stroke="#f46a96" stroke-width="2"/>'],
	"cronomante": ["#4e9e90", "#d2f8df", '<circle cx="32" cy="32" r="22" fill="#255d56" stroke="#a5eace" stroke-width="1.8"/><path d="M20 15H44L42 24 34 32 42 40 44 49H20L22 40 30 32 22 24Z" fill="#9dd4af"/><path d="M20 15H44M20 49H44M24 22 32 30 40 22M25 44 32 35 39 44Z" fill="#3d6e67" stroke="#e5f9d8" stroke-width="1.5"/><path d="M32 8V12M32 52V56M8 32H12M52 32H56" stroke="#bcebc8" stroke-width="1.5"/>'],
	"umbrio": ["#633b91", "#bda0e8", '<path d="M39 10 Q13 9 12 32 Q11 54 35 54 Q47 53 54 41 Q38 46 30 32 Q22 19 39 10Z" fill="#63457c"/><path d="M39 11 Q26 24 36 33 Q44 39 53 38" fill="none" stroke="#9886cc" stroke-width="2"/><path d="M47 13 36 37 31 39 32 33 44 13Z" fill="#e1d3ff" stroke="#d3bbe8" stroke-width="1.4"/><path d="M32 34 40 41" stroke="#efdcff" stroke-width="2.3"/>'],
	"arcano": ["#9a64bf", "#f7ccff", '<path d="M10 19 Q22 15 32 21 Q42 15 54 19V43Q42 39 32 48Q22 39 10 43Z" fill="#704b9b"/><path d="M32 21V48M16 25 25 27M16 32 25 34M48 25 39 27M48 32 39 34" fill="none" stroke="#dfbbff" stroke-width="1.8"/><path d="M32 7 36 14 43 17 36 20 32 27 28 20 21 17 28 14Z" fill="#ffe4ff" stroke-width="1.5"/>'],
	"luz_lunar": ["#475f97","#d6eaff", '<path d="M38 9Q14 9 11 32Q10 48 26 54Q43 59 54 40Q37 47 28 34Q20 20 38 9Z" fill="#a7c9f8"/><path d="M43 9 46 17 54 20 46 23 43 31 40 23 32 20 40 17Z" fill="#f0faff"/><circle cx="48" cy="33" r="2" fill="#e8f5ff"/>'],
	"solar": ["#bb5728","#ffdc82", '<circle cx="32" cy="32" r="13" fill="#ffac3c"/><path d="M32 5 38 17 47 10 48 22 59 24 50 32 59 40 48 42 47 54 38 47 32 59 26 47 17 54 16 42 5 40 14 32 5 24 16 22 17 10 26 17Z" fill="none" stroke="#ffd27a" stroke-width="2.6"/><path d="M32 20 36 30 46 32 36 36 32 44 28 36 18 32 28 30Z" fill="#fff1b0"/>'],
	"agua+trueno": ["#32a3df", "#ffe97a", '<path d="M10 44 16 29 28 19 40 13 48 20 42 25 53 29 45 35 35 33 27 42 19 53Z" fill="#2689bf"/><path d="M20 32 31 24 40 23 43 29 34 28 25 40Z" fill="#a6edff" stroke-width="1.4"/><path d="M35 11 25 27 34 26 29 41 46 20 36 21Z" fill="#ffea75" stroke="#fff9cc" stroke-width="1.5"/><circle cx="44" cy="24" r="2" fill="#071c40" stroke="none"/>'],
	"fuego+viento": ["#df543a", "#ffcd83", '<path d="M11 23 Q27 11 44 18 Q53 22 50 32 Q47 42 30 43 Q17 43 14 35 Q25 41 38 35 Q46 30 36 27 Q24 24 11 23Z" fill="#f3793d"/><path d="M17 42 Q27 48 41 42 Q35 53 25 52 Q18 48 17 42ZM28 15 Q35 6 48 12 43 15 42 19Z" fill="#ffb347"/><path d="M14 29 Q25 31 34 28M29 46 34 44" fill="none" stroke="#ffe5ac" stroke-width="1.8"/>'],
	"agua+hielo": ["#46a6cb", "#def9ff", '<path d="M11 17 19 12 24 20V44L19 50 11 45ZM40 20 45 12 53 17V45L45 50 40 44Z" fill="#7ccee8"/><path d="M32 10 42 25 40 41 32 53 24 41 22 25Z" fill="#afe7f0" stroke="#e6fcff" stroke-width="1.8"/><path d="M32 10V53M22 25 32 33 42 25M14 33H20M44 33H50" fill="none" stroke="#f0fdff" stroke-width="1.8"/>'],
	"fuego+oscuridad": ["#8a3baf", "#ff926f", '<path d="M15 25 Q10 37 22 49 Q42 61 50 41 Q52 32 44 25 Q43 36 36 36 Q40 18 30 8 Q30 22 23 28 Q20 35 15 25Z" fill="#87379b"/><path d="M31 31 Q38 42 37 46 Q32 52 27 46 Q23 41 31 31Z" fill="#f56e51" stroke="#ffb38d"/><path d="M11 17 22 22M53 17 42 22M17 12 26 19M47 12 38 19" fill="none" stroke="#e2a5ff" stroke-width="1.6"/>'],
	"agua+luz": ["#289ac6", "#ffe3a1", '<circle cx="32" cy="17" r="8" fill="none" stroke="#ffe5a1" stroke-width="2.3"/><path d="M14 27 32 21 50 27V37 Q48 48 32 54 Q16 48 14 37Z" fill="#358abc" stroke="#f8dd91"/><path d="M29 26H35V33H42V39H35V46H29V39H22V33H29Z" fill="#fff1b4" stroke="none"/><path d="M12 21 20 16M52 21 44 16M11 44 20 48M53 44 44 48" fill="none" stroke="#bff1ff" stroke-width="1.8"/>'],
	"trueno+viento": ["#a4ad42", "#fff7aa", '<path d="M10 26 Q10 18 21 18 Q23 10 34 14 Q43 12 47 20 Q57 20 55 30 Q55 36 48 36H14 Q6 32 10 26Z" fill="#96ab6d"/><path d="M33 25 21 40 31 38 27 54 46 34 36 35Z" fill="#ffdc57" stroke="#fff4bd" stroke-width="1.6"/><path d="M11 42H21M43 42H53M12 49 20 49M44 49H52" stroke="#e3f0b3" stroke-width="2"/>'],
	"fuego+tierra": ["#ac6035", "#ffd48d", '<path d="M9 49 24 24 28 31 36 31 40 24 55 49Z" fill="#76534c"/><path d="M24 24 28 31 36 31 40 24M19 42 27 37 35 42 40 36 47 45" fill="none" stroke="#fc9862" stroke-width="2.8"/><path d="M32 8 Q41 19 37 27 L32 31 27 27 Q22 18 32 8Z" fill="#ef6540" stroke="#ffd88e" stroke-width="1.8"/><path d="M11 51 20 47 26 53M53 51 44 47 38 53" fill="none" stroke="#e6b276" stroke-width="1.8"/>'],
	"luz+oscuridad": ["#9b5aa6", "#ffe6a6", '<path d="M32 11 Q11 11 11 32 Q11 53 32 53Z" fill="#f5d27d"/><path d="M32 11 Q53 11 53 32 Q53 53 32 53Z" fill="#644391"/><circle cx="32" cy="32" r="13" fill="#272133" stroke="#ffe1aa" stroke-width="1.8"/><path d="M32 19 Q19 32 32 45 Q27 32 32 19Z" fill="#fbe6b8" stroke="none"/><path d="M32 6V10M32 54V58M6 32H10M54 32H58M13 13 18 18M51 13 46 18M13 51 18 46M51 51 46 46" stroke-width="1.5"/>'],
	"hielo+trueno": ["#4bb9d8", "#fff6ba", '<path d="M28 9 43 24 38 37 43 48 29 54 12 36 18 19Z" fill="#a1e9f5"/><path d="M28 9 26 24 12 36M26 24 38 37 29 54" fill="none" stroke="#e6fcff" stroke-width="1.8"/><path d="M43 8 32 27 42 26 33 42 54 21 44 22Z" fill="#ffee7d" stroke="#fffad5" stroke-width="1.5"/><path d="M41 40 49 42 53 48 43 49" fill="#74d8ef" stroke-width="1.5"/>'],
}

static func emblem(key: String) -> Texture2D:
	if _emblems.has(key):
		return _emblems[key]
	var legacy := {
		"guardian": '<path d="M12 12 L32 7 L52 12 V30 Q49 46 32 56 Q15 46 12 30 Z" fill="#505f79"/><path d="M32 14 V48 M19 29 H45" fill="none"/>',
		"duelista": '<path d="M12 8 L46 42 L56 45 L45 56 L42 46 L8 12 Z M52 8 L18 42 L8 45 L19 56 L22 46 L56 12 Z" fill="#9c394f"/>',
		"tirador": '<path d="M12 10 Q56 32 12 54 L22 32 Z M14 32 H56 L47 23 M56 32 L47 41" fill="none"/>',
		"mistico": '<path d="M32 6 L48 30 L32 43 L16 30 Z" fill="#7957b0"/><path d="M32 43 V58 M10 22 L14 28 M54 22 L50 28" fill="none"/>',
		"blade": '<path d="M52 7 L46 25 L25 46 L17 38 L38 17 Z" fill="#b8c4e1"/><path d="M12 34 L30 52 M20 44 L10 54" fill="none"/>',
		"plate": '<path d="M15 11 L24 8 L32 18 L40 8 L49 11 L57 31 L46 35 V53 H18 V35 L7 31 Z" fill="#545f81"/><path d="M18 35 L32 43 L46 35 M32 18 V42" fill="none"/>',
		"gem": '<path d="M32 6 L53 27 L32 57 L11 27 Z" fill="#7754bc"/><path d="M11 27 H53 M32 6 L23 27 L32 57 L41 27 Z" fill="none"/>',
	}
	var svg: String
	if _HERALDRY.has(key):
		var art: Array = _HERALDRY[key]
		# Border and outer shadow remain dark to read at small sizes; colored
		# inset lines convey faction/element without relying on color alone.
		var frame := 'M32 2 L61 18 V46 L32 62 L3 46 V18 Z'
		var inset := 'M32 6 L57 20 V44 L32 58 L7 44 V20 Z'
		if key.contains("+"):
			frame = 'M32 2 L61 14 V50 L32 62 L3 50 V14 Z'
			inset = 'M32 7 L56 17 V47 L32 57 L8 47 V17 Z'
		svg = '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><defs><linearGradient id="ground" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s" stop-opacity=".40"/><stop offset="1" stop-color="#15101e"/></linearGradient></defs><path d="%s" fill="#100c18" stroke="#c19a62" stroke-width="2"/><path d="%s" fill="#23182d" stroke="%s" stroke-width="1.35"/><path d="%s" fill="url(#ground)" stroke="none"/><g stroke="%s" stroke-width="2.3" stroke-linejoin="round" stroke-linecap="round">%s</g></svg>' % [art[0],frame,inset,art[0],inset,art[1],art[2]]
	else:
		svg = '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><path d="M32 2 L61 18 V46 L32 62 L3 46 V18 Z" fill="#20182d" stroke="#b28a56" stroke-width="2"/><g stroke="#f1d9aa" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">%s</g></svg>' % legacy.get(key, legacy["gem"])
	var icon_image := Image.new()
	if icon_image.load_svg_from_string(svg) != OK:
		# Don't cache a failed raster; the simple gem is a safe fallback.
		if key != "gem":
			return emblem("gem")
		return null
	var texture := ImageTexture.create_from_image(icon_image)
	_emblems[key] = texture
	return texture
