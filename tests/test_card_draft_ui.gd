extends SceneTree
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var checks := 0
	var failures := 0
	for dims in [Vector2i(1920,1080),Vector2i(2400,1080),Vector2i(2520,1080)]:
		var vp := SubViewport.new()
		vp.size = dims
		root.add_child(vp)
		var ui := AoDCardDraft.new()
		vp.add_child(ui)
		var m := AoDMatch.create_new(808,AoDDefs.Mode.EXPANSION)
		var draft := AoDCardSystem.open(m,0,1)
		ui.render_draft(draft)
		await process_frame
		await process_frame
		var results := [ui.visible,ui._content.get_child_count()==4,not ui._refresh.disabled,ui.get_global_rect().size==Vector2(dims)]
		for card in ui._content.get_children():
			var rect: Rect2 = card.get_global_rect()
			results.append(Rect2(Vector2.ZERO,Vector2(dims)).encloses(rect))
			results.append(card.size.x>=320 and card.size.y>=380)
		var picked := [""]
		ui.pick_requested.connect(func(id):picked[0]=id)
		var card_node: PanelContainer = ui._content.get_child(0)
		var content := card_node.get_child(0)
		var choose: Button = content.get_child(content.get_child_count()-1)
		choose.pressed.emit()
		results.append(picked[0]==str(draft["offers"][0]["id"]))
		var ref := [false]
		ui.refresh_requested.connect(func():ref[0]=true)
		ui._refresh.pressed.emit()
		results.append(ref[0])
		draft["refreshes"]=4
		ui.render_draft(draft)
		results.append(ui._refresh.disabled)
		draft["picked"]=str(draft["offers"][0]["id"])
		ui.render_draft(draft)
		results.append(not ui.visible)
		for i in results.size():
			if results[i]: checks+=1
			else:
				failures+=1
				print("FAIL Card UI ",dims," check ",i)
		vp.queue_free()
		await process_frame
	print("Card draft UI: ",checks," aprobadas, ",failures," fallidas")
	quit(0 if failures==0 else 1)
