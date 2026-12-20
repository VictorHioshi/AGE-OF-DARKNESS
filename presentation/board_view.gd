class_name AoDBoardView extends Node3D
## El Atrio de la Luna Rota: suelo de obsidiana azul con juntas de latón,
## luna de porcelana partida, estandartes, ruinas animadas y fragmentos del
## eclipse que se alinean sobre los equipos al empezar el combate.

const TILE := 1.0

var tiles: Dictionary = {}
var highlights: Dictionary = {}
var bench_slots: Array = []
var moon: Node3D
var moon_light: MeshInstance3D
var eclipse_nodes: Array = []
var banners: Array = []
var link_arc: Node3D
var link_active := false
var combat_active := false
var _time := 0.0
var _highlight_mesh: BoxMesh
var _highlight_materials: Dictionary = {}


func _ready() -> void:
	_highlight_mesh = BoxMesh.new()
	_highlight_mesh.size = Vector3(0.94, 0.02, 0.94)
	_build_floor()
	_build_bench()
	_build_moon()
	_build_periphery()
	_build_eclipse()
	link_arc = Node3D.new()
	link_arc.name = "ArcoVinculo"
	add_child(link_arc)
	link_arc.visible = false


func _build_floor() -> void:
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(8.5, 0.14, 8.5)
	base.mesh = base_mesh
	base.material_override = AoDMaterials.brass()
	base.position = Vector3(3.5, -0.07, 3.5)
	add_child(base)

	for y in AoDDefs.BOARD_SIZE:
		for x in AoDDefs.BOARD_SIZE:
			var mi := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.94, 0.07, 0.94)
			mi.mesh = mesh
			var mat: StandardMaterial3D
			if y >= 4:
				mat = AoDMaterials.obsidian_ally()
			else:
				mat = AoDMaterials.obsidian_enemy()
			mi.material_override = mat
			mi.position = Vector3(x, 0, y)
			add_child(mi)
			tiles[Vector2i(x, y)] = mi

	# Juntas de latón entre casillas.
	for i in range(1, AoDDefs.BOARD_SIZE):
		var h := MeshInstance3D.new()
		var h_mesh := BoxMesh.new()
		h_mesh.size = Vector3(8.0, 0.05, 0.05)
		h.mesh = h_mesh
		h.material_override = AoDMaterials.brass()
		h.position = Vector3(3.5, 0.02, i - 0.5)
		add_child(h)
		var v := MeshInstance3D.new()
		var v_mesh := BoxMesh.new()
		v_mesh.size = Vector3(0.05, 0.05, 8.0)
		v.mesh = v_mesh
		v.material_override = AoDMaterials.brass()
		v.position = Vector3(i - 0.5, 0.02, 3.5)
		add_child(v)


func _build_bench() -> void:
	var bench_base := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(8.5, 0.12, 1.0)
	bench_base.mesh = mesh
	bench_base.material_override = AoDMaterials.brass()
	bench_base.position = Vector3(3.5, -0.06, 8.45)
	add_child(bench_base)
	for i in AoDDefs.BENCH_SIZE:
		var mi := MeshInstance3D.new()
		var slot := BoxMesh.new()
		slot.size = Vector3(0.9, 0.05, 0.9)
		mi.mesh = slot
		mi.material_override = AoDMaterials.flat(Color(0.07, 0.09, 0.16), 0.2, 0.3, 0.4)
		mi.position = Vector3(i, 0.0, 8.45)
		add_child(mi)
		bench_slots.append(mi)


func _build_moon() -> void:
	moon = Node3D.new()
	moon.name = "LunaRota"
	moon.position = Vector3(11.4, 4.4, 5.4)
	add_child(moon)

	var light_half := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.15
	sphere.height = 2.3
	sphere.radial_segments = 24
	sphere.rings = 12
	light_half.mesh = sphere
	light_half.material_override = AoDMaterials.porcelain()
	light_half.position = Vector3(-0.28, 0, 0)
	moon.add_child(light_half)
	moon_light = light_half

	var dark_half := MeshInstance3D.new()
	var dark_sphere := SphereMesh.new()
	dark_sphere.radius = 1.15
	dark_sphere.height = 2.3
	dark_sphere.radial_segments = 24
	dark_sphere.rings = 12
	dark_half.mesh = dark_sphere
	dark_half.material_override = AoDMaterials.moon_dark()
	dark_half.position = Vector3(0.34, 0.04, -0.05)
	moon.add_child(dark_half)

	# Grieta de eclipse entre las dos mitades.
	var crack := MeshInstance3D.new()
	var crack_mesh := BoxMesh.new()
	crack_mesh.size = Vector3(0.3, 2.26, 0.05)
	crack.mesh = crack_mesh
	crack.material_override = AoDMaterials.additive(Color(0.75, 0.25, 0.45), 1.4)
	moon.add_child(crack)

	# Halo tenue.
	var halo := MeshInstance3D.new()
	var halo_mesh := TorusMesh.new()
	halo_mesh.inner_radius = 1.22
	halo_mesh.outer_radius = 1.30
	halo_mesh.rings = 32
	halo.mesh = halo_mesh
	halo.material_override = AoDMaterials.additive(Color(0.85, 0.8, 0.95), 0.25)
	halo.rotation.x = 1.2
	moon.add_child(halo)


func _build_periphery() -> void:
	# Estandartes de facción en las esquinas.
	var corners := [
		[Vector3(-1.7, 0, 1.2), 0.6],
		[Vector3(-1.7, 0, 6.6), 0.6],
		[Vector3(8.7, 0, 6.6), -0.6],
		[Vector3(8.7, 0, 1.2), -0.6],
	]
	var colors := [
		AoDHeroData.FACTIONS["abisal"]["color"],
		AoDHeroData.FACTIONS["celestial"]["color"],
		AoDHeroData.FACTIONS["espectral"]["color"],
		Color(0.6, 0.5, 0.7),
	]
	for i in corners.size():
		var entry: Array = corners[i]
		var pole := MeshInstance3D.new()
		var pole_mesh := CylinderMesh.new()
		pole_mesh.top_radius = 0.03
		pole_mesh.bottom_radius = 0.045
		pole_mesh.height = 2.4
		pole.mesh = pole_mesh
		pole.material_override = AoDMaterials.brass()
		pole.position = entry[0] + Vector3(0, 1.2, 0)
		add_child(pole)

		var cloth := MeshInstance3D.new()
		var cloth_mesh := PlaneMesh.new()
		cloth_mesh.size = Vector2(0.8, 1.5)
		cloth.mesh = cloth_mesh
		var mat := AoDMaterials.banner(colors[i].darkened(0.35))
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.material_override = mat
		cloth.position = entry[0] + Vector3(0.4 * signf(float(entry[1])), 1.75, 0)
		cloth.rotation.y = float(entry[1])
		add_child(cloth)
		banners.append(cloth)

	# Ruinas: columnas rotas suspendidas.
	var ruin_spots := [
		Vector3(-2.6, 0.6, 4.2), Vector3(9.8, 0.9, 8.4),
		Vector3(1.2, 0.4, 10.4), Vector3(6.8, 0.7, 10.2),
	]
	for i in ruin_spots.size():
		var column := MeshInstance3D.new()
		var col_mesh := CylinderMesh.new()
		col_mesh.top_radius = 0.28
		col_mesh.bottom_radius = 0.34
		col_mesh.height = 1.4 + i * 0.3
		column.mesh = col_mesh
		column.material_override = AoDMaterials.flat(Color(0.16, 0.17, 0.24), 0.15, 0.1, 0.8)
		column.position = ruin_spots[i]
		column.rotation.z = 0.08 * (1 if i % 2 == 0 else -1)
		add_child(column)

	# Motas de polvo.
	var dust := CPUParticles3D.new()
	dust.amount = 60
	dust.lifetime = 6.0
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(5.5, 2.0, 5.5)
	dust.position = Vector3(3.5, 2.0, 3.5)
	dust.direction = Vector3(0, 1, 0)
	dust.spread = 30.0
	dust.gravity = Vector3(0, 0.05, 0)
	dust.initial_velocity_min = 0.05
	dust.initial_velocity_max = 0.2
	dust.scale_amount_min = 0.02
	dust.scale_amount_max = 0.05
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	dust.mesh = quad
	dust.material_override = AoDMaterials.additive(Color(0.85, 0.8, 1.0), 0.8)
	add_child(dust)


func _build_eclipse() -> void:
	for side in 2:
		var node := Node3D.new()
		node.name = "FragmentoEclipse%d" % side
		var disc := MeshInstance3D.new()
		var disc_mesh := SphereMesh.new()
		disc_mesh.radius = 0.55
		disc_mesh.height = 1.1
		disc_mesh.radial_segments = 20
		disc_mesh.rings = 10
		disc.mesh = disc_mesh
		disc.material_override = AoDMaterials.additive(Color(0.85, 0.25, 0.42), 0.75)
		disc.scale = Vector3(1, 0.18, 1)
		node.add_child(disc)
		var rim := MeshInstance3D.new()
		var rim_mesh := TorusMesh.new()
		rim_mesh.inner_radius = 0.52
		rim_mesh.outer_radius = 0.60
		rim.mesh = rim_mesh
		rim.material_override = AoDMaterials.additive(Color(1.0, 0.85, 0.7), 1.2)
		rim.rotation.x = 1.5708
		node.add_child(rim)
		var target_x := -1.9 if side == 0 else 9.9
		node.position = Vector3(target_x, 1.4, 5.8)
		node.set_meta("target", Vector3(target_x, 2.3, 3.8))
		add_child(node)
		eclipse_nodes.append(node)


func _process(delta: float) -> void:
	_time += delta
	if moon != null:
		moon.rotation.y = sin(_time * 0.08) * 0.3
		moon.position.y = 4.4 + sin(_time * 0.35) * 0.10
	for i in banners.size():
		var b: MeshInstance3D = banners[i]
		b.rotation.z = sin(_time * 1.3 + i) * 0.06
	for i in eclipse_nodes.size():
		var node: Node3D = eclipse_nodes[i]
		var target: Vector3 = node.get_meta("target")
		var speed := 0.8 if combat_active else 0.3
		node.position = node.position.lerp(target if combat_active else target + Vector3(0, -1.0, 3.2), minf(1.0, delta * speed))
		node.rotation.y += delta * 0.5
	if link_active and link_arc != null:
		for i in link_arc.get_child_count():
			var orb := link_arc.get_child(i) as MeshInstance3D
			orb.scale = Vector3.ONE * (0.7 + sin(_time * 4.0 + i * 0.7) * 0.25)


# ---------------------------------------------------------------- API

func tile_world(pos: Vector2i) -> Vector3:
	return Vector3(float(pos.x), 0.04, float(pos.y))


func bench_world(index: int) -> Vector3:
	return Vector3(float(index), 0.04, 8.45)


func world_to_tile(world: Vector3) -> Vector2i:
	var x := int(roundf(world.x))
	var y := int(roundf(world.z))
	return Vector2i(x, y) if AoDDefs.in_board(Vector2i(x, y)) else Vector2i(-1, -1)


func world_to_bench(world: Vector3) -> int:
	if world.z < 7.9 or world.z > 9.0:
		return -1
	var index := int(roundf(world.x))
	return index if index >= 0 and index < AoDDefs.BENCH_SIZE else -1


func _highlight_material(color: Color) -> ShaderMaterial:
	var key := color.to_html()
	if not _highlight_materials.has(key):
		_highlight_materials[key] = AoDMaterials.additive(color, 1.0)
	return _highlight_materials[key]


func clear_highlights() -> void:
	for pos in highlights:
		var node: Node3D = highlights[pos]
		if is_instance_valid(node):
			node.queue_free()
	highlights.clear()


func highlight_tile(pos: Vector2i, color: Color) -> void:
	if highlights.has(pos):
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _highlight_mesh
	mi.material_override = _highlight_material(color)
	mi.position = tile_world(pos) + Vector3(0, 0.04, 0)
	add_child(mi)
	highlights[pos] = mi


func show_range(pos: Vector2i, range: int, color: Color = Color(0.35, 0.8, 1.0)) -> void:
	for y in AoDDefs.BOARD_SIZE:
		for x in AoDDefs.BOARD_SIZE:
			var p := Vector2i(x, y)
			if AoDDefs.manhattan(p, pos) <= range and p != pos:
				highlight_tile(p, color)


func show_link(from_pos: Vector2i, to_pos: Vector2i, charge: float) -> void:
	link_active = true
	for child in link_arc.get_children():
		child.queue_free()
	var a := tile_world(from_pos) + Vector3(0, 0.10, 0)
	var b := tile_world(to_pos) + Vector3(0, 0.10, 0)
	var count := 14
	for i in count:
		var t := float(i) / float(count - 1)
		var p := a.lerp(b, t)
		p.y += sin(t * PI) * 0.55
		var orb := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.035
		mesh.height = 0.07
		mesh.radial_segments = 8
		mesh.rings = 4
		orb.mesh = mesh
		var energy := clampf(charge / 100.0, 0.15, 1.0)
		orb.material_override = AoDMaterials.additive(Color(1.0, 0.75 + 0.25 * energy, 0.35), 0.6 + energy * 1.6)
		orb.position = p
		link_arc.add_child(orb)
	link_arc.visible = true


func hide_link() -> void:
	link_active = false
	link_arc.visible = false


func set_combat(active: bool) -> void:
	combat_active = active


func set_bench_highlight(index: int, color: Color) -> void:
	if index >= 0 and index < bench_slots.size():
		bench_slots[index].material_override = AoDMaterials.flat(color, 1.2, 0.0, 0.4)


func reset_bench_highlights() -> void:
	for i in bench_slots.size():
		bench_slots[i].material_override = AoDMaterials.flat(Color(0.07, 0.09, 0.16), 0.2, 0.3, 0.4)
