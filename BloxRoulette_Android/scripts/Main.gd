extends Control

var title_label: Label
var status_label: Label
var hp_label: Label
var shells_label: Label
var stats_label: Label
var message_label: RichTextLabel
var player_items_box: HBoxContainer
var shoot_self_button: Button
var shoot_dealer_button: Button
var pro_mode_button: Button
var new_game_button: Button
var item_buttons: Array[Button] = []
var table_scene: Node3D
var last_seen_turn := ""

func _ready() -> void:
	_build_ui()
	GameManager.state_changed.connect(_refresh)
	GameManager.log_message.connect(_show_message)
	GameManager.game_finished.connect(_on_game_finished)
	_refresh()

func _build_ui() -> void:
	var viewport_container := SubViewportContainer.new()
	viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport_container.stretch = true
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viewport_container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(viewport)
	table_scene = load("res://scenes/TableScene.tscn").instantiate()
	viewport.add_child(table_scene)

	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.03, 0.03, 0.24)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 14)
	root.add_theme_constant_override("margin_left", 28)
	root.add_theme_constant_override("margin_right", 28)
	root.add_theme_constant_override("margin_top", 22)
	root.add_theme_constant_override("margin_bottom", 22)
	add_child(root)

	title_label = Label.new()
	title_label.text = "B L O X   R O U L E T T E"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", Color("#d6c6b0"))
	root.add_child(title_label)

	stats_label = Label.new()
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.add_theme_font_size_override("font_size", 14)
	stats_label.add_theme_color_override("font_color", Color("#bca88f"))
	root.add_child(stats_label)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 20)
	root.add_child(status_label)

	hp_label = Label.new()
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.add_theme_font_size_override("font_size", 24)
	hp_label.add_theme_color_override("font_color", Color("#d66b61"))
	root.add_child(hp_label)

	shells_label = Label.new()
	shells_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shells_label.add_theme_color_override("font_color", Color("#c7b9a8"))
	root.add_child(shells_label)

	var divider := HSeparator.new()
	root.add_child(divider)

	var dealer_label := Label.new()
	dealer_label.text = "ДИЛЕР  •  напротив тебя"
	dealer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dealer_label.add_theme_font_size_override("font_size", 18)
	root.add_child(dealer_label)

	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("separation", 12)
	root.add_child(action_row)

	shoot_dealer_button = _make_button("Стрелять в Дилера")
	shoot_dealer_button.pressed.connect(func():
		if table_scene:
			table_scene.play_shot_effect()
		GameManager.player_shoot("dealer"))
	action_row.add_child(shoot_dealer_button)

	shoot_self_button = _make_button("Стрелять в себя")
	shoot_self_button.pressed.connect(func():
		if table_scene:
			table_scene.play_shot_effect()
		GameManager.player_shoot("player"))
	action_row.add_child(shoot_self_button)

	var items_title := Label.new()
	items_title.text = "ТВОИ ПРЕДМЕТЫ"
	items_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items_title.add_theme_color_override("font_color", Color("#c6a77d"))
	root.add_child(items_title)

	var items_scroll := HScrollContainer.new()
	items_scroll.custom_minimum_size = Vector2(0, 60)
	items_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(items_scroll)
	player_items_box = HBoxContainer.new()
	player_items_box.alignment = BoxContainer.ALIGNMENT_CENTER
	player_items_box.add_theme_constant_override("separation", 8)
	items_scroll.add_child(player_items_box)

	message_label = RichTextLabel.new()
	message_label.bbcode_enabled = true
	message_label.fit_content = true
	message_label.scroll_active = true
	message_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	message_label.add_theme_color_override("default_color", Color("#ddd0c0"))
	root.add_child(message_label)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(bottom)
	pro_mode_button = _make_button("PRO DEALER: ВЫКЛ")
	pro_mode_button.custom_minimum_size = Vector2(220, 54)
	pro_mode_button.pressed.connect(func():
		if GameManager.game_active:
			return
		GameManager.pro_mode = not GameManager.pro_mode
		_refresh())
	bottom.add_child(pro_mode_button)
	new_game_button = _make_button("Новая игра")
	new_game_button.pressed.connect(func():
		message_label.clear()
		GameManager.start_new_game())
	bottom.add_child(new_game_button)

func _make_button(text_value: String) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(190, 54)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("#f0e5d7"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#49342f")
	normal.border_color = Color("#8c6955")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color("#60463d")
	button.add_theme_stylebox_override("hover", hover)
	return button

func _refresh() -> void:
	if not is_inside_tree():
		return
	status_label.text = "РАУНД %d / 3    •    %s" % [GameManager.round_number, "ТВОЙ ХОД" if GameManager.current_turn == "player" else "ХОД ДИЛЕРА"]
	stats_label.text = "МОНЕТЫ: %d    •    ПОБЕДЫ: %d    •    СЕРИЯ: %d / %d%s" % [int(GameManager.progress.get("coins", 0)), int(GameManager.progress.get("wins", 0)), int(GameManager.progress.get("streak", 0)), int(GameManager.progress.get("best", 0)), ("    •    PRO БАНК: %d" % GameManager.pro_coins) if GameManager.pro_mode and GameManager.pro_coins > 0 else ""]
	if last_seen_turn != GameManager.current_turn:
		last_seen_turn = GameManager.current_turn
		if table_scene:
			if GameManager.current_turn == "dealer":
				table_scene.play_dealer_turn()
			elif GameManager.game_active:
				table_scene.play_player_turn()
	hp_label.text = "ТЫ  %d/%d     |     ДИЛЕР  %d/%d" % [GameManager.player_hp, GameManager.player_max_hp, GameManager.dealer_hp, GameManager.dealer_max_hp]
	var live_known := "?" if GameManager.known_current_shell == "" else ("боевой" if GameManager.known_current_shell == "live" else "холостой")
	shells_label.text = "Патронов в зарядке: %d    •    Текущий: %s" % [GameManager.shells.size(), live_known]
	if table_scene and table_scene.has_method("set_game_state"):
		table_scene.set_game_state(GameManager.current_turn, GameManager.shells.size(), GameManager.game_active)
	pro_mode_button.text = "PRO DEALER: ВКЛ" if GameManager.pro_mode else "PRO DEALER: ВЫКЛ"
	new_game_button.text = "ПОСЛЕДНИЙ ШАНС" if GameManager.last_chance_available else "НОВАЯ ИГРА"
	pro_mode_button.disabled = GameManager.game_active
	var can_act := GameManager.game_active and GameManager.current_turn == "player"
	shoot_dealer_button.disabled = not can_act
	shoot_self_button.disabled = not can_act
	for child in player_items_box.get_children():
		child.queue_free()
	for item_id in GameManager.player_items:
		var b := _make_button(ItemDatabase.get_name(item_id))
		b.custom_minimum_size = Vector2(150, 48)
		b.tooltip_text = str(ItemDatabase.ITEMS[item_id]["description"])
		b.disabled = not can_act
		b.pressed.connect(func(id: String = item_id):
			if table_scene:
				table_scene.play_item_effect()
			GameManager.player_use_item(id))
		player_items_box.add_child(b)
	if not GameManager.game_active:
		shoot_dealer_button.disabled = true
		shoot_self_button.disabled = true

func _show_message(message: String) -> void:
	if table_scene:
		if message.begins_with("Дилер стреляет"):
			table_scene.play_dealer_shot_effect()
		if message.contains("Дилер теряет"):
			table_scene.play_dealer_hit()
	if message_label:
		message_label.append_text("• " + message + "\n")

func _on_game_finished(won: bool) -> void:
	_refresh()
	if won:
		message_label.append_text("[color=#d8b46f]ПОБЕДА![/color]\n")
	else:
		message_label.append_text("[color=#c96d63]ПОРАЖЕНИЕ[/color]\n")
