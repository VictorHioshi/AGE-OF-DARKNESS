class_name AoDVFX extends Node3D
## Efectos visuales de un solo uso: cortes, impactos, curación, barreras,
## aturdimiento, vínculo y despertar. Reutiliza materiales y mallas.

var _time := 0.0
var _impact_mesh: SphereMesh
var _projectile_meshes: Dictionary = {}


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
	# One bounded mesh of tapered ember trails instead of MultiMesh matrices.
	if get_child_count() > 90:
		return
	var instance := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in mini(amount,12):
		var d := Vector3(randf_range(-1.,1.),randf_range(.2,1.),randf_range(-1.,1.)).normalized()
		var edge := d.cross(Vector3(.2,.8,.5)).normalized() * size
		var start := d * .06
		var mid := d * minf(.42,speed*life*.55)
		var finish := d * minf(.75,speed*life) - Vector3.UP*.07
		var verts := [start,mid-edge,mid+edge,mid-edge,finish,mid+edge]
		var uvs := [Vector2(0,.5),Vector2(.55,0),Vector2(.55,1),Vector2(.55,0),Vector2(1,.5),Vector2(.55,1)]
		for j in 6:
			mesh.surface_set_uv(uvs[j])
			mesh.surface_add_vertex(verts[j])
	mesh.surface_end()
	instance.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/energy_ribbon.gdshader")
	mat.set_shader_parameter("tint",color)
	instance.material_override = mat
	add_child(instance)
	instance.global_position = pos
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_method(func(t: float):
		mat.set_shader_parameter("phase",t)
		instance.scale = Vector3.ONE * lerpf(.35,1.2,t),0.,1.,life)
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
	if _impact_mesh == null:
		_impact_mesh = SphereMesh.new()
		_impact_mesh.radius = 0.055
		_impact_mesh.height = 0.11
		_impact_mesh.radial_segments = 12
		_impact_mesh.rings = 6
	flash.mesh = _impact_mesh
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
	if not _projectile_meshes.has(magical):
		var mesh := SphereMesh.new()
		mesh.radius = 0.065 if magical else 0.035
		mesh.height = mesh.radius * 2.0
		mesh.radial_segments = 8
		mesh.rings = 4
		_projectile_meshes[magical] = mesh
	bolt.mesh = _projectile_meshes[magical]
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
	if AoDHeroData.is_new_hero(hero):
		var kind := int(AoDHeroData.hero(hero)["habilidad"]["tipo"])
		match kind:
			0,5:
				barrier_effect(origin)
				_crystal_burst(origin,tint)
			1,6:
				_fork(o,t,tint)
			2,4:
				_sweep(t,tint,.78,.65,0.)
			3:
				_spiral(target,tint,1.3,.48,1.2,.13,0.)
			7:
				_spiral(target,tint,1.65,.78,1.4,.18,0.)
		_spawn_burst(t,tint,10,2.2,.055,.48)
		return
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
	match hero:
		"yura": _sweep(t,tint,.85,.7,.4)
		"iori": _crystal_burst(origin,tint)
		"veyra": _fork(o,t,tint)
		"kael": _spiral(target,tint,-1.5,.67,1.55,.18,0.)
		"sena": _spiral(target,Color("#c0ffd9"),1.15,.48,1.2,.11,1.)
		"ruen": _fork(o+Vector3.UP*.35,t,Color("#fff0a0"))
		"airi": 
			_sweep(t,tint,.79,.72,0.)
			_sweep(t,Color("#fff6c4"),.79,-.72,PI,.08)
		"orien": _crystal_burst(origin,Color("#ffe797"),true)
		"nami": _sweep(t,Color("#c18cff"),.48,.85,-.6)
		"sair": _crystal_burst(origin,Color("#b2dcff"),true)
		"rika":
			_sweep(t,tint,.63,-.4,0.)
			_sweep(t,Color("#d7afff"),.73,.5,PI,.12)
		"eiden": _spiral(target,Color("#8cbdff"),-1.7,.73,1.3,.17,1.)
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

# Continuous, tapered spline surfaces with moving emissive crests. No billboard art.
func _woven(points: PackedVector3Array, tint: Color, width: float, life: float, delay: float = 0.0) -> void:
	if points.size() < 2 or get_child_count() > 100:
		return
	var node := MeshInstance3D.new()
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in points.size():
		var u := float(i) / float(points.size() - 1)
		var tangent := points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]
		var edge := tangent.cross(Vector3(0.3,0.8,0.5)).normalized()
		if edge.length_squared() < .01:
			edge = Vector3.RIGHT
		edge *= width * (.15 + .85 * sin(u * PI))
		m.surface_set_uv(Vector2(u,0))
		m.surface_add_vertex(points[i]-edge)
		m.surface_set_uv(Vector2(u,1))
		m.surface_add_vertex(points[i]+edge)
	m.surface_end()
	node.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/energy_ribbon.gdshader")
	mat.set_shader_parameter("tint",tint)
	node.material_override = mat
	node.visible = false
	add_child(node)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_interval(delay)
	tween.tween_callback(func(): node.visible = true)
	tween.tween_method(func(t: float): mat.set_shader_parameter("phase",t),0.,1.,life*1.25)
	tween.tween_callback(node.queue_free)

func _spiral(p: Vector3, tint: Color, turns: float, radius: float, height: float, width: float, offset: float, delay: float = 0.) -> void:
	var path := PackedVector3Array()
	for i in 45:
		var u := float(i)/44.
		var a := offset + u * TAU * turns
		var r := radius * (.35 + .65*sin(u*PI))
		path.append(p + Vector3(cos(a)*r,u*height,sin(a)*r))
	_woven(path,tint,width,.77,delay)

func _fork(a: Vector3, b: Vector3, tint: Color, delay: float = 0.) -> void:
	var path := PackedVector3Array()
	var lateral := (b-a).cross(Vector3.UP).normalized()
	if lateral.length_squared() < .01:
		lateral = Vector3.RIGHT
	for i in 17:
		var u := float(i)/16.
		path.append(a.lerp(b,u) + lateral * sin(u*PI) * sin(float(i)*2.41)*.24 + Vector3.UP*sin(u*PI)*sin(float(i)*1.7)*.16)
	_woven(path,tint,.075,.43,delay)
	for i in [5,10,13]:
		var branch := PackedVector3Array([path[i],path[i]+lateral*.23+Vector3.UP*.16,path[i]+lateral*.44-Vector3.UP*.09])
		_woven(branch,tint.lightened(.55),.034,.38,delay+.035)

func _sweep(p: Vector3,tint: Color,radius: float,tilt: float,offset: float,delay: float = 0.) -> void:
	var path := PackedVector3Array()
	for i in 37:
		var u := float(i)/36.
		var a := offset + lerpf(-1.65,1.65,u)
		path.append(p+Vector3(cos(a)*radius,sin(a)*radius*tilt,sin(a)*radius*(1.-absf(tilt)*.6)))
	_woven(path,tint,.19,.52,delay)
	_woven(path,tint.lightened(.7),.048,.36,delay)

func _crystal_burst(p: Vector3,tint: Color,violent: bool = false) -> void:
	for i in 7:
		var angle := float(i)*TAU/7.
		var d := Vector3(cos(angle),0,sin(angle))
		var path := PackedVector3Array([p+d*.12,p+d*.42+Vector3.UP*.28,p+d*.63+Vector3.UP*(1.1 if violent else .73)])
		_woven(path,tint,.17,.67,float(i)*.018)
		_woven(path,Color("#effaff"),.035,.50,float(i)*.018)

func skill_charge(hero: String,p: Vector3,tint: Color) -> void:
	var style: int = ["yura","iori","veyra","kael","sena","ruen","airi","orien","nami","sair","rika","eiden"].find(hero)
	_spiral(p,tint,.65+float(style%3)*.25,.30+float(style%4)*.035,.83,.075,float(style)*.81)
	if style in [2,3,4,5,9,11]:
		_spiral(p,tint.lightened(.5),-.65,.27,.92,.045,float(style),.09)

func link_impact(key: String,origin: Vector3,target: Vector3,tint: Color) -> void:
	var p := target+Vector3.UP*.06
	var top := target+Vector3.UP*.6
	match key:
		"agua+trueno":
			_spiral(p,Color("#65e6ff"),1.6,.77,1.3,.16,0.)
			_fork(origin+Vector3.UP*.8,top,Color("#ccfaff"),.10)
			_fork(top+Vector3.UP*1.8,top,tint,.20)
		"fuego+viento":
			for i in 3:
				_spiral(p,tint,2.2,.75,1.75,.20,float(i)*TAU/3.,float(i)*.04)
		"agua+hielo":
			_crystal_burst(p,tint)
			_spiral(p,Color("#a0edff"),1.3,.73,1.1,.13,0.)
		"fuego+oscuridad":
			for i in 3:
				_spiral(p,Color("#bc4bff") if i%2==0 else Color("#ff773b"),-1.45,.62,1.5,.19,float(i)*2.1)
		"agua+luz":
			for i in 4:
				_spiral(p,Color("#c5f6ff") if i%2==0 else tint,1.0,.53,1.25,.115,float(i)*1.57)
		"trueno+viento":
			_spiral(p,Color("#8fe9c7"),1.5,.75,1.5,.15,0.)
			for i in 3:
				_fork(top+Vector3(cos(float(i)*2.1)*.65,1.65,sin(float(i)*2.1)*.65),top,tint,float(i)*.08)
		"fuego+tierra":
			_crystal_burst(p,Color("#ff8244"),true)
			_spiral(p,Color("#ffd070"),-.85,.73,1.4,.26,0.)
		"luz+oscuridad":
			_sweep(top,Color("#f7e3a0"),.92,.7,0.)
			_sweep(top,Color("#a360ff"),.92,-.7,PI,.12)
			_spiral(p,tint,1.4,.64,1.5,.17,0.,.18)
		"hielo+trueno":
			_crystal_burst(p,tint,true)
			_fork(top+Vector3.UP*1.7,top,Color("#fff6b3"),.13)
	_spawn_burst(top,tint,12,2.6,.045,.5)

func hero_awaken(hero: String,p: Vector3) -> void:
	var tint := Color(str(AoDHeroData.hero(hero).get("visual",{}).get("acento","#ffdb9e"))).lightened(.3)
	match hero:
		"yura","airi","rika":
			_sweep(p+Vector3.UP*.66,tint,.70,.65,0.)
			_sweep(p+Vector3.UP*.66,Color("#fff2d5"),.84,-.65,PI,.19)
		"iori","orien","sair":
			_crystal_burst(p,tint,true)
			_spiral(p,tint,.8,.62,1.35,.17,0.,.21)
		"veyra","ruen","nami":
			for i in 3:
				_fork(p+Vector3.UP*.7,p+Vector3(cos(float(i)*2.1)*.8,1.45,sin(float(i)*2.1)*.8),tint,float(i)*.13)
		"kael","sena","eiden":
			for i in 3:
				_spiral(p,tint,1.5,.67,1.6,.17,float(i)*2.1,float(i)*.08)
	skill_charge(hero,p,tint)
	_spawn_burst(p+Vector3.UP*.88,tint,12,2.1,.06,.8)

# Secondary skills and EX use coherent faction-colored ribbons and effects,
# with bounded node counts. Gameplay is already resolved before the VFX.
func kit_skill(origin: Vector3,target: Vector3,tint: Color,kind: String,ex: bool) -> void:
	var o := origin + Vector3.UP*.7
	var t := target + Vector3.UP*.7
	match kind:
		"light","nature","water":
			_spiral(target,tint,1.4,.60,1.4,.16,0.)
			heal_effect(target)
		"time": _spiral(target,tint,-1.6,.65,1.4,.15,0.)
		"dragon","fire","blood","bloodstorm","star":
			_sweep(t,tint,.86,.6,0.)
			_spiral(target,tint,1.2,.66,1.4,.15,0.)
		"ice": _crystal_burst(target,tint,true)
		"tech","wind","arcane": _fork(o,t,tint)
		"void","shadow": _energy_stream(o,t,tint,.13,.32,.16,.65)
	_spawn_burst(t,tint,12,2.8,.07,.55)
	if ex:
		awaken_effect(target,tint)
		_sweep(t,tint.lightened(.4),1.1,-.75,PI,.12)
