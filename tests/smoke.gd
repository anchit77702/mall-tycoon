extends SceneTree
const Model = preload("res://mall_model.gd")
var checks := 0
var failures := 0

func expect(value: bool, message: String) -> void:
	checks += 1
	if value:
		print("PASS: ",message)
	else:
		failures += 1
		push_error("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var sim = game.sim
	expect(sim.day == 1 and sim.cash == Model.START_CASH,"main scene initializes new mall")
	expect(sim.tiles.size()==7,"starter lobby and two vacant units")
	expect(sim.connected_paths().size()==5,"starter lobby connected to entrance")
	var starting_cash: int = sim.cash
	game.selected = Vector2i(4,2)
	game._act(sim.lease(game.selected,"Cafe"))
	expect(sim.tiles[Vector2i(4,2)]["tenant"]=="Cafe","starter tenant can lease in main scene")
	expect(sim.cash == starting_cash-Model.LEASE_FEE,"leasing fee deducted")
	expect(game.stats.text.contains("LEASES 1/2"),"live HUD updates on lease")
	expect(game.visitors.size()>0,"procedural visitor meshes are created")
	var before: Vector3 = game.visitors[0]["node"].position
	game._animate_visitors(1.0)
	expect(game.visitors[0]["node"].position.distance_to(before)>0.001,"visitor advances along route")
	expect(not sim.path_to_unit(Vector2i(4,2)).is_empty(),"route to tenant is computed")
	expect(sim.build(Vector2i(0,8),"unit").begins_with("Built"),"construct disconnected unit")
	expect(sim.lease(Vector2i(0,8),"Books").begins_with("Connect"),"reject disconnected lease")
	expect(sim.demolish(Vector2i(5,1)).begins_with("Cannot"),"reject blocked tenant access")
	expect(sim.demolish(Model.ENTRANCE).begins_with("The entrance"),"entrance protected")
	expect(sim.build(Vector2i(4,2),"unit").begins_with("This tile"),"reject overlapping construction")
	expect(sim.build(Vector2i(-1,0),"unit").begins_with("Choose"),"reject out-of-bounds construction")
	expect(sim.demolish(Vector2i(0,8)).begins_with("Removed"),"remove empty disconnected unit")
	var demand_before: Dictionary = sim.forecast()
	for team in Model.STAFF:
		expect(sim.hire(team).contains("hired"),"hire "+str(team))
	expect(sim.forecast()["quality"] > demand_before["quality"],"service teams improve operational quality")
	expect(sim.lease(Vector2i(6,2),"Fashion").contains("now leased"),"lease second independent tenant")
	for cell in [Vector2i(4,1),Vector2i(6,1),Vector2i(4,3),Vector2i(6,3)]:
		expect(sim.build(cell,"unit").begins_with("Built"),"construct additional retail unit "+str(cell))
	for pair in [[Vector2i(4,1),"Books"],[Vector2i(6,1),"Groceries"],[Vector2i(4,3),"Electronics"],[Vector2i(6,3),"Cafe"]]:
		expect(sim.lease(pair[0],pair[1]).contains("now leased"),"lease "+pair[1])
	expect(sim.forecast()["leased"]==6,"six active leased units")
	expect(sim.forecast()["power_load"]>sim.forecast()["power_capacity"],"six stores create infrastructure pressure")
	var old_capacity: int = sim.forecast()["power_capacity"]
	expect(sim.upgrade("power").contains("upgraded"),"upgrade utilities")
	expect(sim.forecast()["power_capacity"]>old_capacity,"utility upgrade increases capacity")
	expect(sim.upgrade("parking").contains("upgraded"),"upgrade parking")
	expect(sim.forecast()["parking_capacity"] >= 150,"parking capacity supports milestone")
	var metrics: Dictionary = sim.forecast()
	print("SIX_UNIT_FORECAST=",JSON.stringify(metrics))
	expect(metrics["profit"]>0,"six-store mall can sustain profitable operation")
	expect(metrics["visitors"]>=150,"footfall milestone can be met")
	expect(sim.achieved(),"first milestone is reachable")
	var old_cash: int = sim.cash
	game._advance_day()
	expect(sim.day==2 and sim.cash==old_cash+metrics["profit"],"main-scene day advance applies income and expenses")
	expect(game.report.text.contains("Last closed day"),"HUD shows actual settled day")
	var original_live_cash: int = sim.cash
	game._save_game("res://smoke-save.tmp")
	expect(FileAccess.file_exists("res://smoke-save.tmp"),"save handler writes local file")
	sim.cash = 77
	game._load_game("res://smoke-save.tmp")
	expect(sim.cash==original_live_cash,"load handler restores exact prior cash")
	expect(not game.playing,"loaded session pauses safely")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(sim.snapshot()))
	var restored = Model.new()
	restored.reset()
	expect(restored.restore(snapshot),"JSON save payload restores successfully")
	expect(restored.cash==sim.cash and restored.day==sim.day and restored.tiles.size()==sim.tiles.size(),"restored data preserves economy and layout")
	expect(restored.forecast()["profit"]==sim.forecast()["profit"],"restored forecast matches simulation")
	var malformed: Dictionary = snapshot.duplicate(true)
	malformed["tiles"].append({"x":0,"z":-5,"kind":"unit"})
	expect(not restored.restore(malformed),"out-of-bounds saved data rejected")
	var cash_pre: int = restored.cash
	restored.cash = 0
	expect(restored.build(Vector2i(2,2),"unit").begins_with("Not enough"),"insufficient funds stops construction")
	restored.cash = cash_pre
	expect(restored.end_lease(Vector2i(4,2)).contains("ended"),"end lease without inventory management")
	expect(restored.forecast()["leased"]==5,"vacancy affects active leases")
	game._rebuild()
	await process_frame
	var low := Vector2(100000,100000)
	var high := Vector2(-100000,-100000)
	for z in range(Model.HEIGHT):
		for x in range(Model.WIDTH):
			var pixel: Vector2 = game.cam.unproject_position(game.world_pos(Vector2i(x,z)))
			low = low.min(pixel)
			high = high.max(pixel)
	print("BOARD_PROJECTION=",low," -> ",high," viewport=",game.get_viewport().get_visible_rect().size)
	expect(low.x>235 and high.x<980 and low.y>102 and high.y<743,"default camera centers all construction tiles between HUD panels")
	var panel_right: Control = game.pause_button.get_parent().get_parent().get_parent()
	print("RIGHT_HUD=",panel_right.get_global_rect()," time row=",game.pause_button.get_global_rect())
	expect(game.pause_button.get_global_rect().end.y<742,"time controls fit above bottom hint panel")
	var cursor := InputEventMouseButton.new()
	cursor.button_index = MOUSE_BUTTON_RIGHT
	cursor.pressed = true
	cursor.position = game.cam.unproject_position(game.world_pos(Vector2i(4,2)))
	game._unhandled_input(cursor)
	expect(game.selected==Vector2i(4,2),"camera mouse ray selects correct tile")
	print("MALL_TYCOON_SMOKE checks=",checks," failures=",failures)
	game.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
