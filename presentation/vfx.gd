class_name AoDVFX extends Node3D
## Efectos visuales de un solo uso: cortes, impactos, curación, barreras,
## aturdimiento, vínculo y despertar. Reutiliza materiales y mallas.

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta


func _spawn_burst(pos: Vector3, color: Color, amount: int = 12, speed: float = 2.2, size: float = 0.05, life: float = 0.5) -> void:
	var particles := CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = life
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.05
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 180.0
	particles.gravity = Vector3(0, -3.0, 0)
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.scale_amount_min = size * 0.6
	particles.scale_amount_max = size
	particles.mesh = _quad(size)
	particles.material_override = AoDMaterials.additive(color, 1.6)
	particles.position = pos
	add_child(particles)
	_free_later(particles, life + 0.3)


func _quad(size: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	return quad


func _free_later(node: Node, seconds: float) -> void:
	var timer := get_tree().create_timer(seconds) if is_inside_tree() else null
	if timer != null:
		timer.timeout.connect(func():
			if is_instance_valid(node):
				node.queue_free())
	else:
		node.queue_free()


func slash(pos: Vector3, color: Color = Color(1.0, 0.5, 0.6)) -> void:
	var arc := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.22
	mesh.outer_radius = 0.30
	mesh.rings = 12
	mesh.ring_segments = 4
	arc.mesh = mesh
	arc.material_override = AoDMaterials.additive(color, 2.2)
	arc.position = pos + Vector3(0, 0.55, 0)
	arc.rotation.x = 1.2
	arc.rotation.z = randf_range(-0.6, 0.6)
	arc.scale = Vector3(0.4, 0.4, 0.4)
	add_child(arc)
	var tween := create_tween()
	tween.tween_property(arc, "scale", Vector3(1.15, 1.15, 1.15), 0.18).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(arc, "rotation:y", arc.rotation.y + 1.2, 0.18)
	tween.tween_property(arc, "scale", Vector3(0.05, 0.05, 0.05), 0.12)
	tween.tween_callback(arc.queue_free)


func impact(pos: Vector3, color: Color = Color(1.0, 0.85, 0.5)) -> void:
	_spawn_burst(pos + Vector3(0, 0.55, 0), color, 10, 2.4, 0.06, 0.35)
	var flash := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	flash.mesh = mesh
	flash.material_override = AoDMaterials.additive(Color(1, 0.92, 0.8), 1.1)
	flash.position = pos + Vector3(0, 0.55, 0)
	add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "scale", Vector3(1.6, 1.6, 1.6), 0.12)
	tween.parallel().tween_property(flash, "transparency", 1.0, 0.12)
	tween.tween_callback(flash.queue_free)


func heal_effect(pos: Vector3) -> void:
	_spawn_burst(pos + Vector3(0, 0.6, 0), Color(0.4, 1.0, 0.6), 14, 1.2, 0.05, 0.8)


func barrier_effect(pos: Vector3) -> void:
	var dome := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.42
	mesh.height = 0.84
	mesh.radial_segments = 16
	mesh.rings = 8
	dome.mesh = mesh
	dome.material_override = AoDMaterials.additive(Color(0.55, 0.75, 1.0), 0.9)
	dome.position = pos + Vector3(0, 0.55, 0)
	add_child(dome)
	var tween := create_tween()
	tween.tween_property(dome, "scale", Vector3(1.1, 1.1, 1.1), 0.25)
	tween.tween_interval(0.35)
	tween.tween_property(dome, "transparency", 1.0, 0.25)
	tween.tween_callback(dome.queue_free)


func stun_effect(pos: Vector3) -> void:
	for i in 3:
		var star := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.05, 0.07, 0.02)
		star.mesh = mesh
		star.material_override = AoDMaterials.additive(Color(1.0, 0.9, 0.35), 2.0)
		star.position = pos + Vector3(0, 1.05, 0)
		add_child(star)
		var tween := create_tween()
		var angle := TAU * i / 3.0
		tween.tween_property(star, "position", pos + Vector3(cos(angle) * 0.25, 1.15, sin(angle) * 0.25), 0.25)
		tween.tween_property(star, "position", pos + Vector3(cos(angle + 2.0) * 0.25, 1.05, sin(angle + 2.0) * 0.25), 0.4)
		tween.tween_callback(star.queue_free)


func zone_effect(pos: Vector3, color: Color = Color(0.55, 0.35, 0.8)) -> void:
	var disc := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.82
	mesh.outer_radius = 0.95
	mesh.rings = 24
	disc.mesh = mesh
	disc.material_override = AoDMaterials.additive(color, 0.55)
	disc.position = pos + Vector3(0, 0.07, 0)
	disc.scale = Vector3(1, 0.25, 1)
	add_child(disc)
	var tween := create_tween()
	tween.tween_property(disc, "scale", Vector3(1.06, 0.25, 1.06), 2.0)
	tween.tween_property(disc, "transparency", 1.0, 0.3)
	tween.tween_callback(disc.queue_free)


func awaken_effect(pos: Vector3, color: Color = Color(1.0, 0.35, 0.45)) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.2
	mesh.outer_radius = 0.28
	mesh.rings = 24
	ring.mesh = mesh
	ring.material_override = AoDMaterials.additive(color, 0.8)
	ring.position = pos + Vector3(0, 0.15, 0)
	add_child(ring)
	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector3(3.2, 3.2, 3.2), 0.55).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(ring, "position:y", 1.4, 0.55)
	tween.tween_callback(ring.queue_free)
	_spawn_burst(pos + Vector3(0, 0.8, 0), color, 18, 2.6, 0.05, 0.7)
	var pillar := MeshInstance3D.new()
	var pillar_mesh := CylinderMesh.new()
	pillar_mesh.top_radius = 0.22
	pillar_mesh.bottom_radius = 0.32
	pillar_mesh.height = 3.0
	pillar.mesh = pillar_mesh
	pillar.material_override = AoDMaterials.additive(Color(1.0, 0.85, 0.9), 0.35)
	pillar.position = pos + Vector3(0, 1.5, 0)
	add_child(pillar)
	var tween2 := create_tween()
	tween2.tween_property(pillar, "transparency", 1.0, 0.6)
	tween2.tween_callback(pillar.queue_free)


func link_pulse(pos: Vector3) -> void:
	_spawn_burst(pos + Vector3(0, 0.4, 0), Color(1.0, 0.85, 0.4), 8, 1.6, 0.04, 0.5)


func death_effect(pos: Vector3, color: Color = Color(0.5, 0.4, 0.7)) -> void:
	_spawn_burst(pos + Vector3(0, 0.4, 0), color, 18, 1.8, 0.06, 0.7)

## A short accent-coloured magical trace, independent from the rules engine.
## One line and a bounded burst per actual ability event; no additional damage.
func skill_release(origin: Vector3, target: Vector3, tint: Color) -> void:
	_spawn_burst(origin + Vector3(0, 0.85, 0), tint, 14, 2.8, 0.085, 0.48)
	var start := origin + Vector3(0, 0.85, 0)
	var finish := target + Vector3(0, 0.85, 0)
	var distance := start.distance_to(finish)
	if distance < 0.1:
		impact(origin, tint)
		return
	var trace := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.055, 0.055, distance)
	trace.mesh = mesh
	trace.material_override = AoDMaterials.additive(tint, 2.0)
	add_child(trace)
	trace.global_position = (start + finish) * 0.5
	trace.look_at(finish)
	var tween := create_tween()
	tween.tween_property(trace, "transparency", 1.0, 0.25)
	tween.tween_callback(trace.queue_free)
