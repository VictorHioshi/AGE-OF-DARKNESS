extends RefCounted
var suite_name := "Esqueletos y animaciones de los 12 héroes"
func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var messages: Array = []
	for id in AoDHeroData.HEROES:
		var rig := AoDHeroRig.new()
		rig.setup(id,1,false)
		var checks := [rig.skeleton != null, rig.player != null, rig.skeleton.get_bone_count() >= 65, rig.hair >= 0, rig.cape >= 0]
		for clip in ["idle","walk","attack","cast","awaken","hurt","death"]:
			checks.append(rig.player.has_animation(clip))
			if rig.player.has_animation(clip):
				checks.append(rig.player.get_animation(clip).get_track_count() > 20)
		var arm := rig.skeleton.find_bone("upperarm_r")
		var leg := rig.skeleton.find_bone("thigh_l")
		if arm >= 0 and leg >= 0:
			rig.pose("idle",0.,0.,false,0.)
			var before := rig.skeleton.get_bone_pose_rotation(arm)
			rig.pose("attack",.19,.19,false,0.)
			checks.append(not before.is_equal_approx(rig.skeleton.get_bone_pose_rotation(arm)))
			rig.pose("walk",0.,.21,true,0.)
			var before_leg := rig.skeleton.get_bone_pose_rotation(leg)
			rig.pose("walk",0.,.45,true,0.)
			checks.append(not before_leg.is_equal_approx(rig.skeleton.get_bone_pose_rotation(leg)))
		else:
			checks.append(false)
		for i in checks.size():
			if checks[i]:
				passed += 1
			else:
				failed += 1
				messages.append("%s: comprobación %d fallida" % [id,i])
		rig.free()
	return {"passed": passed, "failed": failed, "messages": messages}
