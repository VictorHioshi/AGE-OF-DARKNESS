extends SceneTree
## Integration regression for the eight authored Lunar Lights wardrobes.
## Checks explicit conditions (no assert side effects), shared mesh identity,
## two surfaces per bone maximum, stable bone attachment and rank evolution.

var passed := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func _check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failures.append(message)

func counts(rig: AoDHeroRig) -> Array:
	var total := 0
	var surfaces := 0
	var triangles := 0
	var sample_mesh: Mesh = null
	for n in rig.skeleton.get_children():
		if n is BoneAttachment3D and str(n.name).begins_with("LunarWardrobe_"):
			total += 1
			_check(rig.skeleton.find_bone(n.bone_name)>=0,rig.identity+" invalid bone")
			_check(n.get_child_count()==1,rig.identity+" duplicate mesh in attachment")
			if n.get_child_count()!=1 or not n.get_child(0) is MeshInstance3D:
				continue
			var m: Mesh=(n.get_child(0) as MeshInstance3D).mesh
			if m == null:
				failures.append(rig.identity+" missing wardrobe mesh")
				continue
			if sample_mesh==null:
				sample_mesh=m
			_check(m.get_surface_count()<=2,rig.identity+" more than two surfaces per joint")
			for s in m.get_surface_count():
				surfaces+=1
				triangles+=int(m.surface_get_array_len(s)/3)
	return [total,surfaces,triangles,sample_mesh]

func run() -> void:
	for id in AoDLunarWardrobe.IDS:
		var a := AoDHeroRig.new()
		root.add_child(a)
		a.setup(id,1,false)
		var applied := AoDLunarWardrobe.apply(a)
		_check(applied,id+" wardrobe did not apply")
		var c := counts(a)
		AoDLunarWardrobe.apply(a)
		_check(counts(a)==c,id+" non-idempotent wardrobe apply")
		var b := AoDHeroRig.new()
		root.add_child(b)
		b.setup(id,1,false)
		AoDLunarWardrobe.apply(b)
		var c2:=counts(b)
		_check(c[0]>3 and c[1]>3 and c[2]>400,id+" no distinct wardrobe geometry")
		_check(c[2]<9500,id+" wardrobe exceeds geometry budget")
		for side in ["foot_l","foot_r"]:
			_check(a.skeleton.has_node("LunarWardrobe_"+side),id+" replacement foot is not articulated")
		for mi in a.model.find_children("*","MeshInstance3D",true,false):
			if mi.name in ["Ranger_Feet","Warden_Feet","Traveller_Feet","Armor_EngravedCuirass"]:
				_check(not mi.visible,id+" borrowed armor overlaps new tailoring")
		_check(c[3]!=null and c[3]==c2[3],id+" uncached mesh instances")
		var e:=AoDHeroRig.new()
		root.add_child(e)
		e.setup(id,3,false)
		AoDLunarWardrobe.apply(e)
		var c3:=counts(e)
		_check(c3[2]>c[2],id+" no 3-star geometry evolution")
		_check(c3[2]<10000,id+" evolved wardrobe exceeds geometry budget")
		for clip in ["idle","walk","attack","cast","hurt","awaken","death"]:
			e.pose(clip,.2,.65,true,0)
			e.skeleton.force_update_all_bone_transforms()
			await process_frame
			for n in e.skeleton.get_children():
				if n is BoneAttachment3D and str(n.name).begins_with("LunarWardrobe_"):
					_check(n.transform.is_finite(),id+" nonfinite attachment "+clip)
					var index:=e.skeleton.find_bone(n.bone_name)
					if index>=0:
						_check(n.transform.origin.distance_to(e.skeleton.get_bone_global_pose(index).origin)<.005,id+" detached bone "+clip)
		print(id, " joints=",c[0]," surfaces=",c[1]," tris=",c[2]," evolution tris=",c3[2])
		a.queue_free()
		b.queue_free()
		e.queue_free()
		await process_frame
	print("Lunar wardrobe: ",passed," passed, ",failures.size()," failed.")
	for f in failures:
		print("FAIL ",f)
	quit(1 if not failures.is_empty() else 0)
