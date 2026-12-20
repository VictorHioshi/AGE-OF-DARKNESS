class_name AoDHeroView extends Node3D
## Vista articulada de una unidad: construcción del modelo, animación procedural
## (reposo, desplazamiento, ataque, habilidad, daño, caída y despertar) y
## evolución visual por estrellas. La vista nunca decide el daño.

const POS_X = 0.0
const WALK_SPEED := 3.2

var hero_id: String = ""
var star: int = 1
var side: int = 0
var awakened: bool = false

var model_root: Node3D
var visual: Node3D
var joints: Dictionary = {}
var aura: Node3D = null
var orbit: Node3D = null

var hp_bar_bg: MeshInstance3D
var hp_bar_fill: MeshInstance3D
var shield_bar: MeshInstance3D
var base_ring: MeshInstance3D
var seal_marker: Node3D = null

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
	star = p_star
	side = p_side
	_rebuild_model()
	_build_bars()
	_build_base()
	_face_enemy()


func _rebuild_model() -> void:
	if model_root != null:
		model_root.queue_free()
	var built := AoDHeroFactory.build(hero_id, star, awakened)
	model_root = built["root"]
	add_child(model_root)
	visual = built["visual"]
	joints = built
	aura = built.get("aura")
	orbit = built.get("orbit")
	# La escala se mantiene constante entre poses y evoluciones.
	model_root.scale = Vector3.ONE * _scale_for_star()


func _scale_for_star() -> float:
	# Escala constante entre poses; ligero crecimiento por estrellas.
	match star:
		2: return 1.5
		3: return 1.56
		_: return 1.44


func set_star(p_star: int) -> void:
	if star == p_star:
		return
	star = p_star
	_rebuild_model()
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
	hp_bar_bg = _bar(Color(0.05, 0.04, 0.08), 0.42, 0.045)
	hp_bar_fill = _bar(Color(0.35, 0.85, 0.55), 0.40, 0.035)
	shield_bar = _bar(Color(0.55, 0.75, 1.0), 0.40, 0.02)
	shield_bar.visible = false
	_apply_bars()


func _bar(color: Color, width: float, height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(width, height)
	mi.mesh = mesh
	mi.material_override = AoDMaterials.unshaded(color)
	mi.position = Vector3(0, 1.28, 0)
	mi.rotation.x = -0.55
	add_child(mi)
	return mi


func _apply_bars() -> void:
	if hp_bar_fill == null:
		return
	hp_bar_fill.scale.x = 0.5
	hp_bar_fill.position.x = -0.10
	shield_bar.position = Vector3(0, 1.33, 0)
	hp_bar_bg.position = Vector3(0, 1.28, 0)


func _build_base() -> void:
	base_ring = MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.16
	mesh.outer_radius = 0.21
	mesh.rings = 20
	base_ring.mesh = mesh
	var color := Color(0.25, 0.65, 0.95) if side == 0 else Color(0.85, 0.25, 0.35)
	base_ring.material_override = AoDMaterials.flat(color, 0.35, 0.0, 0.4)
	base_ring.position = Vector3(0, 0.025, 0)
	base_ring.scale = Vector3(1, 0.35, 1)
	add_child(base_ring)

	var faction := AoDHeroData.faction_of(hero_id)
	var faction_color: Color = AoDHeroData.FACTIONS[faction]["color"]
	var gem := MeshInstance3D.new()
	var gem_mesh := PrismMesh.new()
	gem_mesh.size = Vector3(0.05, 0.05, 0.05)
	gem.mesh = gem_mesh
	gem.material_override = AoDMaterials.flat(faction_color, 0.5)
	gem.position = Vector3(0, 0.06, -0.19)
	add_child(gem)


func set_seal_marker(active: bool) -> void:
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
	target_facing = 0.0 if side == 0 else PI
	facing_angle = target_facing


func face_point(world_pos: Vector3) -> void:
	var local := world_pos - global_position
	var angle := atan2(local.x, local.z)
	# Los héroes miran hacia -Z en reposo; el ángulo se compensa.
	target_facing = angle + PI if side == 1 else angle


func set_moving(p_moving: bool) -> void:
	moving = p_moving


func set_hp_ratio(ratio: float, shield_ratio: float = 0.0) -> void:
	if hp_bar_fill == null:
		return
	ratio = clampf(ratio, 0.0, 1.0)
	hp_bar_fill.scale.x = maxf(0.001, ratio)
	hp_bar_fill.position.x = -0.20 * (1.0 - ratio)
	hp_bar_fill.material_override = AoDMaterials.unshaded(
		Color(0.35, 0.85, 0.55) if ratio > 0.5 else (Color(0.92, 0.75, 0.25) if ratio > 0.25 else Color(0.9, 0.25, 0.3))
	)
	shield_bar.visible = shield_ratio > 0.001
	if shield_bar.visible:
		shield_bar.scale.x = clampf(shield_ratio, 0.001, 1.0)
		shield_bar.position.x = -0.20 * (1.0 - clampf(shield_ratio, 0.0, 1.0))


func play_state(p_state: String) -> void:
	anim_state = p_state
	state_time = 0.0
	match p_state:
		"attack":
			attack_side = (attack_side + 1) % 2
		"death":
			dead = true
			death_time = 0.0
			if hp_bar_bg != null:
				hp_bar_bg.visible = false
			if hp_bar_fill != null:
				hp_bar_fill.visible = false
			if shield_bar != null:
				shield_bar.visible = false


func _process(delta: float) -> void:
	time_alive += delta
	state_time += delta
	if dead:
		death_time += delta
		_animate_death()
		return
	if moving:
		bob_phase += delta * 9.0
	# Girar suavemente hacia el objetivo.
	facing_angle = lerp_angle(facing_angle, target_facing, minf(1.0, delta * 10.0))
	if visual != null:
		visual.rotation.y = facing_angle
	match anim_state:
		"idle": _animate_idle()
		"walk": _animate_walk()
		"attack": _animate_attack()
		"cast": _animate_cast()
		"hurt": _animate_hurt()
		"awaken": _animate_awaken()
	_animate_common(delta)


func _animate_idle() -> void:
	var breathe := sin(time_alive * 2.2) * 0.012
	joints["torso"].position.y = 0.16 + breathe
	joints["head"].rotation.x = sin(time_alive * 1.1) * 0.03
	joints["arm_l"].rotation = Vector3(0.06, 0, 0.10)
	joints["arm_r"].rotation = Vector3(0.06, 0, -0.10)
	joints["elbow_l"].rotation.x = -0.15
	joints["elbow_r"].rotation.x = -0.15
	joints["leg_l"].rotation = Vector3.ZERO
	joints["leg_r"].rotation = Vector3.ZERO
	joints["knee_l"].rotation.x = 0.0
	joints["knee_r"].rotation.x = 0.0
	joints["hips"].position.y = 0.52
	if awakened:
		joints["arm_r"].rotation = Vector3(0.35, 0, -0.35)
		joints["arm_l"].rotation = Vector3(0.35, 0, 0.35)
		joints["torso"].rotation.y = sin(time_alive * 1.6) * 0.04


func _animate_walk() -> void:
	var swing := sin(bob_phase)
	joints["leg_l"].rotation.x = swing * 0.5
	joints["leg_r"].rotation.x = -swing * 0.5
	joints["knee_l"].rotation.x = maxf(0.0, -swing) * 0.4
	joints["knee_r"].rotation.x = maxf(0.0, swing) * 0.4
	joints["arm_l"].rotation.x = -swing * 0.3
	joints["arm_r"].rotation.x = swing * 0.3
	joints["hips"].position.y = 0.52 + absf(sin(bob_phase)) * 0.02
	joints["torso"].rotation.y = swing * 0.05


func _animate_attack() -> void:
	var t := clampf(state_time / 0.36, 0.0, 1.0)
	var wind := sin(t * PI) * 1.0
	var arm = joints["arm_r"] if attack_side == 0 else joints["arm_l"]
	var other = joints["arm_l"] if attack_side == 0 else joints["arm_r"]
	if t < 0.4:
		arm.rotation = Vector3(-1.6 * wind, 0.0, -0.3)
		joints["torso"].rotation.y = -0.4 * wind
	else:
		var strike := (t - 0.4) / 0.6
		arm.rotation = Vector3(lerpf(-1.6, 1.1, strike), 0.0, -0.2)
		joints["torso"].rotation.y = lerp(-0.4, 0.35, strike)
	other.rotation = Vector3(0.4, 0, 0.2)
	joints["leg_l"].rotation.x = -0.15
	joints["leg_r"].rotation.x = 0.15
	if state_time > 0.42:
		anim_state = "idle"


func _animate_cast() -> void:
	var t := clampf(state_time / 0.55, 0.0, 1.0)
	var raise := sin(minf(t * 1.4, 1.0) * PI * 0.5)
	joints["arm_r"].rotation = Vector3(-2.4 * raise, 0, -0.4 * raise)
	joints["arm_l"].rotation = Vector3(-1.2 * raise, 0, 0.5 * raise)
	joints["head"].rotation.x = -0.15 * raise
	joints["torso"].rotation.x = -0.08 * raise
	if state_time > 0.6:
		anim_state = "idle"


func _animate_hurt() -> void:
	var t := clampf(state_time / 0.22, 0.0, 1.0)
	joints["torso"].rotation.x = 0.25 * (1.0 - t)
	joints["head"].rotation.x = 0.3 * (1.0 - t)
	if state_time > 0.24:
		anim_state = "idle"


func _animate_awaken() -> void:
	var t := clampf(state_time / 0.9, 0.0, 1.0)
	if t < 0.45:
		var crouch := t / 0.45
		joints["hips"].position.y = 0.52 - 0.10 * crouch
		joints["torso"].rotation.x = 0.3 * crouch
		joints["arm_l"].rotation = Vector3(0.6 * crouch, 0, 0.5 * crouch)
		joints["arm_r"].rotation = Vector3(0.6 * crouch, 0, -0.5 * crouch)
	else:
		var rise := (t - 0.45) / 0.55
		joints["hips"].position.y = 0.42 + 0.10 * rise
		joints["torso"].rotation.x = 0.3 * (1.0 - rise)
		joints["arm_l"].rotation = Vector3(lerpf(0.6, -0.6, rise), 0, lerp(0.5, 0.9, rise))
		joints["arm_r"].rotation = Vector3(lerpf(0.6, -0.6, rise), 0, lerp(-0.5, -0.9, rise))
	if state_time > 0.95:
		anim_state = "idle"


func _animate_death() -> void:
	var t := clampf(death_time / 0.7, 0.0, 1.0)
	joints["hips"].position.y = 0.52 - 0.38 * t
	joints["torso"].rotation.x = 1.2 * t
	joints["head"].rotation.x = 0.5 * t
	joints["arm_l"].rotation = Vector3(0.8 * t, 0, 0.9 * t)
	joints["arm_r"].rotation = Vector3(0.8 * t, 0, -0.9 * t)
	joints["leg_l"].rotation.x = -0.4 * t
	joints["leg_r"].rotation.x = 0.3 * t
	visual.rotation.z = 0.5 * t
	# Se hunde levemente y se desvanece al final.
	if death_time > 1.1:
		model_root.position.y = -0.25 * minf(1.0, (death_time - 1.1) / 0.5)


func _animate_common(delta: float) -> void:
	# Capa y fragmentos orbitales.
	if joints.has("cape") and joints["cape"] != null:
		var cape: Node3D = joints["cape"]
		cape.rotation.x = 0.12 + sin(time_alive * 2.0) * 0.05 + (0.25 if moving else 0.0)
	if orbit != null:
		for i in orbit.get_child_count():
			var shard := orbit.get_child(i) as Node3D
			var angle := time_alive * 1.8 + i * TAU / 3.0
			shard.position = Vector3(cos(angle) * 0.24, 0.95 + sin(angle * 1.3) * 0.06, sin(angle) * 0.10 + 0.12)
			shard.rotation = Vector3(angle, angle * 0.7, angle * 0.4)
	if aura != null:
		aura.rotation.y += delta * 1.5
		aura.scale = Vector3.ONE * (1.0 + sin(time_alive * 3.0) * 0.05)
	if seal_marker != null:
		seal_marker.rotation.y += delta * 2.0
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta * 4.0)


func flash_hit() -> void:
	hit_flash = 1.0
	play_state("hurt")
