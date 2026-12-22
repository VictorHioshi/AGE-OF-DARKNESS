class_name AoDVFX extends Node3D
## Efectos visuales de un solo uso: cortes, impactos, curación, barreras,
## aturdimiento, vínculo y despertar. Reutiliza materiales y mallas.

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta


func _effect_material(tint: Color, intensity: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(tint.r, tint.g, tint.b, clampf(intensity * 0.55, 0.15, 0.85))
	return mat


func _spawn_burst(pos: Vector3, color: Color, amount: int = 12, speed: float = 2.2, size: float = 0.05, life: float = 0.5) -> void:
	# Small bounded instanced sparks avoid Compatibility particle streaks.
	if get_child_count() > 90:
		return
	var instance := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	var mesh := SphereMesh.new()
	mesh.radius = size * 0.5
	mesh.height = size
	mesh.radial_segments = 6
	mesh.rings = 3
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = mini(amount, 12)
	instance.multimesh = multi
	instance.material_override = _effect_material(color, 0.85)
	add_child(instance)
	instance.global_position = pos
	var directions: Array[Vector3] = []
	for i in multi.instance_count:
		directions.append(Vector3(randf_range(-1.0, 1.0), randf_range(0.1, 1.0), randf_range(-1.0, 1.0)).normalized())
		multi.set_instance_transform(i, Transform3D.IDENTITY)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_method(func(t: float):
		for i in multi.instance_count:
			var direction := directions[i]
			var offset := direction * speed * t * life + Vector3(0, -0.35 * t * t, 0)
			multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(0.01, 1.0 - t)), offset)), 0.0, 1.0, life)
	tween.tween_callback(instance.queue_free)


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
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(19):
		var t := float(i) / 18.0
		var angle := lerpf(-1.25, 1.25, t)
		var thickness := sin(t * PI) * 0.13
		var d := Vector3(cos(angle), sin(angle), 0)
		mesh.surface_add_vertex(d * (0.54 - thickness))
		mesh.surface_add_vertex(d * 0.54)
	mesh.surface_end()
	arc.mesh = mesh
	arc.material_override = _effect_material(color, 0.9)
	arc.position = pos + Vector3(0, 0.55, 0)
	arc.rotation.z = randf_range(-0.7, 0.7)
	arc.rotation.y = randf_range(-0.4, 0.4)
	arc.scale = Vector3.ONE * 0.9
	add_child(arc)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(arc, "scale", Vector3.ONE * 1.4, 0.17)
	tween.parallel().tween_property(arc, "rotation:z", arc.rotation.z + 1.1, 0.17)
	tween.tween_property(arc, "scale", Vector3.ONE * 0.01, 0.1)
	tween.tween_callback(arc.queue_free)


func impact(pos: Vector3, color: Color = Color(1.0, 0.85, 0.5)) -> void:
	_spawn_burst(pos + Vector3(0, 0.55, 0), color, 10, 2.4, 0.06, 0.35)
	var flash := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.055
	mesh.height = 0.11
	flash.mesh = mesh
	flash.material_override = _effect_material(color, 0.75)
	flash.position = pos + Vector3(0, 0.55, 0)
	add_child(flash)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(flash, "scale", Vector3(1.6, 1.6, 1.6), 0.12)
	tween.parallel().tween_property(flash, "transparency", 1.0, 0.12)
	tween.tween_callback(flash.queue_free)


func heal_effect(pos: Vector3) -> void:
	_spawn_burst(pos + Vector3(0, 0.6, 0), Color(0.4, 1.0, 0.6), 14, 1.2, 0.05, 0.8)


func barrier_effect(pos: Vector3) -> void:
	var dome := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.44
	mesh.outer_radius = 0.48
	mesh.rings = 24
	mesh.ring_segments = 6
	dome.mesh = mesh
	dome.material_override = _effect_material(Color("#6ac8ff"), 1.3)
	dome.position = pos + Vector3(0, 0.45, 0)
	dome.rotation.x = 1.05
	dome.scale = Vector3(1.05, 1, 1.25)
	add_child(dome)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(dome, "scale", Vector3(1.25,1.2,1.42), 0.25)
	tween.parallel().tween_property(dome, "rotation:z", 0.65, 0.25)
	tween.tween_interval(0.2)
	tween.tween_property(dome, "transparency", 1.0, 0.28)
	tween.tween_callback(dome.queue_free)


func stun_effect(pos: Vector3) -> void:
	for i in 3:
		var star := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.05, 0.07, 0.02)
		star.mesh = mesh
		star.material_override = _effect_material(Color(1.0, 0.9, 0.35), 2.0)
		star.position = pos + Vector3(0, 1.05, 0)
		add_child(star)
		var tween := create_tween().set_speed_scale(visual_speed)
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
	disc.material_override = _effect_material(color, 0.55)
	disc.position = pos + Vector3(0, 0.07, 0)
	disc.scale = Vector3(1, 0.25, 1)
	add_child(disc)
	var tween := create_tween().set_speed_scale(visual_speed)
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
	ring.material_override = _effect_material(color, 0.8)
	ring.position = pos + Vector3(0, 0.15, 0)
	add_child(ring)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(ring, "scale", Vector3(3.2, 3.2, 3.2), 0.55).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(ring, "position:y", pos.y + 1.4, 0.55)
	tween.tween_callback(ring.queue_free)
	_spawn_burst(pos + Vector3(0, 0.8, 0), color, 18, 2.6, 0.05, 0.7)
	var pillar := MeshInstance3D.new()
	var pillar_mesh := CylinderMesh.new()
	pillar_mesh.top_radius = 0.22
	pillar_mesh.bottom_radius = 0.32
	pillar_mesh.height = 3.0
	pillar.mesh = pillar_mesh
	pillar.material_override = _effect_material(Color(1.0, 0.85, 0.9), 0.35)
	pillar.position = pos + Vector3(0, 1.5, 0)
	add_child(pillar)
	var tween2 := create_tween().set_speed_scale(visual_speed)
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
	trace.material_override = _effect_material(tint, 2.0)
	add_child(trace)
	trace.global_position = (start + finish) * 0.5
	trace.look_at(finish)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(trace, "transparency", 1.0, 0.25)
	tween.tween_callback(trace.queue_free)

var visual_speed := 1.0
var floating_labels := 0

func damage_number(pos: Vector3, damage: int, absorbed: int, critical: bool, target_side: int = 0) -> void:
	if floating_labels >= 24 or (damage <= 0 and absorbed <= 0):
		return
	floating_labels += 1
	var label := Label3D.new()
	label.text = ("CRÍT " if critical else "") + str(damage if damage > 0 else absorbed)
	if damage == 0:
		label.text = "ESC " + label.text
	label.modulate = Color("#ffd25f") if critical else (Color("#92d7ff") if damage == 0 else (Color("#fff6ea") if target_side == 0 else Color("#ffe285")))
	label.font_size = 58 if critical else 47
	label.outline_size = 7
	label.pixel_size = 0.005
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 8
	add_child(label)
	label.global_position = pos + Vector3(0.18, 0.92, -0.10)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(label, "position:y", label.position.y + 0.62, 0.58)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func(): floating_labels -= 1; label.queue_free())

func _projectile(origin: Vector3, target: Vector3, tint: Color, magical: bool = false) -> void:
	var bolt := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.065 if magical else 0.035
	mesh.height = mesh.radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	bolt.mesh = mesh
	bolt.material_override = _effect_material(tint, 0.95)
	add_child(bolt)
	bolt.global_position = origin + Vector3(0, 0.65, 0)
	var end := target + Vector3(0, 0.6, 0)
	if bolt.global_position.distance_to(end) > 0.01:
		bolt.look_at(end)
	bolt.scale.z = 2.2 if magical else 5.8
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(bolt, "global_position", end, 0.16)
	tween.tween_callback(bolt.queue_free)

func hero_attack(hero: String, origin: Vector3, target: Vector3, awakened: bool) -> void:
	var visual: Dictionary = AoDHeroData.hero(hero).get("visual", {})
	var tint := Color(str(visual.get("acento", "#e3c99a"))).lightened(0.3)
	if awakened:
		tint = tint.lerp(Color("#ffdc80"), 0.45)
	match AoDHeroData.class_of(hero):
		"tirador": _projectile(origin, target, tint)
		"mistico": _projectile(origin, target, tint, true)
		"guardian": impact(target, tint)
		_: slash(target, tint)

func hero_skill(hero: String, origin: Vector3, target: Vector3, tint: Color) -> void:
	tint = tint.lightened(.3)
	var o := origin + Vector3.UP * .60
	var t := target + Vector3.UP * .60
	match hero:
		"yura":
			_energy_stream(t + Vector3(-.65,-.2,0),t + Vector3(.65,.4,0),tint,.16,.5,.10,.46)
			_energy_stream(t + Vector3(-.45,.2,.3),t + Vector3(.55,-.1,-.3),Color("#fff0dd"),.045,.27,.0,.32)
		"iori":
			for i in 3:
				_energy_stream(o+Vector3(-.48, -.6,float(i-1)*.24),o+Vector3(.48,.6,float(i-1)*.24),tint,.09,.35,.12,.62)
		"veyra":
			_energy_stream(o,t,tint,.055,.15,.08,.42)
			_energy_stream(o,t,Color("#ffb3be"),.022,.0,.025,.3)
		"kael":
			for i in 4:
				var a := float(i)*TAU/4.
				_energy_stream(t+Vector3(cos(a)*.45,1.3,sin(a)*.45),t-Vector3.UP*.3,tint,.09,.26,.22,.65)
		"sena":
			for i in 3:
				_energy_stream(o,t,Color("#8dffb1"),.06,.6+float(i)*.15,float(i-1)*.3,.67)
		"ruen":
			for i in 3:
				_energy_stream(o+Vector3(float(i-1)*.18,0,0),t,Color("#fff0a0"),.035,.08+float(i)*.12,.06,.35)
		"airi":
			_energy_stream(t+Vector3(-.58,-.3,0),t+Vector3(.58,.35,0),tint,.125,.26,.08,.46)
			_energy_stream(t+Vector3(.58,-.3,0),t+Vector3(-.58,.35,0),Color("#fff6c4"),.125,.26,-.08,.46)
		"orien":
			for i in 5:
				var a := float(i)*TAU/5.
				_energy_stream(o-Vector3.UP*.52,o+Vector3(cos(a)*.72,-.18,sin(a)*.72),tint,.1,.22,.13,.49)
		"nami":
			_energy_stream(o,t,Color("#c18cff"),.043,.2,.11,.4)
		"sair":
			for i in 3:
				_energy_stream(o+Vector3(float(i-1)*.24,-.55,0),o+Vector3(float(i-1)*.1,.75,0),tint,.08,.26,.13,.61)
		"rika":
			_energy_stream(t+Vector3(-.55,-.1,.2),t+Vector3(.55,.2,-.2),tint,.09,.28,.08,.36)
			_energy_stream(t+Vector3(.55,-.15,.2),t+Vector3(-.55,.25,-.2),Color("#d7afff"),.09,.3,-.12,.50)
		"eiden":
			for i in 3:
				_energy_stream(o,t,Color("#8cbdff"),.085,.42+float(i)*.1,float(i-1)*.22,.68)
	_spawn_burst(t,tint,12,2.4,.04,.37)


func critical_impact(pos: Vector3) -> void:
	impact(pos, Color("#ffd58a"))
	if get_child_count() > 85:
		return
	# Brief lunar ring under the target, scaled by the existing combat speed.
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.24
	mesh.outer_radius = 0.29
	mesh.rings = 16
	mesh.ring_segments = 8
	ring.mesh = mesh
	ring.material_override = _effect_material(Color("#ffd58a"), 1.2)
	ring.position = pos + Vector3(0, 0.075, 0)
	ring.scale = Vector3(1, 0.25, 1)
	add_child(ring)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(ring, "scale", Vector3(2.4, 0.25, 2.4), 0.22)
	tween.parallel().tween_property(ring, "transparency", 1.0, 0.22)
	tween.tween_callback(ring.queue_free)


func resonance(a: Vector3,b: Vector3,tint: Color) -> void:
	# Shared cast pulse and beam before individual impact effects.
	_energy_stream(a+Vector3.UP*.7,b+Vector3.UP*.7,tint,.09,.45,.22,.64)
	_energy_stream(b+Vector3.UP*.7,a+Vector3.UP*.7,tint.lightened(.45),.06,.28,-.18,.64)
	_spawn_burst((a+b)*.5,tint,22,1.8,.07,.75)

## A textured flowing trail, layered by color and animated along its length.
## Used at the existing impact events: purely presentation, never damage.
func _energy_stream(start: Vector3, finish: Vector3, tint: Color, width: float, arch: float, curl: float, life: float) -> void:
	if get_child_count() > 78:
		return
	var instance := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var axis := finish - start
	var cross := axis.cross(Vector3.UP).normalized()
	if cross.length_squared() < .01:
		cross = Vector3.RIGHT
	for i in 29:
		var t := float(i) / 28.
		var envelope := sin(t * PI)
		var p := start.lerp(finish,t) + Vector3.UP * (arch * envelope) + cross * (sin(t * TAU * 1.5) * curl * envelope)
		var edge := cross * (width * (.35 + .65 * envelope)) + Vector3.UP * width * .45
		mesh.surface_set_uv(Vector2(t,0))
		mesh.surface_add_vertex(p-edge)
		mesh.surface_set_uv(Vector2(t,1))
		mesh.surface_add_vertex(p+edge)
	mesh.surface_end()
	instance.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/energy_ribbon.gdshader")
	mat.set_shader_parameter("tint",tint)
	instance.material_override = mat
	add_child(instance)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_method(func(t: float): mat.set_shader_parameter("phase",t),0.,1.,life)
	tween.tween_callback(instance.queue_free)
