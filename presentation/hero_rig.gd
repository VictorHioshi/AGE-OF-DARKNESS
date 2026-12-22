class_name AoDHeroRig extends Node3D
## Real imported glTF skeleton and time-sampled authored animation clips.
## The simulation retains ownership of positions and impact times.
const DURATIONS := {"attack": .42, "cast": .60, "hurt": .24, "awaken": .95, "death": 1.40}
var skeleton: Skeleton3D
var player: AnimationPlayer
var model: Node3D
var materials: Array[StandardMaterial3D] = []
var colors: Array[Color] = []
var previous := ""
var phase := 0.0
var last_clock := 0.0
var hair := -1
var cape := -1
var hem := -1
var secondary_rest: Dictionary = {}
var accent := Color.WHITE
var identity := ""
var rank := 1
var eclipse := false
static var cache: Dictionary = {}

func setup(id: String, stars: int, awakened: bool) -> void:
	identity = id
	rank = stars
	eclipse = awakened
	accent = Color(str(AoDHeroData.hero(id).get("visual", {}).get("acento", "#ddddff")))
	var model_id := AoDHeroData.model_id(id)
	if not cache.has(model_id):
		cache[model_id] = load("res://assets/models/%s.glb" % model_id)
	var scene: PackedScene = cache[model_id]
	assert(scene != null, "Missing rig: " + id)
	model = scene.instantiate() as Node3D
	add_child(model)
	skeleton = _find(model, "Skeleton3D") as Skeleton3D
	player = _find(model, "AnimationPlayer") as AnimationPlayer
	assert(skeleton != null and player != null, "Invalid rig: " + id)
	hair = skeleton.find_bone("HairSway")
	cape = skeleton.find_bone("CapeSway")
	hem = skeleton.find_bone("CapeHem")
	for bone in [hair,cape,hem]:
		if bone >= 0:
			secondary_rest[bone] = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_tune_meshes(model)
	pose("idle", 0.0, 0.0, false, 0.0)

func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for child in node.get_children():
		var found := _find(child, type)
		if found != null:
			return found
	return null

func _tune_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if "Eclipse_Cape" in mi.name:
			mi.visible = eclipse
		elif "Evolution_Pauldron" in mi.name:
			mi.visible = rank >= 2 or eclipse
		elif mi.name == "Cape":
			mi.visible = not eclipse
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var original := mi.get_active_material(i) as StandardMaterial3D
				if original == null:
					continue
				var m := original.duplicate() as StandardMaterial3D
				m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				m.albedo_color = m.albedo_color.darkened(.17)
				m.roughness = .85
				if AoDHeroData.is_new_hero(identity):
					var part := str(mi.name).to_lower()
					# Preserve skin and ornamental materials; tint fabric and broad armor only.
					if "cape" in part or "coat" in part or "corset" in part or "pauldron" in part or "weapon" in part:
						if not ("embroidered" in part or "filigree" in part or "gilded" in part):
							m.albedo_color = m.albedo_color.lerp(accent.darkened(.33), .26)
					elif "hair" in part and not "bow" in part:
						m.albedo_color = m.albedo_color.lerp(accent.darkened(.5), .18)
				m.cull_mode = BaseMaterial3D.CULL_DISABLED if "Cape" in mi.name or "Hair" in mi.name or "Coat" in mi.name else original.cull_mode
				if rank >= 2 or eclipse:
					var strength := .12 if rank == 2 else .24
					m.albedo_color = m.albedo_color.lerp(accent.lightened(.45), strength if not eclipse else .45)
					if "Weapon" in mi.name or "Cape" in mi.name or "Pauldron" in mi.name:
						m.emission_enabled = true
						m.emission = accent.lightened(.25)
						m.emission_energy_multiplier = .32 if not eclipse else .9
				mi.set_surface_override_material(i, m)
				materials.append(m)
				colors.append(m.albedo_color)
	for child in node.get_children():
		_tune_meshes(child)

func pose(state: String, elapsed: float, clock: float, moving: bool, facing: float) -> void:
	if player == null:
		return
	rotation.y = facing
	var clip := "walk" if moving and state in ["idle", "walk"] else state
	if not player.has_animation(clip):
		clip = "idle"
	var dt := maxf(0., clock - last_clock)
	last_clock = clock
	var length := player.get_animation(clip).length
	if previous != clip:
		player.play(clip)
		previous = clip
		phase = 0.0
	if clip in ["idle", "walk"]:
		phase = fposmod(phase + dt * (1.2 if clip == "walk" else .85), length)
	else:
		phase = clampf(elapsed / float(DURATIONS.get(clip, .60)), 0.0, 1.0) * length
	player.seek(phase, true)
	# Secondary motion changes actual weighted vertices, not the root of the model.
	var sway := sin(clock * (7.0 if moving else 2.8)) * (.13 if moving else .04)
	var impulse := sin(clampf(elapsed / float(DURATIONS.get(clip, .6)), 0., 1.) * PI) * .18 if clip in ["attack", "cast", "awaken"] else 0.0
	if hair >= 0:
		skeleton.set_bone_pose_rotation(hair, secondary_rest[hair] * Quaternion.from_euler(Vector3(sway + impulse, 0., sway * .45)))
	if cape >= 0:
		skeleton.set_bone_pose_rotation(cape, secondary_rest[cape] * Quaternion.from_euler(Vector3(sway * 1.4 + impulse + (.13 if moving else 0.), 0., sway)))
	if hem >= 0:
		skeleton.set_bone_pose_rotation(hem, secondary_rest[hem] * Quaternion.from_euler(Vector3(sway + impulse * .6, 0., -sway)))

	# Individual emphasis layered on the preserved, full-body skeletal clip.
	if clip in ["cast","awaken"]:
		_signature_pose(clip, clampf(elapsed / float(DURATIONS[clip]),0.,1.))

const SIGNATURES := {
	"yura": Vector3(-.22,.30,.10), "iori": Vector3(.19,-.12,-.14),
	"veyra": Vector3(-.09,.16,-.14), "kael": Vector3(.12,.25,.11),
	"sena": Vector3(-.13,-.20,.08), "ruen": Vector3(-.16,.24,-.08),
	"airi": Vector3(-.23,-.30,.15), "orien": Vector3(.25,.09,.05),
	"nami": Vector3(.28,.30,-.14), "sair": Vector3(.23,-.23,.07),
	"rika": Vector3(-.12,.34,-.21), "eiden": Vector3(.08,-.26,.12)
}

func _signature_pose(clip: String, u: float) -> void:
	var shape: Vector3 = SIGNATURES.get(identity,Vector3.ZERO)
	# anticipation -> release -> recovery; the source animation still controls the limbs.
	var accent_weight := sin(u*PI) * cos(u*PI*1.15)
	if clip == "awaken":
		accent_weight = sin(u*PI) * 1.25
	for bone_name in ["spine_02","clavicle_l","clavicle_r"]:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var factor := 1.0 if bone_name == "spine_02" else .33
		var side := -1.0 if bone_name == "clavicle_l" else 1.0
		var e := Vector3(shape.x,shape.y*side,shape.z) * accent_weight * factor
		skeleton.set_bone_pose_rotation(bone,skeleton.get_bone_pose_rotation(bone) * Quaternion.from_euler(e))
