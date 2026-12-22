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
var _motion_role := ""
var _motion_weapon := ""
var _motion_bias := 0.0
var _motion_tilt := 0.0
var _motion_slot := 0
var _motion_swing := 1.0
var _motion_bones: Dictionary = {}
# The imported clip is authoritative. Save/restore the local base for every
# additive joint so unkeyed tracks cannot accumulate rotation across frames.
var _motion_base: Dictionary = {}

func setup(id: String, stars: int, awakened: bool) -> void:
	identity = id
	_motion_role = AoDHeroData.class_of(id)
	_motion_weapon = str(AoDHeroData.hero(id).get("visual",{}).get("arma",""))
	_motion_bias = float(posmod(id.hash(),251)-125) * .00056
	_motion_tilt = float(posmod(("pose:"+id).hash(),257)-128) * .00047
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
	for joint in ["pelvis","spine_01","spine_02","spine_03","neck_01","Head",
			"clavicle_l","clavicle_r","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r",
			"hand_l","hand_r","thigh_l","thigh_r","calf_l","calf_r","foot_l","foot_r"]:
		_motion_bones[joint] = skeleton.find_bone(joint)
	hair = skeleton.find_bone("HairSway")
	cape = skeleton.find_bone("CapeSway")
	hem = skeleton.find_bone("CapeHem")
	for bone in [hair,cape,hem]:
		if bone >= 0:
			secondary_rest[bone] = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_tune_meshes(model)
	AoDSolarWardrobe.apply(self)
	AoDLunarWardrobe.apply(self)
	if AoDHeroArtProfiles.has_profile(identity):
		_finish_costume(model)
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
				var faction := AoDHeroData.faction_of(identity)
				if faction in ["luz_lunar","solar"]:
					var surface := str(mi.name).to_lower()
					if "cape" in surface or "coat" in surface or "corset" in surface:
						m.albedo_color = m.albedo_color.lerp(Color("#263d70" if faction=="luz_lunar" else "#762b22"),.62)
					elif "hair" in surface and not "bow" in surface:
						m.albedo_color = m.albedo_color.lerp(Color("#d4e3ff" if faction=="luz_lunar" else "#ffcb74"),.63)
					elif "pauldron" in surface or "weapon" in surface:
						m.albedo_color = m.albedo_color.lerp(Color("#b8d2f2" if faction=="luz_lunar" else "#efae4e"),.68)
						m.emission_enabled=true
						m.emission=accent
						m.emission_energy_multiplier=.14
				if AoDHeroArtProfiles.has_profile(identity):
					var material_name:=str(original.resource_name).to_lower()
					if "eyeiris" in material_name:
						m.albedo_color=Color.WHITE.lerp(AoDHeroArtProfiles.portrait_tone(identity,"iris"),.50)
					elif "face_00_skin" in material_name:
						m.albedo_color=Color.WHITE.lerp(AoDHeroArtProfiles.portrait_tone(identity,"skin"),.26)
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

# Apply the same authored anime light response to inherited costume fabric and
# new tailoring. Preserve skinned face/hair and transparent eye materials.
func _finish_costume(node:Node) -> void:
	if node is MeshInstance3D:
		var mi:=node as MeshInstance3D
		var part:=str(mi.name).to_lower()
		if mi.visible and mi.mesh!=null and not ("face" in part or "hair" in part or "fittedheraldry" in part or "tailored_" in part):
			for i in range(mi.mesh.get_surface_count()):
				var original:=mi.get_active_material(i) as StandardMaterial3D
				if original==null or original.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:continue
				var label:=str(original.resource_name).to_lower()
				if "skin" in label or "eye" in label or "face" in label:continue
				var tint:=original.albedo_color
				var is_solar:=AoDHeroData.faction_of(identity)=="solar"
				if is_solar and ("arms" in part or "legs" in part or "feet" in part):
					var pal:Array=AoDSolarWardrobe.PALETTES[identity]
					var is_metal:=("armor" in label or "steel" in label or "forged" in label or "metal" in label)
					tint=tint.lerp(Color(pal[1] if is_metal else pal[4]),.65)
				var shader_mat:=ShaderMaterial.new()
				shader_mat.shader=preload("res://shaders/wardrobe_cloth.gdshader")
				shader_mat.set_shader_parameter("dye",tint)
				shader_mat.set_shader_parameter("metallicity",.65 if "armor" in label or "steel" in label or "gold" in label or "metal" in label else .1)
				if original.albedo_texture!=null:
					shader_mat.set_shader_parameter("painted",original.albedo_texture)
				mi.set_surface_override_material(i,shader_mat)
	for child in node.get_children():
		_finish_costume(child)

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
	_restore_motion_base()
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
	if clip in ["attack","cast","awaken"]:
		_signature_pose(clip, clampf(elapsed / float(DURATIONS[clip]),0.,1.))

const SIGNATURES := {
	"yura": Vector3(-.22,.30,.10), "iori": Vector3(.19,-.12,-.14),
	"veyra": Vector3(-.09,.16,-.14), "kael": Vector3(.12,.25,.11),
	"sena": Vector3(-.13,-.20,.08), "ruen": Vector3(-.16,.24,-.08),
	"airi": Vector3(-.23,-.30,.15), "orien": Vector3(.25,.09,.05),
	"nami": Vector3(.28,.30,-.14), "sair": Vector3(.23,-.23,.07),
	"rika": Vector3(-.12,.34,-.21), "eiden": Vector3(.08,-.26,.12)
}

func set_action_variant(slot: int, swing: int = 0) -> void:
	_motion_slot = clampi(slot,0,2)
	_motion_swing = 1.0 if swing % 2 == 0 else -1.0

func _restore_motion_base() -> void:
	for bone in _motion_base:
		skeleton.set_bone_pose_rotation(int(bone), _motion_base[bone])
	_motion_base.clear()

func _joint(name: String, euler: Vector3) -> void:
	var bone := int(_motion_bones.get(name,-1))
	if bone < 0:
		return
	if not _motion_base.has(bone):
		_motion_base[bone] = skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * Quaternion.from_euler(euler))

func _signature_pose(clip: String, u: float) -> void:
	# A continuous anticipation -> impact (4/20 or 6/20 sec) -> recoil
	# envelope accents weighted bones only. Tile position/scale stay fixed.
	var wind := sin(PI * clampf(u / .46,0.,1.)) if u < .46 else 0.0
	var strike := sin(PI * clampf((u-.20) / .58,0.,1.)) if u > .20 else 0.0
	var recover := sin(PI * clampf((u-.49) / .51,0.,1.)) if u > .49 else 0.0
	var flow := strike - wind * .55
	var direction := _motion_swing
	var shape: Vector3 = SIGNATURES.get(identity,Vector3(.16+_motion_bias,.21-_motion_bias,.12+_motion_tilt))
	shape = AoDHeroArtProfiles.attack_shape(identity,shape) if clip=="attack" else AoDHeroArtProfiles.cast_shape(identity,shape)
	if clip == "attack":
		# Individual weapon articulation layered on the full imported clips:
		# different torso turns, dominant arm recoil and lower-body balance.
		match _motion_role:
			"guardian":
				var heavy := strike * (1.14 if _motion_weapon == "maza" else 1.0)
				_joint("pelvis",Vector3(.075*wind,.08*flow,0))
				_joint("spine_01",Vector3(.17*heavy-.08*wind,.12*flow,-.04*wind))
				_joint("spine_03",Vector3(.08*heavy,.10*flow,.06*flow))
				_joint("thigh_l",Vector3(-.12*wind+.07*heavy,0,-.035*wind))
				_joint("thigh_r",Vector3(-.10*wind+.09*heavy,0,.035*wind))
				_joint("calf_l",Vector3(.09*wind,0,0))
				_joint("calf_r",Vector3(.09*wind,0,0))
				match _motion_weapon:
					"escudo":
						_joint("upperarm_l",Vector3(-.23*flow,.05*wind,-.16*wind))
						_joint("lowerarm_l",Vector3(.16*heavy,0,.10*wind))
						_joint("upperarm_r",Vector3(.12*wind,0,.08*heavy))
					"lanza":
						_joint("upperarm_r",Vector3(-.18*flow,.28*flow,.08*wind))
						_joint("lowerarm_r",Vector3(-.20*heavy,0,.06*wind))
						_joint("upperarm_l",Vector3(.08*flow,-.16*flow,0))
					_:
						_joint("upperarm_r",Vector3(-.32*wind+.18*heavy,.12*flow,.10*wind))
						_joint("lowerarm_r",Vector3(.24*wind-.12*heavy,0,-.08*wind))
						_joint("upperarm_l",Vector3(.13*wind,-.08*flow,0))
				_joint("Head",Vector3(-.10*heavy,0,0))
			"duelista":
				var spin := direction*(.24+_motion_bias)
				_joint("pelvis",Vector3(-.035*wind,spin*flow,.05*direction*wind))
				_joint("spine_01",Vector3(.075*strike,spin*flow,.07*direction*flow))
				_joint("spine_03",Vector3(-.09*wind,spin*flow,-.095*direction*strike))
				_joint("thigh_l",Vector3(-.13*wind,.07*direction*strike,-.08*wind))
				_joint("thigh_r",Vector3(.10*strike,-.06*direction*wind,.06*wind))
				_joint("calf_l",Vector3(.095*wind,0,0))
				_joint("calf_r",Vector3(.07*recover,0,0))
				_joint("upperarm_r",Vector3(.15*wind,-.23*flow,.25*direction*flow))
				_joint("lowerarm_r",Vector3(.20*wind-.17*strike,.06*direction*flow,0))
				if _motion_weapon in ["espadas","dagas"]:
					_joint("upperarm_l",Vector3(.18*wind,.23*flow,-.22*direction*flow))
					_joint("lowerarm_l",Vector3(.18*wind-.13*strike,0,0))
				else:
					_joint("upperarm_l",Vector3(-.12*strike,.12*wind,-.08*direction*flow))
				_joint("Head",Vector3(-.06*strike,-spin*flow*.45,0))
			"tirador":
				_joint("pelvis",Vector3(.02*wind,-.065*wind,.035*wind))
				_joint("spine_01",Vector3(-.075*strike,.09*wind,.025*recover))
				_joint("spine_03",Vector3(.11*recover,-.115*flow,0))
				_joint("thigh_l",Vector3(-.05*wind,0,-.05*wind))
				_joint("thigh_r",Vector3(.05*strike,0,.04*wind))
				_joint("Head",Vector3(-.06*wind,.08*flow,0))
				match _motion_weapon:
					"arco":
						_joint("upperarm_l",Vector3(-.07*wind,-.18*wind,-.12*wind))
						_joint("upperarm_r",Vector3(.17*wind,.22*wind,.14*wind))
						_joint("lowerarm_r",Vector3(.24*wind-.15*strike,0,.07*recover))
					"ballesta":
						_joint("upperarm_r",Vector3(.12*recover,-.07*wind,.07*wind))
						_joint("upperarm_l",Vector3(.10*recover,.07*wind,-.07*wind))
						_joint("lowerarm_r",Vector3(.14*recover,0,0))
					_:
						_joint("upperarm_r",Vector3(.25*wind,-.20*flow,.18*wind))
						_joint("lowerarm_r",Vector3(.26*wind-.18*strike,0,0))
						_joint("upperarm_l",Vector3(-.08*strike,.10*wind,0))
			_:
				_joint("pelvis",Vector3(.04*wind, .07*flow,0))
				_joint("spine_01",Vector3(-.09*wind,.10*flow,0))
				_joint("spine_03",Vector3(.12*strike,.11*flow,.08*flow))
				_joint("thigh_l",Vector3(-.065*wind,0,-.04*wind))
				_joint("thigh_r",Vector3(-.035*wind,0,.04*wind))
				match _motion_weapon:
					"abanico":
						_joint("upperarm_r",Vector3(-.19*strike,.16*flow,.21*wind))
						_joint("hand_r",Vector3(.12*wind,.14*flow,.17*strike))
						_joint("upperarm_l",Vector3(-.12*strike,-.07*flow,-.12*wind))
					"libro":
						_joint("upperarm_l",Vector3(.13*wind,-.08*flow,0))
						_joint("upperarm_r",Vector3(-.17*strike,.19*flow,.12*wind))
						_joint("lowerarm_r",Vector3(.17*wind-.08*strike,0,0))
					_:
						_joint("upperarm_r",Vector3(-.24*strike,.12*flow,.15*wind))
						_joint("lowerarm_r",Vector3(.14*wind-.10*strike,0,0))
						_joint("upperarm_l",Vector3(-.12*strike,-.11*flow,-.17*wind))
				_joint("Head",Vector3(-.07*strike,0,0))
		# Small per-hero shoulder inclination, never a scale/position trick.
		_joint("clavicle_r",shape * flow * .32)
		_joint("spine_02",Vector3(_motion_tilt*wind,_motion_bias*flow,_motion_tilt*strike))
		_joint("upperarm_r",Vector3(_motion_bias*wind,_motion_tilt*flow,0))
		if AoDHeroArtProfiles.has_profile(identity):
			# Stronger authored follow-through from the chest and supporting arm.
			# Ends at zero on the imported pose, not a new clip restart.
			_joint("spine_02",shape*flow*.55)
			_joint("clavicle_l",Vector3(-shape.x,shape.y*.5,-shape.z)*wind*.45)
			_joint("lowerarm_r",Vector3(shape.x,shape.y*.22,shape.z*.45)*recover*.40)
		return

	# Cast A1, A2 and EX each retain the cast clip but have a different body
	# emphasis; rank/EX is a larger silhouette, not a larger model.
	var variant := 2 if clip == "awaken" else _motion_slot
	var force := [0.70,1.0,1.38][variant] as float
	var lateral := -1.0 if variant == 1 else 1.0
	var weight := (strike-wind*.25)*force
	_joint("spine_01",Vector3(-.10*wind,.07*shape.y*weight,.05*lateral*weight))
	_joint("spine_02",Vector3(shape.x,shape.y*lateral,shape.z)*weight)
	_joint("pelvis",Vector3(-.08*wind,lateral*.09*weight,0))
	_joint("thigh_l",Vector3(-.10*wind,0,-.045*wind*force))
	_joint("thigh_r",Vector3(-.10*wind,0,.045*wind*force))
	_joint("calf_l",Vector3(.085*wind,0,0))
	_joint("calf_r",Vector3(.085*wind,0,0))
	_joint("clavicle_l",Vector3(-.08*weight,-.09*lateral*weight,-.07*wind))
	_joint("clavicle_r",Vector3(-.08*weight,.09*lateral*weight,.07*wind))
	match _motion_role:
		"guardian":
			_joint("upperarm_l",Vector3(-.19*weight,.12*lateral*weight,-.09*wind))
			_joint("upperarm_r",Vector3(-.17*weight,-.12*lateral*weight,.09*wind))
		"duelista":
			_joint("upperarm_r",Vector3(.18*wind-.12*strike,.20*lateral*weight,.15*wind))
			_joint("upperarm_l",Vector3(-.13*strike,-.13*lateral*weight,-.11*wind))
		"tirador":
			_joint("upperarm_l",Vector3(-.09*weight,-.14*lateral*weight,-.09*wind))
			_joint("upperarm_r",Vector3(.18*wind-.14*strike,.19*lateral*weight,.09*wind))
		_:
			_joint("upperarm_l",Vector3(-.18*weight,-.10*lateral*weight,-.19*wind))
			_joint("upperarm_r",Vector3(-.18*weight,.10*lateral*weight,.19*wind))
	_joint("lowerarm_l",Vector3(.09*wind-.10*strike,0,0))
	_joint("lowerarm_r",Vector3(.13*wind-.13*strike,0,0))
	_joint("Head",Vector3(-.09*weight,-shape.y*lateral*weight*.3,0))
	if AoDHeroArtProfiles.has_profile(identity):
		var lift := .18*wind if variant==2 else .08*wind
		_joint("clavicle_r",Vector3(-lift,shape.y*.12*wind,shape.z*.15*weight))
		_joint("clavicle_l",Vector3(-lift,-shape.y*.12*wind,-shape.z*.15*weight))
		_joint("spine_03",Vector3(shape.x*.30,shape.y*.28,shape.z*.28)*weight)
		_joint("lowerarm_r",Vector3(shape.x*.13,-shape.y*.14,shape.z*.26)*recover*force)
