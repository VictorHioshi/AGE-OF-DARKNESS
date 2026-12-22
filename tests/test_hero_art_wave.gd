extends SceneTree
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var ids:=AoDHeroArtProfiles.PROFILES.keys()
	var motions:Dictionary={}
	var motifs:Dictionary={}
	var fx:=AoDVFX.new()
	root.add_child(fx)
	for id in ids:
		var kit:=AoDSkillKit.kit(id)
		if kit["ex"]["name"]!=AoDHeroArtProfiles.ex_name(id) or motifs.has(AoDHeroArtProfiles.motif(id)):
			print("FAIL motif ",id);quit(1);return
		motifs[AoDHeroArtProfiles.motif(id)]=true
		var r:=AoDHeroRig.new()
		root.add_child(r)
		r.setup(id,3,false)
		r.set_action_variant(2)
		r.pose("cast",.35,1.,false,0.)
		var signature: Array=[]
		for bone in ["spine_02","spine_03","clavicle_r","lowerarm_r"]:
			signature.append(r.skeleton.get_bone_pose_rotation(r.skeleton.find_bone(bone)))
		var signature_hash:=str(signature).sha256_text()
		if motions.has(signature_hash):
			print("FAIL identical cast ",id);quit(1);return
		motions[signature_hash]=true
		var shape:=AoDHeroArtProfiles.motif(id)
		var faction:=AoDHeroData.faction_of(id)
		var tint:=Color(AoDHeroData.faction_data(faction)["color"])
		if not AoDHeroExFX.play(fx,id,Vector3.ZERO,Vector3.RIGHT,tint):
			print("FAIL EX ",id);quit(1);return
		if fx.get_child_count()<3 or fx.get_child_count()>84:
			print("FAIL FX budget ",id);quit(1);return
		for j in 10:
			await create_timer(.20).timeout
			if fx.get_child_count()==0: break
		if fx.get_child_count()!=0:
			print("FAIL EX leaked nodes ",id,": ",shape);quit(1);return
		r.free()
	print("PASS: 16 nombres EX, 16 motivos, 16 firmas de huesos, VFX liberados")
	fx.free()
	quit()
