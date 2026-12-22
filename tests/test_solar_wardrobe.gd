extends SceneTree
## Verifies the real shared GLB skeletons and attached wardrobe geometry.
const IDs=["solkar","rahel","ignara","helior","valkyr","aurek","suryan","pyraxis"]
var failed:=0
var checked:=0
func check(value:bool,msg:String)->void:
	checked+=1
	if not value:
		failed+=1
		print("FAIL: ",msg)
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var signatures:={}
	for id in IDs:
		var ranks:Array=[]
		for stars in [1,2,3]:
			var rig:=AoDHeroRig.new()
			root.add_child(rig)
			rig.setup(id,stars,false)
			AoDSolarWardrobe.apply(rig)
			await process_frame
			var parts:=rig.skeleton.find_children("FittedHeraldry","MeshInstance3D",true,false)
			for side in ["foot_l","foot_r","calf_l","calf_r"]:
				check(rig.skeleton.has_node("SolarBoot_"+side),id+" missing articulated footwear")
			for mi in rig.model.find_children("*","MeshInstance3D",true,false):
				if mi.name in ["Ranger_Feet","Warden_Feet","Traveller_Feet"]:check(not mi.visible,id+" original feet overlap")
			var count:=0
			var signature:=""
			var before:={}
			for part in parts:
				var bind:=part.get_parent() as BoneAttachment3D
				check(bind!=null and bind.bone_idx>=0 and part.mesh!=null,id+" valid joint")
				var array: Array=part.mesh.surface_get_arrays(0)
				count+=array[Mesh.ARRAY_VERTEX].size()
				signature+=str(bind.name)+":"+str(hash(array[Mesh.ARRAY_VERTEX]))+";"
				var rest:Transform3D=rig.skeleton.get_bone_global_rest(bind.bone_idx)
				check((part.transform*rest).origin.length()<.001,id+" joint-local rest alignment")
				before[part]=part.global_transform
			check(parts.size()>=3 and parts.size()<=12 and count>100 and count<20000,id+" bounded distinct geometry")
			ranks.append(count)
			if stars==1: signatures[signature]=true
			rig.pose("attack",.23,.25,false,0.)
			await process_frame
			var changed:=0
			for part in parts:
				if not part.global_transform.is_equal_approx(before[part]): changed+=1
			check(changed>=2,id+" attached parts follow attack joints")
			AoDSolarWardrobe.apply(rig)
			check(rig.skeleton.find_children("FittedHeraldry","MeshInstance3D",true,false).size()==parts.size(),id+" apply idempotent")
			rig.queue_free()
			await process_frame
		check(ranks[0]<ranks[1] and ranks[1]<ranks[2],id+" star evolution adds actual geometry")
		print(id, " vertices by star ",ranks)
	check(signatures.size()==8,"every hero has distinct geometry")
	var iori:=AoDHeroRig.new()
	root.add_child(iori)
	iori.setup("iori",1,false)
	var aurek:=AoDHeroRig.new()
	root.add_child(aurek)
	aurek.setup("aurek",1,false)
	AoDSolarWardrobe.apply(aurek)
	var original:MeshInstance3D=iori.model.find_children("Weapon_tower_shield*","MeshInstance3D",true,false)[0]
	var fitted:MeshInstance3D=aurek.model.find_children("Weapon_tower_shield*","MeshInstance3D",true,false)[0]
	check(fitted.mesh!=original.mesh and fitted.mesh.get_aabb().size.is_equal_approx(original.mesh.get_aabb().size*.70),"Aurek shield proportion changed without touching template")
	for i in fitted.mesh.get_surface_count():
		var a:=fitted.mesh.surface_get_arrays(i)
		var b:=original.mesh.surface_get_arrays(i)
		check(a[Mesh.ARRAY_BONES]==b[Mesh.ARRAY_BONES] and a[Mesh.ARRAY_WEIGHTS]==b[Mesh.ARRAY_WEIGHTS],"Shield skinning preserved")
	iori.queue_free()
	aurek.queue_free()
	await process_frame
	print("Solar wardrobe: ",checked-failed,"/",checked," checks")
	quit(1 if failed else 0)
