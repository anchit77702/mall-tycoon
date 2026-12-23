extends Node3D

const Model = preload("res://mall_model.gd")
const TILE := 1.55
const SAVE_PATH := "user://mall_tycoon_prototype_v01.json"
const NIGHT := Color("#111d2b")
const TEXT := Color("#e3edf2")
const MINT := Color("#7de6bf")
const ORANGE := Color("#ffc280")
const RED := Color("#f18e87")

var sim = Model.new()
var cam: Camera3D
var tile_root: Node3D
var visitor_root: Node3D
var selector: MeshInstance3D
var selected := Vector2i(-1,-1)
var mode := "inspect"
var playing := false
var speed := 1.0
var elapsed := 0.0
var orbit := 0.78
var camera_size := 24.0
var camera_target := Vector3.ZERO
var visitor_phase := 0.0
var visitors: Array[Dictionary] = []
var materials: Dictionary = {}
var stats: Label
var report: Label
var tile_info: Label
var feedback: Label
var goal: Label
var services_info: Label
var tenant_choice: OptionButton
var team_choice: OptionButton
var speed_choice: OptionButton
var pause_button: Button
var mode_buttons: Dictionary = {}

func _ready() -> void:
	sim.reset()
	_create_environment()
	_create_hud()
	_rebuild()
	_set_feedback("Welcome! Lease a starter unit, build a corridor and add a new shop.")
	set_process(true)

func _create_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#182837")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b5cfe2")
	env.ambient_light_energy = 0.82
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-56,-32,0)
	light.light_energy = 1.2
	light.shadow_enabled = true
	add_child(light)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	cam.current = true
	_update_camera()
	_box(self,Vector3(0,-0.27,0),Vector3(21.0,0.44,17.5),Color("#294354"))
	tile_root = Node3D.new()
	add_child(tile_root)
	visitor_root = Node3D.new()
	add_child(visitor_root)
	selector = MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(TILE*0.98,0.035,TILE*0.98)
	selector.mesh = plate
	var highlight := StandardMaterial3D.new()
	highlight.albedo_color = Color(0.34,1.0,0.75,0.47)
	highlight.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	highlight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	selector.material_override = highlight
	add_child(selector)
	selector.visible = false

func _update_camera() -> void:
	cam.size = camera_size
	cam.position = camera_target + Vector3(cos(orbit)*18.5,21.0,sin(orbit)*18.5)
	cam.look_at(camera_target)

func world_pos(cell: Vector2i) -> Vector3:
	return Vector3((cell.x-float(Model.WIDTH-1)/2.0)*TILE,0,(cell.y-float(Model.HEIGHT-1)/2.0)*TILE)

func _mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.83
		materials[key] = material
	return materials[key]

func _box(parent: Node, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = _mat(color)
	node.position = pos
	parent.add_child(node)
	return node

func _sign(parent: Node, pos: Vector3, words: String, color: Color, pixels: int = 36) -> void:
	var sign := Label3D.new()
	sign.text = words
	sign.font_size = pixels
	sign.pixel_size = 0.01
	sign.modulate = color
	sign.outline_size = 6
	sign.outline_modulate = Color("#14212d")
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = pos
	parent.add_child(sign)

func _remove_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _rebuild() -> void:
	_remove_children(tile_root)
	var paths: Dictionary = sim.connected_paths()
	for z in range(Model.HEIGHT):
		for x in range(Model.WIDTH):
			var cell := Vector2i(x,z)
			var p := world_pos(cell)
			var tile: Dictionary = sim.tiles.get(cell,{})
			var kind: String = tile.get("kind","")
			if kind == "":
				_box(tile_root,p-Vector3(0,0.07,0),Vector3(TILE-0.045,0.1,TILE-0.045),Color("#324c5e") if (x+z)%2 == 0 else Color("#2d4658"))
			elif kind == "corridor":
				var shade := Color("#bcc9cb") if paths.has(cell) else Color("#a46c67")
				_box(tile_root,p,Vector3(TILE-0.035,0.14,TILE-0.035),shade)
				_box(tile_root,p+Vector3(0,0.08,0),Vector3(0.09,0.015,TILE-0.13),Color("#e8e3c9"))
			else:
				_draw_unit(cell,tile,paths)
	_draw_infrastructure()
	var entry := world_pos(Model.ENTRANCE)
	_box(tile_root,entry+Vector3(0,0.43,-0.64),Vector3(1.4,0.84,0.14),Color("#4a9d87"))
	_sign(tile_root,entry+Vector3(0,1.35,-0.63),"ENTRANCE",Color("#e1fff0"),38)
	_update_selector()
	_rebuild_visitors()
	_refresh_hud()

func _draw_infrastructure() -> void:
	# Separate forecourt: each parking level has a corresponding visible slot.
	_box(tile_root,Vector3(0,-0.02,-7.5),Vector3(15.3,0.10,1.65),Color("#435767"))
	for i in range(8):
		var x := -6.7 + float(i)*0.68 if i < 4 else 4.5 + float(i-4)*0.68
		var center := Vector3(x,0.04,-7.5)
		_box(tile_root,center,Vector3(0.62,0.025,1.12),Color("#8797a1") if i < sim.parking else Color("#374955"))
		_box(tile_root,center+Vector3(0,0.02,0.55),Vector3(0.60,0.02,0.045),Color("#d6d9c9"))
		if i < sim.parking:
			_box(tile_root,center+Vector3(0,0.14,0),Vector3(0.42,0.23,0.76),Color("#8ac0d3") if i%2==0 else Color("#c4a07d"))
			_box(tile_root,center+Vector3(0,0.31,0.02),Vector3(0.32,0.16,0.39),Color("#304d66"))
	_sign(tile_root,Vector3(-5.6,0.9,-7.5),"PARKING L"+str(sim.parking),Color("#e9f6fc"),29)
	# Utility cabinets and ornamental landscaping are original procedural meshes.
	for i in range(sim.power):
		var p := Vector3(9.05,0.45,-5.6+float(i)*0.65)
		_box(tile_root,p,Vector3(0.72,0.93,0.55),Color("#446d72"))
		_box(tile_root,p+Vector3(0,0.12,0.285),Vector3(0.30,0.28,0.025),Color("#f8d39b"))
	_sign(tile_root,Vector3(9.05,1.35,-5.6),"POWER L"+str(sim.power),Color("#e9f6fc"),26)
	for x in [-9.0,9.0]:
		for z in [2.2,4.2,6.4]:
			_box(tile_root,Vector3(x,0.13,z),Vector3(0.76,0.3,0.72),Color("#647660"))
			_box(tile_root,Vector3(x,0.63,z),Vector3(0.30,0.7,0.30),Color("#4f805c"))

func _draw_unit(cell: Vector2i, tile: Dictionary, paths: Dictionary) -> void:
	var p := world_pos(cell)
	var tenant: String = tile.get("tenant","")
	var shade: Color = Model.TENANTS[tenant]["color"] if tenant != "" else Color("#7791a0")
	if not sim.accessible(cell,paths):
		shade = Color("#b66c68")
	_box(tile_root,p+Vector3(0,0.01,0),Vector3(TILE-0.06,0.18,TILE-0.06),shade.lightened(0.45))
	# Modular cutaway cells, with a doorway toward a connected corridor when possible.
	var door := Vector2i(0,1)
	for n in sim.neighbors(cell):
		if paths.has(n):
			door = n-cell
			break
	for direction in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		var dim := Vector3(TILE-0.15,0.72,0.13) if direction.y != 0 else Vector3(0.13,0.72,TILE-0.15)
		var wpos: Vector3 = p+Vector3(float(direction.x)*0.68,0.46,float(direction.y)*0.68)
		if direction == door:
			if tenant != "":
				_box(tile_root,wpos+Vector3(0,0.52,0),Vector3(dim.x,0.13,dim.z),shade.darkened(0.15))
			continue
		_box(tile_root,wpos,dim,shade.darkened(0.06))
	if tenant != "":
		# Tenant-owned displays, entirely decorative; player doesn't price individual products.
		_box(tile_root,p+Vector3(-0.30,0.28,0.15),Vector3(0.32,0.4,0.47),Color("#e7e3d8"))
		_box(tile_root,p+Vector3(0.30,0.28,-0.12),Vector3(0.33,0.4,0.48),shade.darkened(0.18))
		_box(tile_root,p+Vector3(-0.30,0.53,0.15),Vector3(0.23,0.12,0.31),shade.lightened(0.15))
		_sign(tile_root,p+Vector3(0,1.18,0),tenant,Color.WHITE,36)
	else:
		_sign(tile_root,p+Vector3(0,0.83,0),"VACANT" if sim.accessible(cell,paths) else "NO ACCESS",Color("#eeeeed"),30)

func _rebuild_visitors() -> void:
	_remove_children(visitor_root)
	visitors.clear()
	var metrics: Dictionary = sim.forecast()
	var destinations: Array = metrics["active"]
	if destinations.is_empty():
		return
	var paths: Dictionary = sim.connected_paths()
	var population: int = mini(36,maxi(3,ceili(float(metrics["visitors"])/5.0)))
	var palette := [Color("#ffaa85"),Color("#73d6df"),Color("#f5db8d"),Color("#a9bf91"),Color("#bea4e9")]
	for i in range(population):
		var route: Array[Vector2i] = sim.path_to_unit(destinations[i % destinations.size()],paths)
		if route.is_empty():
			continue
		var points: Array[Vector3] = []
		for cell in route:
			var offset := Vector3(((i%3)-1)*0.24,0.23,(((i+1)%3)-1)*0.24)
			points.append(world_pos(cell)+offset)
		var unit_pos: Vector3 = world_pos(destinations[i % destinations.size()])+Vector3(0,0.23,0)
		points.append(unit_pos)
		var back: Array[Vector3] = points.duplicate()
		back.reverse()
		for j in range(1,back.size()):
			points.append(back[j])
		var person := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.115
		capsule.height = 0.43
		person.mesh = capsule
		person.material_override = _mat(palette[i % palette.size()])
		visitor_root.add_child(person)
		person.position = points[0]
		visitors.append({"node":person,"points":points,"phase":float(i)*1.79,"speed":0.48+float(i%5)*0.07})

func _animate_visitors(delta: float) -> void:
	visitor_phase += delta
	for person in visitors:
		var points: Array = person["points"]
		if points.size() < 2:
			continue
		var progress: float = fposmod(visitor_phase*float(person["speed"])+float(person["phase"]),float(points.size()-1))
		var index := floori(progress)
		var pos: Vector3 = points[index].lerp(points[index+1],progress-float(index))
		pos.y += absf(sin(visitor_phase*9.0+float(person["phase"])))*0.029
		person["node"].position = pos

func _process(delta: float) -> void:
	_animate_visitors(delta if playing else delta*0.32)
	if playing:
		elapsed += delta * speed
		if elapsed >= 20.0:
			elapsed -= 20.0
			_advance_day()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_size = clampf(camera_size-1.0,12.0,32.0)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_size = clampf(camera_size+1.0,12.0,32.0)
			_update_camera()
		elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			var origin := cam.project_ray_origin(event.position)
			var direction := cam.project_ray_normal(event.position)
			var hit: Variant = Plane(Vector3.UP,0.0).intersects_ray(origin,direction)
			if hit != null:
				var point: Vector3 = hit
				var cell := Vector2i(roundi(point.x/TILE+float(Model.WIDTH-1)/2.0),roundi(point.z/TILE+float(Model.HEIGHT-1)/2.0))
				if sim.inside(cell):
					selected = cell
					if event.button_index == MOUSE_BUTTON_LEFT:
						match mode:
							"corridor": _act(sim.build(cell,"corridor"))
							"unit": _act(sim.build(cell,"unit"))
							"demolish": _act(sim.demolish(cell))
							_: _refresh_hud()
					else:
						_refresh_hud()
					_update_selector()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: _set_mode("inspect")
			KEY_C: _set_mode("corridor")
			KEY_U: _set_mode("unit")
			KEY_X: _set_mode("demolish")
			KEY_SPACE: _toggle_play()
			KEY_N: _advance_day()
			KEY_Q: orbit -= 0.35; _update_camera()
			KEY_E: orbit += 0.35; _update_camera()
			KEY_W: camera_target.z -= 0.7; _update_camera()
			KEY_S: camera_target.z += 0.7; _update_camera()
			KEY_A: camera_target.x -= 0.7; _update_camera()
			KEY_D: camera_target.x += 0.7; _update_camera()

func _update_selector() -> void:
	selector.visible = sim.inside(selected)
	if selector.visible:
		selector.position = world_pos(selected)+Vector3(0,0.14,0)

func _act(message: String) -> void:
	_set_feedback(message)
	_rebuild()

func _advance_day() -> void:
	var daily: Dictionary = sim.advance_day()
	_set_feedback("Day %s closed: %s net operating income." % [str(daily["day"]),_money(daily["profit"])])
	_rebuild()
	if sim.achieved():
		_set_feedback("Milestone reached! Six leased units, 150 visitors/day and positive operating income.")

func _money(value: int) -> String:
	return ("-$" if value < 0 else "$") + str(absi(value))

func _save_game(path: String = SAVE_PATH) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null:
		_set_feedback("Could not write the save file.")
		return
	file.store_string(JSON.stringify(sim.snapshot(),"  "))
	file.close()
	_set_feedback("Saved this mall locally.")

func _load_game(path: String = SAVE_PATH) -> void:
	if not FileAccess.file_exists(path):
		_set_feedback("No local save yet.")
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not sim.restore(data):
		_set_feedback("Save data is invalid; current mall kept.")
		return
	playing = false
	elapsed = 0.0
	selected = Vector2i(-1,-1)
	_set_feedback("Loaded the saved mall.")
	_rebuild()

func _reset_game() -> void:
	# Reset the live session only, not the on-disk saved mall.
	var dialog := ConfirmationDialog.new()
	dialog.title = "Start a new mall?"
	dialog.dialog_text = "Reset the current live mall? Your saved file will remain unchanged."
	add_child(dialog)
	dialog.confirmed.connect(func():
		sim.reset()
		playing = false
		elapsed = 0.0
		selected = Vector2i(-1,-1)
		_set_mode("inspect")
		_set_feedback("Started a new mall. Your saved file is unchanged.")
		_rebuild()
		dialog.queue_free()
	)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func _panel(color: Color, border: Color = Color("#405966")) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(9)
	box.content_margin_left = 13
	box.content_margin_right = 13
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box

func _label(text: String, size: int = 14, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 31
	button.add_theme_font_size_override("font_size",14)
	button.add_theme_stylebox_override("normal",_panel(Color("#284052"),Color("#507080")))
	button.add_theme_stylebox_override("hover",_panel(Color("#345e70"),Color("#72b6b6")))
	button.add_theme_stylebox_override("pressed",_panel(Color("#28695c"),MINT))
	button.add_theme_stylebox_override("focus",_panel(Color("#345d66"),MINT))
	button.add_theme_color_override("font_color",TEXT)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _section(parent: Control, title: String) -> void:
	parent.add_child(_label(title,14,MINT))

func _make_panel(parent: Control, left: float, top: float, right: float, bottom: float, offsets: Vector4) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_panel(Color(0.055,0.10,0.15,0.94),Color("#557487")))
	parent.add_child(panel)
	panel.anchor_left = left
	panel.anchor_top = top
	panel.anchor_right = right
	panel.anchor_bottom = bottom
	panel.offset_left = offsets.x
	panel.offset_top = offsets.y
	panel.offset_right = offsets.z
	panel.offset_bottom = offsets.w
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",6)
	panel.add_child(column)
	return column

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := _make_panel(ui,0,0,1,0,Vector4(12,12,-12,102))
	var row := HBoxContainer.new()
	top.add_child(row)
	var title := _label("MALL TYCOON",24,MINT)
	title.custom_minimum_size.x = 260
	row.add_child(title)
	row.add_child(_label("OWNER'S OFFICE  /  PROTOTYPE V0.1",15,Color("#9cb6c9")))
	stats = _label("",18,TEXT)
	top.add_child(stats)

	var left := _make_panel(ui,0,0,0,1,Vector4(12,114,235,-67))
	_section(left,"OPERATING REPORT")
	report = _label("",14)
	left.add_child(report)
	left.add_child(HSeparator.new())
	_section(left,"SERVICE TEAMS")
	services_info = _label("",14)
	left.add_child(services_info)
	left.add_child(HSeparator.new())
	_section(left,"FIRST MILESTONE")
	goal = _label("",14,MINT)
	left.add_child(goal)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(spacer)
	_button(left,"Save mall",_save_game)
	_button(left,"Load mall",_load_game)
	_button(left,"New mall",_reset_game)

	var right := _make_panel(ui,1,0,1,1,Vector4(-300,114,-12,-67))
	_section(right,"CONSTRUCTION")
	mode_buttons["inspect"] = _button(right,"Inspect / select [Esc]",func(): _set_mode("inspect"))
	mode_buttons["corridor"] = _button(right,"Corridor  $130 [C]",func(): _set_mode("corridor"))
	mode_buttons["unit"] = _button(right,"Retail unit  $1200 [U]",func(): _set_mode("unit"))
	mode_buttons["demolish"] = _button(right,"Demolish  $50 [X]",func(): _set_mode("demolish"))
	tile_info = _label("",13,ORANGE)
	right.add_child(tile_info)
	_section(right,"TENANT LEASING")
	tenant_choice = OptionButton.new()
	tenant_choice.custom_minimum_size.y = 31
	for tenant in Model.TENANTS:
		tenant_choice.add_item("%s / $%d day" % [tenant,Model.TENANTS[tenant]["rent"]])
		tenant_choice.set_item_metadata(tenant_choice.item_count-1,tenant)
	right.add_child(tenant_choice)
	var lease_row := HBoxContainer.new()
	right.add_child(lease_row)
	_button(lease_row,"Lease $120",func(): _act(sim.lease(selected,str(tenant_choice.get_selected_metadata()))))
	_button(lease_row,"End lease",func(): _act(sim.end_lease(selected)))
	_section(right,"INFRASTRUCTURE")
	_button(right,"Expand parking",func(): _act(sim.upgrade("parking")))
	_button(right,"Add utility capacity",func(): _act(sim.upgrade("power")))
	_section(right,"SHARED SERVICES")
	team_choice = OptionButton.new()
	team_choice.custom_minimum_size.y = 31
	for team in Model.STAFF:
		team_choice.add_item("%s / $%d" % [team,Model.STAFF[team]["hire"]])
		team_choice.set_item_metadata(team_choice.item_count-1,team)
	right.add_child(team_choice)
	var crew_row := HBoxContainer.new()
	right.add_child(crew_row)
	_button(crew_row,"Hire team",func(): _act(sim.hire(str(team_choice.get_selected_metadata()))))
	_button(crew_row,"Dismiss",func(): _act(sim.dismiss(str(team_choice.get_selected_metadata()))))
	var time_row := HBoxContainer.new()
	right.add_child(time_row)
	pause_button = _button(time_row,"Play",_toggle_play)
	_button(time_row,"Next day [N]",_advance_day)
	speed_choice = OptionButton.new()
	for i in [1,2,5]:
		speed_choice.add_item(str(i)+"x")
		speed_choice.set_item_metadata(speed_choice.item_count-1,i)
	speed_choice.item_selected.connect(func(index): speed = float(speed_choice.get_item_metadata(index)))
	time_row.add_child(speed_choice)

	var bottom := _make_panel(ui,0,1,1,1,Vector4(12,-57,-12,-12))
	feedback = _label("",13,TEXT)
	bottom.add_child(feedback)
	_set_mode("inspect")

func _toggle_play() -> void:
	playing = not playing
	_refresh_hud()

func _set_feedback(text: String) -> void:
	if is_instance_valid(feedback):
		feedback.text = text

func _set_mode(next: String) -> void:
	mode = next
	for kind in mode_buttons:
		var normal := _panel(Color("#28695c"),MINT) if kind == mode else _panel(Color("#284052"),Color("#507080"))
		mode_buttons[kind].add_theme_stylebox_override("normal",normal)
	_set_feedback("Mode: %s. Left click a tile; right-click selects without building. Q/E rotate, WASD pan, wheel zoom." % mode)
	_refresh_hud()

func _refresh_hud() -> void:
	if not is_instance_valid(stats):
		return
	var metrics: Dictionary = sim.forecast()
	stats.text = "Day %d     CASH %s     LEASES %d/%d     REPUTATION %.0f%%     VISITORS %d/day" % [sim.day,_money(sim.cash),metrics["leased"],metrics["units"],sim.reputation,metrics["visitors"]]
	report.text = "Forecast daily rent\n%s\n\nOperating costs\n%s\n\nNet operating income\n%s\n\nService quality: %.0f%%\nPower: %d / %d\nParking: %d shoppers/day\nNext parking: %s\nNext power: %s" % [_money(metrics["rent"]),_money(metrics["expenses"]),_money(metrics["profit"]),metrics["quality"]*100.0,metrics["power_load"],metrics["power_capacity"],metrics["parking_capacity"],_money(Model.PARKING_COST*sim.parking),_money(Model.POWER_COST*sim.power)]
	if not sim.last_report.is_empty():
		report.text += "\n\nLast closed day: " + str(sim.last_report.get("day",0)) + "\nNet: " + _money(int(sim.last_report.get("profit",0)))
	services_info.text = ""
	for team in Model.STAFF:
		services_info.text += "%s: %d\n" % [team,sim.services[team]]
	services_info.text += "\nTenants set their own prices, stock and sales."
	goal.text = "%d / 6 leased units\n%d / 150 daily shoppers\n%s operating income" % [metrics["leased"],metrics["visitors"],"Positive" if metrics["profit"]>0 else "Negative"]
	if sim.achieved():
		goal.text += "\nMILESTONE COMPLETE!"
	if sim.inside(selected):
		var tile: Dictionary = sim.tiles.get(selected,{})
		tile_info.text = "Tile %d,%d: %s" % [selected.x,selected.y,tile.get("kind","empty")]
		if tile.get("kind","")=="unit":
			tile_info.text += "\n"+str(tile.get("tenant","") if tile.get("tenant","")!="" else "Vacant")+" / "+("accessible" if sim.accessible(selected) else "needs corridor")
	else:
		tile_info.text = "Click a grid tile to inspect."
	pause_button.text = "Pause" if playing else "Play"
