class_name AoDHeroFactory
## Fábrica procedural de modelos articulados. Cada héroe se construye con
## piezas estilizadas y animables en el propio motor, diferenciadas por
## silueta, peinado, postura y arma. El arte es provisional y sustituible sin
## tocar estadísticas ni IA: solo cambia lo que devuelve esta fábrica.

const OUTLINE_PARTS := true


static func build(hero_id: String, star: int, awakened: bool) -> Dictionary:
	var data: Dictionary = AoDHeroData.hero(hero_id)
	var v: Dictionary = data.get("visual", {})
	var skin := Color(str(v.get("color_piel", "#e8c8b0")))
	var cloth := Color(str(v.get("traje", "#232028")))
	var accent := Color(str(v.get("acento", "#b3283c")))
	var hair_color := Color(str(v.get("color_pelo", "#2a2438")))
	var streak_color := Color(0, 0, 0)
	var streak_text := str(v.get("mechon", ""))
	if streak_text != "":
		streak_color = Color(streak_text)
	var hair_style := str(v.get("pelo", "corto"))
	var weapon_type := str(v.get("arma", "sable"))
	var has_cape := bool(v.get("capa", false))

	var root := Node3D.new()
	root.name = "Modelo"

	var visual := Node3D.new()
	visual.name = "Visual"
	root.add_child(visual)

	# --- Cadera y piernas.
	var hips := Node3D.new()
	hips.name = "Cadera"
	hips.position = Vector3(0, 0.52, 0)
	visual.add_child(hips)

	var hip_mesh := _mesh_box(Vector3(0.15, 0.10, 0.10), cloth)
	hips.add_child(hip_mesh)

	var leg_l := _build_leg(hips, -0.05, cloth, skin)
	var leg_r := _build_leg(hips, 0.05, cloth, skin)

	# --- Torso.
	var torso := Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0, 0.16, 0)
	hips.add_child(torso)

	var chest := _mesh_box(Vector3(0.20, 0.26, 0.12), cloth)
	chest.position = Vector3(0, 0.10, 0)
	torso.add_child(chest)
	var belt := _mesh_box(Vector3(0.21, 0.05, 0.13), accent)
	belt.position = Vector3(0, -0.02, 0)
	torso.add_child(belt)

	# --- Cabeza.
	var head := Node3D.new()
	head.name = "Cabeza"
	head.position = Vector3(0, 0.32, 0)
	torso.add_child(head)
	var skull := _mesh_sphere(0.075, skin)
	skull.scale = Vector3(1.0, 1.08, 0.95)
	head.add_child(skull)
	_build_face(head, skin)
	var hair_node := _build_hair(head, hair_style, hair_color, streak_color)
	_build_headwear(head, hero_id, star)

	# --- Brazos.
	var arm_l := _build_arm(torso, -0.13, cloth, skin)
	var arm_r := _build_arm(torso, 0.13, cloth, skin)

	# --- Capa.
	var cape: Node3D = null
	if has_cape:
		cape = _build_cape(torso, cloth, accent)

	# --- Hombreras y evolución por estrellas.
	var pauldron: Node3D = null
	if star >= 2 or bool(v.get("hombrera", false)):
		pauldron = _build_pauldron(torso, hero_id, star)

	# --- Arma.
	var weapon_r := _build_weapon(weapon_type, star, awakened, hero_id, false)
	if weapon_r != null:
		weapon_r.name = "ArmaDerecha"
		arm_r["hand"].add_child(weapon_r)
	var weapon_l: Node3D = null
	if weapon_type == "espadas" or weapon_type == "dagas":
		weapon_l = _build_weapon(weapon_type, star, awakened, hero_id, true)
		if weapon_l != null:
			weapon_l.name = "ArmaIzquierda"
			arm_l["hand"].add_child(weapon_l)

	# --- Fragmentos orbitales de tres estrellas (Yura).
	var orbit: Node3D = null
	if star >= 3 and hero_id == "yura":
		orbit = _build_orbit(accent)

	# --- Aura de despertar.
	var aura: Node3D = null
	if awakened:
		aura = _build_aura(accent)

	return {
		"root": root,
		"visual": visual,
		"hips": hips,
		"torso": torso,
		"head": head,
		"hair": hair_node,
		"arm_l": arm_l["shoulder"],
		"elbow_l": arm_l["elbow"],
		"hand_l": arm_l["hand"],
		"arm_r": arm_r["shoulder"],
		"elbow_r": arm_r["elbow"],
		"hand_r": arm_r["hand"],
		"leg_l": leg_l["hip"],
		"knee_l": leg_l["knee"],
		"leg_r": leg_r["hip"],
		"knee_r": leg_r["knee"],
		"cape": cape,
		"pauldron": pauldron,
		"weapon_r": weapon_r,
		"weapon_l": weapon_l,
		"orbit": orbit,
		"aura": aura,
		"weapon_type": weapon_type,
	}


# ---------------------------------------------------------------- piezas

static func _mesh_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = AoDMaterials.cel(color)
	if OUTLINE_PARTS:
		mi.add_child(_outline_copy(size, "box"))
	return mi


static func _mesh_sphere(radius: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	mi.mesh = mesh
	mi.material_override = AoDMaterials.cel(color)
	if OUTLINE_PARTS:
		var outline := MeshInstance3D.new()
		outline.mesh = mesh
		outline.material_override = AoDMaterials.outline()
		outline.scale = Vector3.ONE * 1.0
		mi.add_child(outline)
	return mi


static func _mesh_capsule(radius: float, height: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mi.mesh = mesh
	mi.material_override = AoDMaterials.cel(color)
	return mi


static func _mesh_cylinder(top: float, bottom: float, height: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 10
	mi.mesh = mesh
	mi.material_override = AoDMaterials.cel(color)
	return mi


static func _mesh_torus(inner: float, outer: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 16
	mesh.ring_segments = 8
	mi.mesh = mesh
	mi.material_override = AoDMaterials.cel(color, 0.4)
	return mi


static func _outline_copy(size: Vector3, _kind: String) -> MeshInstance3D:
	var outline := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	outline.mesh = mesh
	outline.material_override = AoDMaterials.outline()
	return outline


static func _build_leg(parent: Node3D, x: float, cloth: Color, skin: Color) -> Dictionary:
	var hip := Node3D.new()
	hip.position = Vector3(x, -0.02, 0)
	parent.add_child(hip)
	var thigh := _mesh_capsule(0.045, 0.22, cloth)
	thigh.position = Vector3(0, -0.11, 0)
	hip.add_child(thigh)
	var knee := Node3D.new()
	knee.position = Vector3(0, -0.22, 0)
	hip.add_child(knee)
	var shin := _mesh_capsule(0.038, 0.20, skin)
	shin.position = Vector3(0, -0.10, 0)
	knee.add_child(shin)
	var foot := _mesh_box(Vector3(0.07, 0.045, 0.12), Color(0.12, 0.11, 0.15))
	foot.position = Vector3(0, -0.21, -0.02)
	knee.add_child(foot)
	return {"hip": hip, "knee": knee}


static func _build_arm(torso: Node3D, x: float, cloth: Color, skin: Color) -> Dictionary:
	var shoulder := Node3D.new()
	shoulder.position = Vector3(x, 0.20, 0)
	torso.add_child(shoulder)
	var upper := _mesh_capsule(0.035, 0.18, cloth)
	upper.position = Vector3(0, -0.09, 0)
	shoulder.add_child(upper)
	var elbow := Node3D.new()
	elbow.position = Vector3(0, -0.18, 0)
	shoulder.add_child(elbow)
	var forearm := _mesh_capsule(0.030, 0.16, skin)
	forearm.position = Vector3(0, -0.08, 0)
	elbow.add_child(forearm)
	var hand := Node3D.new()
	hand.position = Vector3(0, -0.16, 0)
	elbow.add_child(hand)
	var palm := _mesh_sphere(0.038, skin)
	hand.add_child(palm)
	return {"shoulder": shoulder, "elbow": elbow, "hand": hand}


static func _build_face(head: Node3D, _skin: Color) -> void:
	var eye_mat := AoDMaterials.flat(Color(0.09, 0.07, 0.12), 0.0, 0.0, 0.9)
	for side in [-1, 1]:
		var eye := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.022, 0.03, 0.012)
		eye.mesh = mesh
		eye.material_override = eye_mat
		eye.position = Vector3(0.032 * side, 0.005, -0.068)
		head.add_child(eye)
		var shine := MeshInstance3D.new()
		var shine_mesh := BoxMesh.new()
		shine_mesh.size = Vector3(0.007, 0.009, 0.006)
		shine.mesh = shine_mesh
		shine.material_override = AoDMaterials.unshaded(Color(1, 1, 1))
		shine.position = Vector3(0.037 * side, 0.012, -0.074)
		head.add_child(shine)


static func _build_hair(head: Node3D, style: String, color: Color, streak: Color) -> Node3D:
	var node := Node3D.new()
	node.name = "Pelo"
	head.add_child(node)
	var cap := _mesh_sphere(0.081, color)
	cap.scale = Vector3(1.04, 1.02, 1.02)
	cap.position = Vector3(0, 0.012, 0.008)
	node.add_child(cap)
	# Flequillo.
	var fringe := _mesh_box(Vector3(0.13, 0.05, 0.05), color)
	fringe.position = Vector3(0, 0.045, -0.055)
	fringe.rotation.x = -0.35
	node.add_child(fringe)
	if streak != Color(0, 0, 0):
		var streak_mesh := _mesh_box(Vector3(0.022, 0.09, 0.02), streak)
		streak_mesh.position = Vector3(0.035, 0.055, -0.062)
		streak_mesh.rotation.z = -0.25
		node.add_child(streak_mesh)
	match style:
		"coleta":
			var tie := _mesh_torus(0.012, 0.022, Color(0.85, 0.8, 0.9))
			tie.position = Vector3(0, 0.075, 0.055)
			tie.rotation.x = 1.2
			node.add_child(tie)
			var last := Node3D.new()
			last.position = Vector3(0, 0.07, 0.06)
			node.add_child(last)
			for i in 3:
				var seg := _mesh_capsule(0.030 - i * 0.005, 0.10, color)
				seg.position = Vector3(0, -0.05 - i * 0.085, 0.045 + i * 0.01)
				seg.rotation.x = 0.35
				last.add_child(seg)
		"largo":
			var back := _mesh_box(Vector3(0.15, 0.30, 0.05), color)
			back.position = Vector3(0, -0.11, 0.055)
			node.add_child(back)
			var tip := _mesh_box(Vector3(0.10, 0.10, 0.04), color)
			tip.position = Vector3(0, -0.27, 0.05)
			tip.rotation.x = 0.2
			node.add_child(tip)
		"capucha":
			var hood := _mesh_cylinder(0.02, 0.115, 0.20, color)
			hood.position = Vector3(0, 0.055, 0.01)
			node.add_child(hood)
			var hood_back := _mesh_box(Vector3(0.16, 0.22, 0.06), color)
			hood_back.position = Vector3(0, -0.05, 0.075)
			node.add_child(hood_back)
		"casco":
			var dome := _mesh_sphere(0.085, Color(0.78, 0.65, 0.30))
			dome.scale = Vector3(1.05, 0.85, 1.05)
			dome.position = Vector3(0, 0.03, 0)
			node.add_child(dome)
			var crest := _mesh_box(Vector3(0.02, 0.09, 0.16), Color(0.85, 0.72, 0.35))
			crest.position = Vector3(0, 0.10, 0.0)
			node.add_child(crest)
		_:
			var spike := _mesh_box(Vector3(0.04, 0.06, 0.05), color)
			spike.position = Vector3(0.05, 0.07, -0.03)
			spike.rotation.z = -0.5
			node.add_child(spike)
	return node


static func _build_headwear(head: Node3D, hero_id: String, star: int) -> void:
	# Halos y coronas sutiles para algunas piezas de tres estrellas.
	if star >= 3:
		var halo := _mesh_torus(0.075, 0.085, Color(0.95, 0.88, 0.65))
		halo.position = Vector3(0, 0.12, 0)
		halo.rotation.x = 1.5708
		head.add_child(halo)


static func _build_cape(torso: Node3D, cloth: Color, accent: Color) -> Node3D:
	var cape := Node3D.new()
	cape.name = "Capa"
	cape.position = Vector3(0, 0.20, 0.075)
	torso.add_child(cape)
	var cloth_mesh := _mesh_box(Vector3(0.22, 0.40, 0.015), cloth)
	cloth_mesh.position = Vector3(0, -0.20, 0.01)
	cape.add_child(cloth_mesh)
	var trim := _mesh_box(Vector3(0.22, 0.03, 0.02), accent)
	trim.position = Vector3(0, -0.39, 0.012)
	cape.add_child(trim)
	return cape


static func _build_pauldron(torso: Node3D, hero_id: String, star: int) -> Node3D:
	var node := Node3D.new()
	node.name = "Hombrera"
	node.position = Vector3(-0.14, 0.21, 0)
	torso.add_child(node)
	var color := Color(0.93, 0.91, 0.96) if hero_id == "yura" else Color(0.55, 0.52, 0.60)
	var pad := _mesh_sphere(0.055, color)
	pad.scale = Vector3(1.2, 0.75, 1.0)
	node.add_child(pad)
	if star >= 3:
		var trim := _mesh_torus(0.045, 0.055, Color(0.85, 0.72, 0.35))
		trim.rotation.x = 1.2
		node.add_child(trim)
	return node


static func _build_orbit(accent: Color) -> Node3D:
	var node := Node3D.new()
	node.name = "Fragmentos"
	for i in 3:
		var shard := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.035, 0.06, 0.012)
		shard.mesh = mesh
		shard.material_override = AoDMaterials.additive(accent, 2.0)
		shard.position = Vector3(0, 0, 0)
		node.add_child(shard)
	return node


static func _build_aura(accent: Color) -> Node3D:
	var node := Node3D.new()
	node.name = "Aura"
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.16
	mesh.outer_radius = 0.19
	mesh.rings = 20
	ring.mesh = mesh
	ring.material_override = AoDMaterials.additive(accent, 1.6)
	ring.position = Vector3(0, 0.03, 0)
	node.add_child(ring)
	return node


# ---------------------------------------------------------------- armas

static func _build_weapon(type: String, star: int, awakened: bool, hero_id: String, left: bool) -> Node3D:
	var node := Node3D.new()
	var steel := Color(0.82, 0.84, 0.90)
	var dark := Color(0.16, 0.14, 0.20)
	var accent := Color(0.70, 0.16, 0.24)
	match type:
		"sable":
			var handle := _mesh_cylinder(0.012, 0.014, 0.10, dark)
			handle.rotation.x = 1.5708
			node.add_child(handle)
			var guard := _mesh_torus(0.02, 0.035, Color(0.72, 0.62, 0.40))
			guard.position = Vector3(0, 0, -0.055)
			guard.rotation.x = 1.5708
			node.add_child(guard)
			var blade := _mesh_box(Vector3(0.022, 0.008, 0.34), steel)
			blade.position = Vector3(0, 0, -0.23)
			blade.rotation.x = -0.06
			node.add_child(blade)
			if star >= 2:
				var moon := _mesh_torus(0.045, 0.055, accent)
				moon.position = Vector3(0, 0, -0.07)
				moon.rotation.x = 1.5708
				moon.scale = Vector3(1.0, 1.0, 0.35)
				node.add_child(moon)
			if star >= 3:
				var second := _mesh_box(Vector3(0.018, 0.007, 0.30), accent)
				second.position = Vector3(0.02, 0.012, -0.21)
				second.rotation.x = -0.1
				second.rotation.y = 0.18
				node.add_child(second)
		"espadas", "dagas":
			var scale := 1.0 if type == "espadas" else 0.72
			var blade := _mesh_box(Vector3(0.022, 0.007, 0.26 * scale), steel)
			blade.position = Vector3(0, 0, -0.16 * scale)
			node.add_child(blade)
			var guard := _mesh_box(Vector3(0.07 * scale, 0.012, 0.02), dark)
			guard.position = Vector3(0, 0, -0.03)
			node.add_child(guard)
			var grip := _mesh_cylinder(0.012, 0.014, 0.08 * scale, dark)
			grip.rotation.x = 1.5708
			node.add_child(grip)
			if star >= 3:
				var glow := _mesh_box(Vector3(0.026, 0.010, 0.24 * scale), accent)
				glow.position = Vector3(0, 0, -0.16 * scale)
				node.add_child(glow)
		"escudo":
			var shield := _mesh_box(Vector3(0.26, 0.34, 0.035), dark)
			shield.position = Vector3(0, 0, -0.02)
			node.add_child(shield)
			var rim := _mesh_box(Vector3(0.28, 0.05, 0.04), Color(0.62, 0.47, 0.22))
			rim.position = Vector3(0, 0.16, -0.02)
			node.add_child(rim)
			var boss := _mesh_sphere(0.045, Color(0.72, 0.62, 0.40))
			boss.position = Vector3(0, 0, -0.045)
			node.add_child(boss)
		"ballesta":
			var stock := _mesh_box(Vector3(0.04, 0.05, 0.34), dark)
			stock.position = Vector3(0, 0, -0.12)
			node.add_child(stock)
			var bow := _mesh_box(Vector3(0.26, 0.025, 0.025), steel)
			bow.position = Vector3(0, 0.01, -0.24)
			node.add_child(bow)
			var string := _mesh_box(Vector3(0.005, 0.005, 0.16), Color(0.9, 0.2, 0.25))
			string.position = Vector3(0, 0.01, -0.16)
			node.add_child(string)
		"baculo":
			var shaft := _mesh_cylinder(0.014, 0.016, 0.62, dark)
			shaft.rotation.x = 0.35
			shaft.position = Vector3(0, 0.05, -0.1)
			node.add_child(shaft)
			var bell := _mesh_sphere(0.05, Color(0.75, 0.68, 0.42))
			bell.position = Vector3(0, 0.34, -0.2)
			bell.scale = Vector3(1.0, 1.2, 1.0)
			node.add_child(bell)
			var ring := _mesh_torus(0.03, 0.045, accent)
			ring.position = Vector3(0, 0.30, -0.19)
			ring.rotation.x = 1.2
			node.add_child(ring)
		"abanico":
			var fan := _mesh_box(Vector3(0.24, 0.015, 0.16), Color(0.92, 0.90, 0.98))
			fan.position = Vector3(0, 0.02, -0.10)
			fan.rotation.x = -0.25
			node.add_child(fan)
			for i in 3:
				var rib := _mesh_box(Vector3(0.008, 0.02, 0.15), Color(0.85, 0.78, 0.55))
				rib.position = Vector3(-0.07 + i * 0.07, 0.025, -0.10)
				rib.rotation.x = -0.25
				node.add_child(rib)
		"arco":
			var arc := _mesh_torus(0.16, 0.175, Color(0.85, 0.72, 0.35))
			arc.rotation.z = 1.5708
			arc.rotation.y = 1.5708
			arc.position = Vector3(0, 0, -0.12)
			node.add_child(arc)
			var string := _mesh_box(Vector3(0.004, 0.32, 0.004), Color(0.95, 0.93, 0.85))
			string.position = Vector3(0, 0, -0.12)
			node.add_child(string)
		"maza":
			var shaft := _mesh_cylinder(0.016, 0.018, 0.46, dark)
			shaft.rotation.x = 0.4
			shaft.position = Vector3(0, 0.03, -0.08)
			node.add_child(shaft)
			var head := _mesh_sphere(0.075, Color(0.70, 0.62, 0.38))
			head.position = Vector3(0, 0.22, -0.17)
			head.scale = Vector3(1.0, 0.85, 1.0)
			node.add_child(head)
			var spike := _mesh_cylinder(0.0, 0.03, 0.09, Color(0.80, 0.70, 0.45))
			spike.position = Vector3(0, 0.30, -0.17)
			node.add_child(spike)
		"lanza":
			var shaft := _mesh_cylinder(0.012, 0.014, 0.72, dark)
			shaft.rotation.x = 0.3
			shaft.position = Vector3(0, 0.06, -0.1)
			node.add_child(shaft)
			var tip := _mesh_cylinder(0.0, 0.035, 0.14, steel)
			tip.position = Vector3(0, 0.40, -0.21)
			tip.rotation.x = 0.3
			node.add_child(tip)
			var tassel := _mesh_box(Vector3(0.03, 0.10, 0.02), accent)
			tassel.position = Vector3(0, 0.30, -0.18)
			node.add_child(tassel)
		"libro":
			var cover := _mesh_box(Vector3(0.20, 0.03, 0.26), Color(0.30, 0.22, 0.42))
			cover.position = Vector3(0, 0, -0.10)
			node.add_child(cover)
			var pages := _mesh_box(Vector3(0.18, 0.02, 0.23), Color(0.93, 0.91, 0.98))
			pages.position = Vector3(0, 0.025, -0.10)
			node.add_child(pages)
			var rune := _mesh_torus(0.02, 0.035, accent)
			rune.position = Vector3(0, 0.035, -0.10)
			rune.rotation.x = 1.5708
			node.add_child(rune)
	if awakened:
		# El arma despertada gana un filo luminoso y una hoja adicional en Yura.
		if hero_id == "yura" and type == "sable":
			var split := _mesh_box(Vector3(0.020, 0.007, 0.30), accent)
			split.position = Vector3(-0.03, 0.015, -0.20)
			split.rotation.y = -0.22
			node.add_child(split)
			var glow := _mesh_box(Vector3(0.030, 0.010, 0.33), Color(1.0, 0.85, 0.9))
			glow.position = Vector3(0, 0.004, -0.22)
			node.add_child(glow)
		else:
			var glow := _mesh_box(Vector3(0.05, 0.02, 0.20), accent)
			glow.position = Vector3(0, 0.02, -0.18)
			node.add_child(glow)
	# Los zurdos no existen en el prototipo, pero la factoría lo permite.
	if left:
		node.scale.x = -1.0
	return node
