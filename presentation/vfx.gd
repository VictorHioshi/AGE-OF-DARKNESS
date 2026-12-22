class_name AoDVFX extends Node3D
## Efectos visuales de un solo uso: cortes, impactos, curación, barreras,
## aturdimiento, vínculo y despertar. Reutiliza materiales y mallas.

var _time := 0.0
var _impact_mesh: SphereMesh
var _projectile_meshes: Dictionary = {}
var _material_cache: Dictionary = {}
var _sigil_meshes: Dictionary = {}
var _slash_mesh: ImmediateMesh


func _process(delta: float) -> void:
	_time += delta


func _effect_material(tint: Color, intensity: float) -> StandardMaterial3D:
	# Immutable shared material; fades happen via MeshInstance3D.transparency.
	var key := tint.to_html() + ":" + str(roundi(intensity*100))
	if _material_cache.has(key):
		return _material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(tint.r, tint.g, tint.b, clampf(intensity * 0.55, 0.15, 0.85))
	if _material_cache.size() < 512:
		_material_cache[key] = mat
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


func slash(pos: Vector3, color: Color = Color(1.0, 0.5, 0.6), tilt: float = .25, heading: float = 0., size: float = .9) -> void:
	if get_child_count() >= 85: return
	var arc := MeshInstance3D.new()
	if _slash_mesh == null:
		_slash_mesh = ImmediateMesh.new()
		_slash_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in range(19):
			var t := float(i) / 18.0
			var angle := lerpf(-1.25, 1.25, t)
			var thickness := sin(t * PI) * 0.13
			var d := Vector3(cos(angle), sin(angle), 0)
			_slash_mesh.surface_add_vertex(d * (0.54 - thickness))
			_slash_mesh.surface_add_vertex(d * 0.54)
		_slash_mesh.surface_end()
	arc.mesh = _slash_mesh
	arc.material_override = _effect_material(color, 0.9)
	arc.position = pos + Vector3(0, 0.55, 0)
	arc.rotation.z = tilt
	arc.rotation.y = heading
	arc.scale = Vector3.ONE * size
	add_child(arc)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(arc, "scale", Vector3.ONE * size*1.52, 0.13)
	tween.parallel().tween_property(arc, "rotation:z", arc.rotation.z + (1.1 if tilt >= 0.0 else -1.1), 0.17)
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

func tactical_label(pos: Vector3, text_value: String, tint: Color) -> void:
	if floating_labels >= 18: return
	floating_labels += 1
	var label := Label3D.new()
	label.text = text_value
	label.modulate = tint
	label.font_size = 36
	label.outline_size = 6
	label.pixel_size = .0045
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 7
	add_child(label)
	label.global_position = pos + Vector3(-.10,1.18,0)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(label,"position:y",label.position.y+.30,.8)
	tween.parallel().tween_property(label,"modulate:a",0.0,.8)
	tween.tween_callback(func(): floating_labels-=1;label.queue_free())

func _projectile(origin: Vector3, target: Vector3, tint: Color, style: String = "arrow") -> void:
	if get_child_count() > 84: return
	var bolt := MeshInstance3D.new()
	if not _projectile_meshes.has(style):
		if style == "dart" or style == "bolt":
			var dart := BoxMesh.new()
			dart.size = Vector3(.045,.045,.26 if style == "bolt" else .21)
			_projectile_meshes[style] = dart
		else:
			var mesh := SphereMesh.new()
			mesh.radius = .067 if style in ["orb","fan","rune"] else .034
			mesh.height = mesh.radius*2.
			mesh.radial_segments = 8
			mesh.rings = 4
			_projectile_meshes[style] = mesh
	bolt.mesh = _projectile_meshes[style]
	bolt.material_override = _effect_material(tint, .95)
	add_child(bolt)
	var start := origin+Vector3.UP*.66
	var end := target+Vector3.UP*.62
	bolt.global_position = start
	if start.distance_to(end) > .01: bolt.look_at(end)
	bolt.scale.z = 5.8 if style == "arrow" else (1.7 if style in ["orb","rune"] else 1.0)
	if style == "fan": bolt.scale = Vector3(2.,.45,1.4)
	var tween := create_tween().set_speed_scale(visual_speed)
	if style in ["dart","fan"]:
		tween.tween_method(func(t:float):
			bolt.global_position = start.lerp(end,t)+Vector3.UP*sin(t*PI)*.33,.0,1.,.20)
	else:
		tween.tween_property(bolt,"global_position",end,.20)
	tween.tween_callback(bolt.queue_free)

# Launch on action_start so ranged trails precede the actual impact event.
func hero_windup(hero: String, origin: Vector3, target: Vector3, awakened: bool) -> void:
	var role := AoDHeroData.class_of(hero)
	if role not in ["tirador","mistico"]: return
	var data := AoDHeroData.hero(hero)
	var weapon := str(data.get("visual",{}).get("arma",""))
	var tint := Color(str(data.get("visual",{}).get("acento","#e3c99a"))).lightened(.30)
	if awakened: tint = tint.lerp(Color("#ffdc80"),.45)
	match weapon:
		"ballesta": _projectile(origin,target,tint,"bolt")
		"daga": _projectile(origin,target,tint,"dart")
		"abanico": _projectile(origin,target,tint,"fan")
		"libro": _projectile(origin,target,tint,"rune")
		"baculo": _projectile(origin,target,tint,"orb")
		_: _projectile(origin,target,tint,"arrow")
	if role == "mistico":
		_sigil(origin,tint,"arcane",.24,.40,.0)

func hero_attack(hero: String, origin: Vector3, target: Vector3, awakened: bool, stars: int = 1) -> void:
	var visual: Dictionary = AoDHeroData.hero(hero).get("visual",{})
	var tint := Color(str(visual.get("acento","#e3c99a"))).lightened(.30)
	if awakened: tint = tint.lerp(Color("#ffdc80"),.45)
	var weapon := str(visual.get("arma",""))
	var heading := atan2(target.x-origin.x,target.z-origin.z)
	var top := target + Vector3.UP*.64
	match AoDHeroData.class_of(hero):
		"tirador":
			if weapon == "daga":
				slash(target,tint,-.4,heading,.62)
			else:
				_spawn_burst(top,tint,5,1.6,.035,.26)
		"mistico":
			_sigil(target,tint,"light" if weapon == "abanico" else ("arcane" if weapon == "libro" else "star"),.38,.38,.1)
		"guardian":
			match weapon:
				"escudo":
					_sigil(target,tint,"tech",.42,.32,.0)
					_spawn_burst(top,tint,7,2.4,.045,.32)
				"lanza":
					_energy_stream(origin+Vector3.UP*.55,top,tint,.065,.03,0.,.22)
				_:
					_sigil(target,tint,"nature",.48,.4,.0)
					_spawn_burst(top,tint,7,2.5,.05,.3)
		_:
			if weapon == "dagas":
				slash(target,tint,.5,heading,.68)
				slash(target,tint,-.45,heading,.56)
			elif weapon == "espadas":
				slash(target,tint,.62,heading,.82)
				slash(target,tint,-.6,heading+PI,.80)
			else:
				slash(target,tint,.32,heading,.94)
	if stars >= 3: _sigil(target,tint,"star",.30,.30,heading)

func hero_skill(hero: String, origin: Vector3, target: Vector3, tint: Color) -> void:
	tint = tint.lightened(.3)
	var o := origin + Vector3.UP * .60
	var t := target + Vector3.UP * .60
	var faction := AoDHeroData.faction_of(hero)
	var theme: Array = AoDSkillKit.THEMES.get(faction,["","","","arcane"])
	_sigil(target,tint,str(theme[3]),.70,.56,.0)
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

func skill_charge(hero: String,p: Vector3,tint: Color,slot: int = 0) -> void:
	var faction := AoDHeroData.faction_of(hero)
	var theme: Array = AoDSkillKit.THEMES.get(faction,["","","","arcane"])
	var kind := str(theme[3])
	_sigil(p,tint,kind,.48 if slot < 2 else .75,.50 if slot < 2 else .70,.0)
	if slot == 2:
		_spiral(p,tint,1.28,.45,1.18,.11,.0)
		_spiral(p,tint.lightened(.5),-.95,.42,1.15,.065,PI,.09)
	elif slot == 1:
		_spiral(p,tint,-.70,.34,.90,.078,PI)
	else:
		var style := posmod(hero.hash(),12)
		_spiral(p,tint,.65+float(style%3)*.25,.30+float(style%4)*.035,.83,.075,float(style)*.81)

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

# Faction crests use cached geometry instead of dynamic textures: shape, not
# only tint, encodes the spell. Each sigil is one ground-plane mesh instance.
func _sigil_line(m: ImmediateMesh, a: Vector2, b: Vector2, width: float = .022) -> void:
	if a.distance_squared_to(b) < .00001: return
	var n := (b-a).orthogonal().normalized()*width
	for p in [a-n,b-n,b+n,a-n,b+n,a+n]:
		m.surface_add_vertex(Vector3(p.x,0.,p.y))

func _sigil_path(m:ImmediateMesh, points:PackedVector2Array,width:float = .022) -> void:
	for i in range(1,points.size()):
		_sigil_line(m,points[i-1],points[i],width)

func _sigil_ring(m:ImmediateMesh,r:float, start:float = 0.,span:float = TAU, width:float = .022) -> void:
	var p := Vector2(cos(start),sin(start))*r
	for i in range(1,25):
		var a := start+span*float(i)/24.
		var q := Vector2(cos(a),sin(a))*r
		_sigil_line(m,p,q,width)
		p = q

func _sigil_polygon(m:ImmediateMesh,n:int,r:float,rotation_offset:float = 0.) -> void:
	for i in n:
		var a := rotation_offset+TAU*float(i)/float(n)
		var b := rotation_offset+TAU*float(i+1)/float(n)
		_sigil_line(m,Vector2(cos(a),sin(a))*r,Vector2(cos(b),sin(b))*r,.025)

func _sigil_mesh(kind:String) -> ImmediateMesh:
	if _sigil_meshes.has(kind): return _sigil_meshes[kind]
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"moon":
			_sigil_ring(m,.86,-2.6,4.6,.052)
			_sigil_ring(m,.57,-1.8,3.1,.035)
			_sigil_polygon(m,4,.20,PI/4.)
		"solar":
			_sigil_ring(m,.52,0.,TAU,.038)
			_sigil_ring(m,.67,0.,TAU,.020)
			for i in 12:
				var a := TAU*float(i)/12.
				var d := Vector2(cos(a),sin(a))
				_sigil_line(m,d*.72,d*(.98 if i%2==0 else .83),.040)
		"blood":
			_sigil_ring(m,.81,-2.6,4.4,.045)
			_sigil_ring(m,.49,-2.1,3.85,.035)
			_sigil_line(m,Vector2(-.65,-.58),Vector2(.61,.52),.035)
		"bloodstorm":
			for i in 3:
				var a := float(i)*TAU/3.
				_sigil_ring(m,.80,a,1.42,.048)
				_sigil_line(m,Vector2(cos(a),sin(a))*.38,Vector2(cos(a+.70),sin(a+.70))*.82,.04)
			_sigil_polygon(m,3,.38,PI/2.)
		"light":
			_sigil_ring(m,.72,0.,TAU,.025)
			for i in 8:
				var a := TAU*float(i)/8.
				_sigil_line(m,Vector2(cos(a),sin(a))*.40,Vector2(cos(a),sin(a))*.96,.024)
			_sigil_polygon(m,4,.38,PI/4.)
		"nature":
			for i in 5:
				var a := TAU*float(i)/5.
				var axis := Vector2(cos(a),sin(a))
				var side := axis.orthogonal()
				_sigil_path(m,PackedVector2Array([axis*.12,axis*.52,axis*.82]),.028)
				_sigil_path(m,PackedVector2Array([axis*.42,axis*.58+side*.18,axis*.72+side*.26]),.018)
				_sigil_path(m,PackedVector2Array([axis*.42,axis*.58-side*.18,axis*.72-side*.26]),.018)
		"water":
			for i in 3:
				var points := PackedVector2Array()
				for j in 17:
					var x := lerpf(-.86,.86,float(j)/16.)
					points.append(Vector2(x,(float(i)-1.)*.31+.13*sin((x+.85)*6.2)))
				_sigil_path(m,points,.035)
			_sigil_ring(m,.94,0.,TAU,.017)
		"time":
			_sigil_ring(m,.89,0.,TAU,.033)
			_sigil_ring(m,.68,0.,TAU,.016)
			for i in 12:
				var a := TAU*float(i)/12.
				_sigil_line(m,Vector2(cos(a),sin(a))*.69,Vector2(cos(a),sin(a))*.82,.021)
			_sigil_path(m,PackedVector2Array([Vector2(.08,-.55),Vector2.ZERO,Vector2(.48,.27)]),.029)
		"ice":
			for i in 6:
				var a := TAU*float(i)/6.
				var d := Vector2(cos(a),sin(a))
				var side := d.orthogonal()
				_sigil_line(m,Vector2.ZERO,d*.92,.027)
				_sigil_path(m,PackedVector2Array([d*.72+side*.20,d*.50,d*.72-side*.20]),.022)
			_sigil_polygon(m,6,.53)
		"dragon":
			_sigil_path(m,PackedVector2Array([Vector2(-.91,-.20),Vector2(-.51,.31),Vector2(.13,.10),Vector2(.43,-.39),Vector2(.88,-.65)]),.055)
			_sigil_path(m,PackedVector2Array([Vector2(-.47,.28),Vector2(-.67,.72),Vector2(-.04,.42),Vector2(.46,.60),Vector2(.22,.14)]),.037)
			_sigil_path(m,PackedVector2Array([Vector2(.32,-.15),Vector2(.77,-.18),Vector2(.46,-.46)]),.03)
		"fire":
			for i in 5:
				var a := TAU*float(i)/5.
				var d := Vector2(cos(a),sin(a))
				var side := d.orthogonal()
				_sigil_path(m,PackedVector2Array([d*.24,d*.52+side*.11,d*.86,d*.50-side*.22,d*.27]),.041)
		"tech":
			_sigil_polygon(m,4,.69,PI/4.)
			_sigil_polygon(m,4,.38,PI/4.)
			for i in 4:
				var a := float(i)*PI/2.
				var d := Vector2(cos(a),sin(a))
				var side := d.orthogonal()
				_sigil_path(m,PackedVector2Array([d*.28,d*.64,d*.64+side*.28,d*.90+side*.28]),.026)
		"wind":
			for i in 3:
				var a := TAU*float(i)/3.
				_sigil_ring(m,.80,a,1.7,.038)
				_sigil_ring(m,.49,a+.40,1.35,.032)
		"star":
			_sigil_polygon(m,5,.88,-PI/2.)
			for i in 5:
				var a := TAU*float(i)/5.-PI/2.
				var b := a+TAU*2./5.
				_sigil_line(m,Vector2(cos(a),sin(a))*.78,Vector2(cos(b),sin(b))*.78,.021)
		"void":
			_sigil_ring(m,.88,.2,5.8,.042)
			_sigil_ring(m,.58,-1.4,5.45,.029)
			_sigil_ring(m,.28,1.3,4.1,.033)
		"shadow":
			_sigil_ring(m,.82,-2.55,4.3,.039)
			_sigil_ring(m,.62,-2.05,3.4,.022)
			_sigil_path(m,PackedVector2Array([Vector2(-.65,.65),Vector2(.57,-.57),Vector2(.33,-.25)]),.037)
		_:
			_sigil_polygon(m,6,.87,PI/6.)
			_sigil_polygon(m,3,.61,-PI/2.)
			_sigil_polygon(m,3,.61,PI/2.)
	m.surface_end()
	_sigil_meshes[kind] = m
	return m

func _sigil(pos:Vector3,tint:Color,kind:String,radius:float,life:float,spin:float = .3) -> void:
	if get_child_count() >= 84: return
	var node := MeshInstance3D.new()
	node.mesh = _sigil_mesh(kind)
	node.material_override = _effect_material(tint.lightened(.23),1.35)
	node.position = pos+Vector3.UP*.06
	node.scale = Vector3.ONE*radius*.70
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var tween := create_tween().set_speed_scale(visual_speed)
	tween.tween_property(node,"scale",Vector3.ONE*radius,life*.24)
	tween.parallel().tween_property(node,"rotation:y",spin,life)
	tween.parallel().tween_property(node,"transparency",1.,life).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)

# Secondary spells are faction-specific choreography, with additional
# class-shaped finish on EX. The gameplay event has already resolved.
func kit_skill(origin: Vector3,target: Vector3,tint: Color,kind: String,ex: bool,hero: String = "") -> void:
	if ex and AoDHeroExFX.play(self,hero,origin,target,tint): return
	var o := origin + Vector3.UP*.66
	var t := target + Vector3.UP*.66
	var bright := tint.lightened(.48)
	var radius := 1.05 if ex else .76
	_sigil(target,tint,kind,radius,.82 if ex else .60,PI*.35 if kind in ["time","wind","void"] else .08)
	match kind:
		"moon":
			_sweep(t,Color("#d9edff"),radius,.25,0.)
			_sweep(t,Color("#9ea6ff"),radius*.78,-.18,PI,.08)
			_energy_stream(o+Vector3.UP*.55,t,bright,.065,.55,0.,.50)
		"solar":
			_energy_stream(t+Vector3.UP*1.8,t,Color("#ffcf74"),.19,.10,0.,.56)
			_sweep(t,Color("#ff7b38"),radius,.35,PI/2.)
			_spawn_burst(t,bright,12,2.8,.06,.41)
		"blood":
			_sweep(t,tint,.88,.66,0.)
			_energy_stream(t,o,bright,.065,.32,.20,.54)
		"bloodstorm":
			for i in 3:
				_sweep(t,tint,.82,-.50,float(i)*TAU/3.,float(i)*.07)
		"light":
			_energy_stream(o+Vector3.UP*.48,t,bright,.08,.42,0.,.48)
			_sweep(t,bright,.52,-.12,PI/2.)
			heal_effect(target)
		"nature":
			for sign in [-1.,1.]:
				_spiral(target,tint,sign*.84,.48,1.02,.13,sign*PI*.4)
			heal_effect(target)
		"water":
			for i in 3:
				_sweep(target+Vector3.UP*(.20+float(i)*.15),tint,.55+float(i)*.12,.07,float(i)*.65,float(i)*.05)
			heal_effect(target)
		"time":
			_spiral(target,tint,-1.55,.63,1.16,.12,0.)
			_sigil(target,bright,"time",.49,.66,-PI*.38)
		"dragon":
			_energy_stream(o,t,tint,.18,.22,.16,.52)
			_energy_stream(o+Vector3.UP*.2,t,bright,.075,.35,-.19,.43)
			_spiral(target,tint,.8,.5,.95,.14,0.)
		"fire":
			for i in 3:
				var a := float(i)*TAU/3.
				_energy_stream(t+Vector3(cos(a)*.61,1.0,sin(a)*.61),t-Vector3.UP*.25,tint,.13,.21,.08,.52)
			_spawn_burst(t,bright,10,2.5,.06,.40)
		"star":
			for i in 3:
				var a := float(i)*TAU/3.
				_energy_stream(t+Vector3(cos(a)*.65,1.5,sin(a)*.65),t,bright,.078,.0,.0,.48)
			_sweep(t,tint,.84,.14,PI/2.)
		"ice":
			for i in 5:
				var a := float(i)*TAU/5.
				var axis := Vector3(cos(a),0,sin(a))
				_woven(PackedVector3Array([target+axis*.63,target+axis*.45+Vector3.UP*.75,target+axis*.30+Vector3.UP*1.2]),bright,.12,.60,float(i)*.03)
		"tech":
			_fork(o,t,tint)
			_sigil(origin,tint,"tech",.42,.45,.0)
		"wind":
			_spiral(target,tint,1.8,.72,1.31,.15,0.)
			_sweep(t,bright,.75,.35,PI)
		"arcane":
			_energy_stream(o,t,tint,.11,.42,.28,.58)
			_energy_stream(o,t,bright,.045,.33,-.25,.46)
			_sigil(origin,bright,"arcane",.43,.42,.0)
		"void":
			_spiral(target,tint,-1.55,.46,1.18,.16,0.)
			_energy_stream(o,t,bright,.075,.32,.12,.50)
		"shadow":
			_sweep(t,tint,.80,-.66,PI)
			_energy_stream(o,t,tint,.10,.10,-.14,.48)
	_spawn_burst(t,tint,10,2.6,.055,.48)
	if ex and get_child_count() < 76:
		# Three-star EX has a separate readable finishing form by hero class;
		# no additional damage nodes or lights are spawned.
		var role := AoDHeroData.class_of(hero) if not hero.is_empty() else "mistico"
		match role:
			"guardian":
				_sigil(origin,bright,"tech",.88,.72,.05)
				_sweep(o,bright,.95,.10,0.,.12)
			"duelista":
				_sweep(t,bright,1.03,-.70,PI,.10)
				_sweep(t,tint,.91,.55,0.,.13)
			"tirador":
				for i in 3:
					_energy_stream(o+Vector3(float(i-1)*.24,.22,0),t,bright,.06,.24,float(i-1)*.10,.50)
			_:
				_spiral(target,bright,-1.55,.74,1.56,.11,PI*.4,.12)
		_sigil(target,bright,kind,1.16,.78,-.6)

func passive_effect(hero:String,origin:Vector3,target:Vector3,stars:int = 1) -> void:
	var data := AoDHeroData.hero(hero)
	var tint := Color(str(data.get("visual",{}).get("acento","#d8bc95")))
	var kit := AoDSkillKit.kit(hero)
	var kind := str(kit["passive"][1]["kind"])
	_sigil(origin,tint,kind,.31 if stars == 1 else .42,.30,.12)
	if stars >= 3 and origin.distance_to(target) > .08:
		_spawn_burst(target+Vector3.UP*.52,tint,4,1.5,.035,.24)
