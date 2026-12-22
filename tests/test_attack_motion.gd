extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var cls = load("res://presentation/hero_rig.gd")
	if cls == null:
		quit(1)
		return
	var groups := {}
	var fingerprints := {}
	for entry in AoDHeroData.expansion_roster():
		var id := str(entry["id"])
		var r = cls.new()
		root.add_child(r)
		r.setup(id,1,false)
		r.set_action_variant(0,0)
		r.pose("attack", .2,1,false,0.)
		var baseline = r.skeleton.get_bone_pose_rotation(r.skeleton.find_bone("upperarm_r"))
		var count: int = r._motion_base.size()
		r.pose("attack",.2,1,false,0.)
		var repeat = r.skeleton.get_bone_pose_rotation(r.skeleton.find_bone("upperarm_r"))
		if baseline.angle_to(repeat) > .002:
			print("FAIL drift ",id," ",baseline.angle_to(repeat));quit(1);return
		groups[id] = count
		var signature := []
		for name in ["spine_01","spine_02","spine_03","pelvis","upperarm_l","upperarm_r","clavicle_r","thigh_l"]:
			var bone: int = r.skeleton.find_bone(name)
			if bone >= 0:
				var q: Quaternion = r.skeleton.get_bone_pose_rotation(bone)
				signature.append("%0.5f,%0.5f,%0.5f,%0.5f" % [q.x,q.y,q.z,q.w])
		var signature_hash := "|".join(signature).sha256_text()
		if fingerprints.has(signature_hash):
			print("FAIL duplicated pose ",id," ",fingerprints[signature_hash]);quit(1);return
		fingerprints[signature_hash] = id
		r.set_action_variant(0)
		r.pose("cast",.30,2,false,0.)
		var cast = r.skeleton.get_bone_pose_rotation(r.skeleton.find_bone("spine_02"))
		r.set_action_variant(2)
		r.pose("cast",.30,2,false,0.)
		var ex = r.skeleton.get_bone_pose_rotation(r.skeleton.find_bone("spine_02"))
		print(id," activated joints=",count," EX delta=",cast.angle_to(ex))
		if cast.angle_to(ex) < .025:
			print("FAIL no EX variation ",id);quit(1);return
		r.pose("idle",0.,3,false,0.)
		if not r._motion_base.is_empty():
			print("FAIL stale layer");quit(1);return
		r.free()
	print("PASS ",groups.size()," rigs")
	quit()
