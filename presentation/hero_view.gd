class_name AoDHeroView extends Node3D
## Vista esquelética 3D, dirigida por eventos. La vista nunca decide el daño.

const POS_X = 0.0
const WALK_SPEED := 3.2

var hero_id: String = ""
var star: int = 1
var side: int = 0
var awakened: bool = false

var hero_rig: AoDHeroRig
static var use_yura_3d := true
static var colorblind := false
var team_tag: Label3D
var state_tag: Label3D
var selected_ring: MeshInstance3D
var model_root: Node3D
var aura: Node3D = null
var orbit: Node3D = null

var hp_bar_bg: MeshInstance3D
var hp_bar_fill: MeshInstance3D
var shield_bar: MeshInstance3D
var mana_bg: MeshInstance3D
var mana_fill: MeshInstance3D
var _hp_band := -1
var base_ring: MeshInstance3D
var contact_shadow: MeshInstance3D
var faction_marker: MeshInstance3D
var evolution_ring: MeshInstance3D
var star_label: Node3D
var visual_speed := 1.0
var empowered_weapon: Node3D
var class_id := ""
var accent_color := Color.WHITE
var _seal_active := false
var seal_marker: Node3D = null

const SPRITE_PIXEL_SIZE := 0.0034125
const SPRITE_HEIGHT := 0.54
const BAR_HEIGHT := 1.26
const BOARD_MODEL_SCALE := 0.99
const WIDE_MODEL_SCALE := 0.91
const WIDE_MODEL_IDS := ["iori", "sair", "kael", "ruen"]
const CAMERA_UP := Vector3(0.0, 0.772766, -0.634691)

var anim_state := "idle"
var state_time := 0.0
var time_alive := 0.0
var dead := false
var death_time := 0.0
var move_target := Vector3.ZERO
var moving := false
var facing_angle := 0.0
var target_facing := 0.0
var attack_side := 0
var hit_flash := 0.0
var bob_phase := 0.0
var link_charge := -1.0


func setup(p_hero_id: String, p_star: int, p_side: int) -> void:
	hero_id = p_hero_id
	class_id = AoDHeroData.class_of(hero_id)
	star = p_star
	side = p_side
	_rebuild_model()
	_build_bars()
	_build_base()
	_face_enemy()


func _rebuild_model() -> void:
	if is_instance_valid(model_root):
		remove_child(model_root)
		model_root.queue_free()
	model_root = Node3D.new()
	add_child(model_root)
	model_root.scale = Vector3.ONE * _scale_for_star()
	var config: Dictionary = AoDHeroData.hero(hero_id).get("visual", {})
	var accent := Color(str(config.get("acento", "#b3283c")))
	accent_color = accent
	aura = AoDHeroFactory._build_aura(accent) if awakened or star >= 3 else null
	orbit = AoDHeroFactory._build_orbit(accent.lightened(0.40)) if star >= 3 else null
	if aura != null:
		model_root.add_child(aura)
		aura.scale = Vector3.ONE * (1.25 if star >= 3 else 1.0)
	if orbit != null:
		model_root.add_child(orbit)
	hero_rig = AoDHeroRig.new()
	model_root.add_child(hero_rig)
	hero_rig.setup(hero_id, star, awakened)
	hero_rig.scale = Vector3.ONE * .4125
	hero_rig.pose("idle", 0.0, time_alive, false, facing_angle)


func _scale_for_star() -> float:
	# Escala constante entre poses; ligero crecimiento por estrellas.
	# Long lances / bows / shields remain slightly smaller so their idle
	# silhouettes fit adjacent columns, including when a piece is three-star.
	var fit := WIDE_MODEL_SCALE if AoDHeroData.model_id(hero_id) in WIDE_MODEL_IDS else BOARD_MODEL_SCALE
	match star:
		2: return 1.5 * fit
		3: return 1.56 * fit
		_: return 1.44 * fit


func set_star(p_star: int) -> void:
	if star == p_star:
		return
	star = p_star
	_rebuild_model()
	if star_label != null:
		_draw_stars()
	_update_evolution_ring()
	_apply_bars()


func set_awakened(p_awakened: bool) -> void:
	if awakened == p_awakened:
		return
	awakened = p_awakened
	_rebuild_model()
	_apply_bars()
	if awakened:
		play_state("awaken")


func _build_bars() -> void:
	hp_bar_bg = _bar(Color(0.05, 0.04, 0.08), 0.52, 0.064)
	hp_bar_fill = _bar(Color("#43cb82") if side == 0 and not colorblind else team_color(), 0.50, 0.054)
	shield_bar = _bar(Color(0.55, 0.75, 1.0), 0.40, 0.02)
	shield_bar.visible = false
	mana_bg = _bar(Color("#151426"), 0.42, 0.045)
	mana_fill = _bar(Color("#63b5ff"), 0.40, 0.033)
	mana_bg.position = CAMERA_UP * (BAR_HEIGHT - 0.065)
	mana_fill.position = mana_bg.position
	mana_bg.hide()
	mana_fill.hide()
	star_label = Node3D.new()
	star_label.rotation.x = -0.687608
	add_child(star_label)
	_draw_stars()
	team_tag = Label3D.new()
	team_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	team_tag.font_size = 36
	team_tag.pixel_size = .0045
	team_tag.no_depth_test = true
	team_tag.outline_size = 9
	team_tag.text = "● A" if side == 0 else "◆ R"
	team_tag.modulate = team_color()
	add_child(team_tag)
	state_tag = Label3D.new()
	state_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	state_tag.font_size = 30
	state_tag.pixel_size = .0037
	state_tag.no_depth_test = true
	state_tag.outline_size = 8
	add_child(state_tag)
	_apply_bars()


func _draw_stars() -> void:
	for child in star_label.get_children():
		star_label.remove_child(child)
		child.queue_free()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a := PI * 0.5 + TAU * i / 10.0
		var b := PI * 0.5 + TAU * (i + 1) / 10.0
		var ra := 0.073 if i % 2 == 0 else 0.031
		var rb := 0.031 if i % 2 == 0 else 0.073
		mesh.surface_add_vertex(Vector3.ZERO)
		mesh.surface_add_vertex(Vector3(cos(a), sin(a), 0) * ra)
		mesh.surface_add_vertex(Vector3(cos(b), sin(b), 0) * rb)
	mesh.surface_end()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color("#ffd36c")
	for i in star:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position.x = (i - (star - 1) * 0.5) * 0.16
		star_label.add_child(mi)


func _bar(color: Color, width: float, height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(width, height)
	mi.mesh = mesh
	mi.material_override = AoDMaterials.unshaded(color)
	mi.position = CAMERA_UP * BAR_HEIGHT
	mi.rotation.x = -0.687608
	add_child(mi)
	return mi


func _apply_bars() -> void:
	if hp_bar_fill == null:
		return
	hp_bar_fill.scale.x = 1.0
	hp_bar_fill.position.x = 0.0
	var height := BAR_HEIGHT + (star - 1) * 0.065
	shield_bar.position = CAMERA_UP * (height + 0.05)
	hp_bar_bg.position = CAMERA_UP * height
	hp_bar_fill.position = hp_bar_bg.position
	mana_bg.position = CAMERA_UP * (height - 0.065)
	mana_fill.position = mana_bg.position
	star_label.position = CAMERA_UP * (height + 0.13)
	if team_tag != null:
		team_tag.position = CAMERA_UP * height + Vector3(-.37,0,0)
		state_tag.position = CAMERA_UP * (height+.26)


func _build_base() -> void:
	contact_shadow = MeshInstance3D.new()
	var shadow_quad := QuadMesh.new()
	shadow_quad.size = Vector2(0.92, 0.63)
	contact_shadow.mesh = shadow_quad
	var shadow_mat := ShaderMaterial.new()
	shadow_mat.shader = preload("res://shaders/contact_shadow.gdshader")
	shadow_mat.render_priority = -2
	contact_shadow.material_override = shadow_mat
	contact_shadow.rotation.x = -PI / 2.0
	contact_shadow.position = Vector3(0.06, -0.020, 0.035)
	add_child(contact_shadow)
	base_ring = MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.20
	mesh.outer_radius = 0.30
	mesh.rings = 20 if side == 0 else 4
	mesh.ring_segments = 8
	base_ring.mesh = mesh
	var color := team_color()
	base_ring.material_override = AoDMaterials.unshaded(color)
	base_ring.position = Vector3(0, 0.025, 0)
	base_ring.scale = Vector3(1, 0.35, 1)
	add_child(base_ring)
	selected_ring = MeshInstance3D.new()
	var sr := TorusMesh.new()
	sr.inner_radius = .32
	sr.outer_radius = .35
	sr.rings = 20
	selected_ring.mesh = sr
	selected_ring.position.y = .028
	selected_ring.scale.y = .25
	selected_ring.material_override = AoDMaterials.unshaded(Color("#ffdf8a"))
	add_child(selected_ring)
	selected_ring.hide()
	evolution_ring = MeshInstance3D.new()
	var rim := TorusMesh.new()
	rim.inner_radius = 0.25
	rim.outer_radius = 0.27
	rim.rings = 16
	rim.ring_segments = 8
	evolution_ring.mesh = rim
	evolution_ring.position = Vector3(0, 0.035, 0)
	evolution_ring.scale = Vector3(1, 0.35, 1)
	add_child(evolution_ring)
	_update_evolution_ring()

	var faction := AoDHeroData.faction_of(hero_id)
	var faction_color: Color = AoDHeroData.faction_data(faction)["color"]
	var gem := MeshInstance3D.new()
	var gem_mesh := PrismMesh.new()
	gem_mesh.size = Vector3(0.05, 0.05, 0.05)
	gem.mesh = gem_mesh
	gem.material_override = AoDMaterials.flat(faction_color, 0.5)
	gem.position = Vector3(0, 0.06, -0.19)
	add_child(gem)
	faction_marker = gem


func _update_evolution_ring() -> void:
	if evolution_ring == null:
		return
	evolution_ring.visible = star >= 2 and not dead
	evolution_ring.material_override = AoDMaterials.additive(Color("#e6c68a") if star == 2 else Color("#bfa2ff"), 1.0 if star == 2 else 1.65)


func set_seal_marker(active: bool) -> void:
	if active == _seal_active:
		return
	_seal_active = active
	if seal_marker != null:
		seal_marker.queue_free()
		seal_marker = null
	if not active:
		return
	seal_marker = Node3D.new()
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.10
	mesh.outer_radius = 0.125
	ring.mesh = mesh
	ring.material_override = AoDMaterials.additive(Color(1.0, 0.85, 0.45), 1.8)
	ring.position = Vector3(0, 0.05, 0)
	seal_marker.add_child(ring)
	add_child(seal_marker)


func _face_enemy() -> void:
	target_facing = -0.25 if side == 0 else PI + 0.25
	facing_angle = target_facing


func face_point(world_pos: Vector3) -> void:
	var local := world_pos - global_position
	var angle := atan2(local.x, local.z)
	# Los héroes miran hacia -Z en reposo; el ángulo se compensa.
	target_facing = angle


func set_moving(p_moving: bool) -> void:
	moving = p_moving


func set_hp_ratio(ratio: float, shield_ratio: float = 0.0) -> void:
	if hp_bar_fill == null:
		return
	ratio = clampf(ratio, 0.0, 1.0)
	hp_bar_fill.scale.x = maxf(0.001, ratio)
	hp_bar_fill.position.x = -0.25 * (1.0 - ratio)
	hp_bar_fill.material_override = AoDMaterials.unshaded(Color("#43cb82") if side == 0 and not colorblind else team_color()) if _hp_band != side+int(colorblind)*2 else hp_bar_fill.material_override
	_hp_band = side+int(colorblind)*2
	shield_bar.visible = shield_ratio > 0.001
	if shield_bar.visible:
		shield_bar.scale.x = clampf(shield_ratio, 0.001, 1.0)
		shield_bar.position.x = -0.20 * (1.0 - clampf(shield_ratio, 0.0, 1.0))


func set_mana_ratio(ratio: float, active: bool = true) -> void:
	if mana_fill == null:
		return
	ratio = clampf(ratio, 0.0, 1.0)
	mana_bg.visible = active and not dead
	mana_fill.visible = active and not dead and ratio > 0.001
	mana_fill.scale.x = maxf(0.001, ratio)
	mana_fill.position.x = -0.20 * (1.0 - ratio)


func play_state(p_state: String) -> void:
	anim_state = p_state
	state_time = 0.0
	match p_state:
		"attack":
			attack_side = (attack_side + 1) % 2
		"death":
			dead = true
			base_ring.hide()
			evolution_ring.hide()
			contact_shadow.hide()
			faction_marker.hide()
			star_label.hide()
			team_tag.hide()
			state_tag.hide()
			selected_ring.hide()
			if seal_marker != null:
				seal_marker.hide()
			set_mana_ratio(0.0, false)
			death_time = 0.0
			if hp_bar_bg != null:
				hp_bar_bg.visible = false
			if hp_bar_fill != null:
				hp_bar_fill.visible = false
			if shield_bar != null:
				shield_bar.visible = false


func _process(delta: float) -> void:
	delta *= visual_speed
	time_alive += delta
	state_time += delta
	if dead:
		death_time += delta
		hero_rig.pose("death", death_time, time_alive, false, facing_angle)
		if death_time >= 1.4:
			model_root.hide()
		return
	facing_angle = lerp_angle(facing_angle, target_facing, minf(1.0, delta * 10.0))
	var duration := AoDHeroRig.DURATIONS
	if duration.has(anim_state) and state_time > float(duration[anim_state]):
		anim_state = "idle"
	hero_rig.pose(anim_state, state_time, time_alive, moving, facing_angle)
	_animate_common(delta)


func reset_for_preparation() -> void:
	dead = false
	death_time = 0.0
	moving = false
	set_awakened(false)
	play_state("idle")
	model_root.position.y = 0.0
	model_root.show()
	_face_enemy()
	hero_rig.pose("idle", 0.0, time_alive, false, facing_angle)
	hp_bar_bg.show()
	hp_bar_fill.show()
	base_ring.show()
	_update_evolution_ring()
	contact_shadow.show()
	faction_marker.show()
	star_label.show()
	team_tag.show()
	state_tag.text = ""
	state_tag.show()
	if seal_marker != null:
		seal_marker.show()
	set_hp_ratio(1.0, 0.0)
	set_mana_ratio(0.0, false)


func _animate_common(delta: float) -> void:
	if orbit != null:
		for i in orbit.get_child_count():
			var shard := orbit.get_child(i) as Node3D
			var angle := time_alive * 1.8 + i * TAU / 3.0
			shard.position = Vector3(cos(angle) * 0.24, 0.95 + sin(angle * 1.3) * 0.06, sin(angle) * 0.10 + 0.12)
			shard.rotation = Vector3(angle, angle * 0.7, angle * 0.4)
	if aura != null:
		aura.rotation.y += delta * 1.5
		aura.scale = Vector3.ONE * ((1.25 if star >= 3 else 1.0) + sin(time_alive * 3.0) * 0.05)
	if evolution_ring != null and evolution_ring.visible:
		var pulse := 1.0 + sin(time_alive * 2.8) * (.08 if star >= 3 else .04)
		evolution_ring.scale = Vector3(pulse, .35, pulse)
	if seal_marker != null:
		seal_marker.rotation.y += delta * 2.0
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta * 4.0)


func flash_hit() -> void:
	hit_flash = 1.0
	# A hit must not cancel an attack wind-up or casting choreography.
	if anim_state in ["idle", "walk", "hurt"]:
		play_state("hurt")

func set_visual_speed(value: float) -> void:
	visual_speed = value

func refresh_visual_mode() -> void:
	pass # All quality profiles use the same real rig, never a sprite substitute.


func team_color() -> Color:
	if colorblind: return Color("#5abaff") if side == 0 else Color("#f3ae48")
	return Color("#50d4ff") if side == 0 else Color("#ff526a")

func refresh_team() -> void:
	if base_ring != null:
		base_ring.material_override = AoDMaterials.unshaded(team_color())
		team_tag.modulate = team_color()
		_hp_band = -1
		set_hp_ratio(hp_bar_fill.scale.x)

func set_selected_glow(active: bool) -> void:
	if selected_ring != null: selected_ring.visible = active and not dead

func set_status(unit: AoDBattleUnit,step: int,link_energy: int = -1) -> void:
	if state_tag == null: return
	var statuses := []
	if unit.frozen_until > step: statuses.append("HIELO")
	elif unit.is_stunned(step): statuses.append("ATURD.")
	if not unit.burns.is_empty(): statuses.append("FUEGO")
	if unit.has_barrier(): statuses.append("ESCUDO")
	if not unit.atk_debuffs.is_empty() or not unit.armor_debuffs.is_empty(): statuses.append("DEBIL.")
	if link_energy >= 0: statuses.append("L%d" % link_energy)
	state_tag.text = " ".join(statuses)
	state_tag.modulate = Color("#b4e4ff") if unit.frozen_until > step else Color("#f8d6a2")
