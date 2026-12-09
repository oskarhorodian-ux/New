extends Control

const CosmeticDB = preload("res://scripts/Cosmetics.gd")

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
var surrender_button: Button
var shop_button: Button
var sound_button: Button
var rules_button: Button
var rules_panel: PanelContainer
var shop_panel: PanelContainer
var shop_items_box: VBoxContainer
var shop_category := "gun"
var item_buttons: Array[Button] = []
var table_scene: Node3D
var last_seen_turn := ""
var last_seen_round := 0

func _ready() -> void:
	_build_ui()
	GameManager.state_changed.connect(_refresh)
	GameManager.log_message.connect(_show_message)
	GameManager.game_finished.connect(_on_game_finished)
	_refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if rules_panel and rules_panel.visible:
			rules_panel.visible = false
			get_viewport().set_input_as_handled()
		elif shop_panel and shop_panel.visible:
			shop_panel.visible = false
			get_viewport().set_input_as_handled()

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
	root.offset_left = 28
	root.offset_right = -28
	root.offset_top = 22
	root.offset_bottom = -22
	root.add_theme_constant_override("separation", 14)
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
	shells_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shells_label.add_theme_font_size_override("font_size", 13)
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
	surrender_button = _make_button("СДАТЬСЯ")
	surrender_button.custom_minimum_size = Vector2(150, 54)
	surrender_button.visible = false
	surrender_button.pressed.connect(func(): GameManager.surrender_last_chance())
	bottom.add_child(surrender_button)
	shop_button = _make_button("МАГАЗИН")
	shop_button.pressed.connect(_toggle_shop)
	bottom.add_child(shop_button)
	sound_button = _make_button("ЗВУК: ВКЛ")
	sound_button.custom_minimum_size = Vector2(150, 54)
	sound_button.pressed.connect(_toggle_sound)
	bottom.add_child(sound_button)
	rules_button = _make_button("ПРАВИЛА")
	rules_button.custom_minimum_size = Vector2(145, 54)
	rules_button.pressed.connect(_toggle_rules)
	bottom.add_child(rules_button)
	_build_shop_panel()
	_build_rules_panel()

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
	var turn_status := "ТВОЙ ХОД" if GameManager.current_turn == "player" else "ХОД ДИЛЕРА"
	if not GameManager.game_active:
		if GameManager.player_won:
			turn_status = "ПОБЕДА"
		elif GameManager.last_chance_available:
			turn_status = "ПОРАЖЕНИЕ • ПОСЛЕДНИЙ ШАНС"
		else:
			turn_status = "ГОТОВ К ИГРЕ"
	status_label.text = "РАУНД %d / 3    •    %s" % [GameManager.round_number, turn_status]
	stats_label.text = "МОНЕТЫ: %d    •    ПОБЕДЫ: %d    •    СЕРИЯ: %d / %d%s" % [int(GameManager.progress.get("coins", 0)), int(GameManager.progress.get("wins", 0)), int(GameManager.progress.get("streak", 0)), int(GameManager.progress.get("best", 0)), ("    •    PRO БАНК: %d" % GameManager.pro_coins) if GameManager.pro_mode and GameManager.pro_coins > 0 else ""]
	if last_seen_turn != GameManager.current_turn or last_seen_round != GameManager.round_number:
		last_seen_turn = GameManager.current_turn
		last_seen_round = GameManager.round_number
		if table_scene and GameManager.game_active:
			if GameManager.current_turn == "dealer":
				table_scene.play_dealer_turn()
			else:
				table_scene.play_player_turn()
	hp_label.text = "ТЫ  %d/%d     |     ДИЛЕР  %d/%d" % [GameManager.player_hp, GameManager.player_max_hp, GameManager.dealer_hp, GameManager.dealer_max_hp]
	var live_known := "?" if GameManager.known_current_shell == "" else ("боевой" if GameManager.known_current_shell == "live" else "холостой")
	var intel_text := ""
	var known_indices: Array = GameManager.player_known_shells.keys()
	known_indices.sort()
	for known_index in known_indices:
		if int(known_index) == 0:
			continue
		var known_shell := str(GameManager.player_known_shells[known_index])
		var known_name := "боевой" if known_shell == "live" else "холостой"
		intel_text += "    •    №%d: %s" % [int(known_index) + 1, known_name]
	shells_label.text = "Патронов: %d    •    Текущий: %s%s" % [GameManager.shells.size(), live_known, intel_text]
	if table_scene and table_scene.has_method("set_game_state"):
		table_scene.set_game_state(GameManager.current_turn, GameManager.shells.size(), GameManager.game_active)
	if table_scene and table_scene.has_method("set_cosmetics"):
		table_scene.set_cosmetics(str(GameManager.progress.get("equipped_gun", "classic")), str(GameManager.progress.get("equipped_accessory", "")))
	pro_mode_button.text = "PRO DEALER: ВКЛ" if GameManager.pro_mode else "PRO DEALER: ВЫКЛ"
	sound_button.text = "ЗВУК: ВКЛ" if bool(GameManager.progress.get("sfx_enabled", true)) else "ЗВУК: ВЫКЛ"
	if table_scene and table_scene.has_method("set_audio_enabled"):
		table_scene.set_audio_enabled(bool(GameManager.progress.get("sfx_enabled", true)))
	new_game_button.text = "ПОСЛЕДНИЙ ШАНС?" if GameManager.last_chance_available else "НОВАЯ ИГРА"
	new_game_button.disabled = GameManager.game_active
	surrender_button.visible = GameManager.last_chance_available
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
		b.pressed.connect(_on_player_item_pressed.bind(str(item_id)))
		player_items_box.add_child(b)
	if not GameManager.game_active:
		shoot_dealer_button.disabled = true
		shoot_self_button.disabled = true
	if shop_panel and shop_panel.visible:
		_refresh_shop()

func _show_message(message: String) -> void:
	if table_scene:
		if message.begins_with("Дилер стреляет"):
			table_scene.play_dealer_shot_effect()
		elif message.begins_with("Дилер получает"):
			table_scene.play_dealer_shot_effect()
		elif message.begins_with("Дилер") and (message.contains("использует") or message.contains("извлекает") or message.contains("готовит") or message.contains("применяет") or message.contains("восстанавливает") or message.contains("меняет") or message.contains("узнаёт") or message.contains("крадёт") or message.contains("таблетки")):
			table_scene.play_dealer_item_effect()
		if message.contains("Дилер теряет") or message.contains("стреляет по себе и теряет"):
			table_scene.play_dealer_hit()
	if message_label:
		message_label.append_text("• " + message + "\n")

func _on_game_finished(won: bool) -> void:
	_refresh()
	if won:
		message_label.append_text("[color=#d8b46f]ПОБЕДА![/color]\n")
	else:
		message_label.append_text("[color=#c96d63]ПОРАЖЕНИЕ[/color]\n")

func _build_shop_panel() -> void:
	shop_panel = PanelContainer.new()
	shop_panel.visible = false
	shop_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	shop_panel.position = Vector2(-310, -255)
	shop_panel.size = Vector2(620, 510)
	shop_panel.custom_minimum_size = Vector2(560, 440)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#171414")
	panel_style.border_color = Color("#9b7447")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 18
	panel_style.content_margin_right = 18
	panel_style.content_margin_top = 14
	panel_style.content_margin_bottom = 14
	shop_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(shop_panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	shop_panel.add_child(layout)
	var heading_row := HBoxContainer.new()
	layout.add_child(heading_row)
	var heading := Label.new()
	heading.text = "МАГАЗИН КОСМЕТИКИ"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", Color("#d8bd91"))
	heading_row.add_child(heading)
	var close_button := _make_button("ЗАКРЫТЬ")
	close_button.custom_minimum_size = Vector2(110, 42)
	close_button.pressed.connect(func(): shop_panel.visible = false)
	heading_row.add_child(close_button)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	layout.add_child(tabs)
	var guns_tab := _make_button("СКИНЫ ДРОБОВИКА")
	guns_tab.custom_minimum_size = Vector2(230, 44)
	guns_tab.pressed.connect(func():
		shop_category = "gun"
		_refresh_shop())
	tabs.add_child(guns_tab)
	var dealer_tab := _make_button("АКСЕССУАРЫ ДИЛЕРА")
	dealer_tab.custom_minimum_size = Vector2(230, 44)
	dealer_tab.pressed.connect(func():
		shop_category = "dealer"
		_refresh_shop())
	tabs.add_child(dealer_tab)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	shop_items_box = VBoxContainer.new()
	shop_items_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_items_box.add_theme_constant_override("separation", 7)
	scroll.add_child(shop_items_box)
	_refresh_shop()


func _build_rules_panel() -> void:
	rules_panel = PanelContainer.new()
	rules_panel.visible = false
	rules_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	rules_panel.position = Vector2(-300, -230)
	rules_panel.size = Vector2(600, 460)
	rules_panel.custom_minimum_size = Vector2(540, 420)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#171414")
	style.border_color = Color("#9b7447")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	rules_panel.add_theme_stylebox_override("panel", style)
	add_child(rules_panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	rules_panel.add_child(layout)
	var heading_row := HBoxContainer.new()
	layout.add_child(heading_row)
	var heading := Label.new()
	heading.text = "ПРАВИЛА И ПРЕДМЕТЫ"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", Color("#d8bd91"))
	heading_row.add_child(heading)
	var close := _make_button("ЗАКРЫТЬ")
	close.custom_minimum_size = Vector2(110, 42)
	close.pressed.connect(func(): rules_panel.visible = false)
	heading_row.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 8)
	scroll.add_child(text_box)
	var rules := [
		"ЦЕЛЬ: победить Дилера в трёх раундах. У обоих одинаковый запас здоровья в начале раунда.",
		"ХОД: выбери выстрел в Дилера или в себя. Холостой выстрел в себя сохраняет ход. После остальных выстрелов ход переходит сопернику.",
		"ПАТРОНЫ: состав зарядки случайный. Лупа показывает текущий патрон; Телефон — один из следующих. Известная информация сдвигается после выстрела.",
		"ЛУПА — раскрывает текущий патрон. ОТВЁРТКА — удаляет его без потери хода.",
		"НОЖОВКА — усиливает следующий выстрел. НАРУЧНИКИ — заставляют соперника пропустить ход.",
		"СИГАРЕТЫ — восстанавливают 1 HP. РЕВЕРСЕР — меняет текущий патрон на противоположный.",
		"ТЕЛЕФОН — раскрывает случайный следующий патрон. ПРОСРОЧЕННЫЕ ТАБЛЕТКИ — случайно дают +2 или −2 HP.",
		"АДРЕНАЛИН — крадёт случайный предмет соперника и сразу применяет его. Сам Адреналин украсть нельзя.",
		"ПРЕДМЕТЫ не расходуют выстрел игрока. Но предметы Дилера могут привести к немедленному продолжению его хода.",
		"PRO DEALER — усложнённый соперник с дополнительным предметом и увеличенной наградой за полную победу. Монеты игровые, без вывода денег."
	]
	for rule in rules:
		var label := Label.new()
		label.text = "• " + rule
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_color_override("font_color", Color("#ded0bd"))
		text_box.add_child(label)

func _toggle_rules() -> void:
	rules_panel.visible = not rules_panel.visible
	if rules_panel.visible:
		shop_panel.visible = false

func _toggle_shop() -> void:
	shop_panel.visible = not shop_panel.visible
	if shop_panel.visible:
		rules_panel.visible = false
	if shop_panel.visible:
		_refresh_shop()

func _refresh_shop() -> void:
	if shop_items_box == null:
		return
	for child in shop_items_box.get_children():
		child.queue_free()
	var catalogue: Dictionary = CosmeticDB.GUN_SKINS if shop_category == "gun" else CosmeticDB.DEALER_ACCESSORIES
	var owned_key := "owned_guns" if shop_category == "gun" else "owned_accessories"
	var equipped_key := "equipped_gun" if shop_category == "gun" else "equipped_accessory"
	var owned: Array = GameManager.progress.get(owned_key, [])
	var equipped := str(GameManager.progress.get(equipped_key, ""))
	if shop_category == "dealer":
		var clear_row := HBoxContainer.new()
		shop_items_box.add_child(clear_row)
		var clear_label := Label.new()
		clear_label.text = "БЕЗ АКСЕССУАРА"
		clear_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clear_row.add_child(clear_label)
		var clear_button := _make_button("СНЯТЬ" if equipped != "" else "ВЫБРАНО")
		clear_button.custom_minimum_size = Vector2(125, 40)
		clear_button.disabled = equipped == ""
		clear_button.pressed.connect(_on_clear_accessory_pressed)
		clear_row.add_child(clear_button)
	for item_id in catalogue.keys():
		var item: Dictionary = catalogue[item_id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		shop_items_box.add_child(row)
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.text = "%s  •  %s" % [str(item.get("name", item_id)), "КУПЛЕНО" if owned.has(item_id) else "%d МОНЕТ" % int(item.get("price", 0))]
		info.add_theme_color_override("font_color", Color("#ded0bd"))
		row.add_child(info)
		var action := _make_button("НАДЕТО" if equipped == item_id else ("НАДЕТЬ" if owned.has(item_id) else "КУПИТЬ"))
		action.custom_minimum_size = Vector2(125, 40)
		action.disabled = equipped == item_id or (not owned.has(item_id) and int(GameManager.progress.get("coins", 0)) < int(item.get("price", 0)))
		action.pressed.connect(_on_shop_item_pressed.bind(str(item_id)))
		row.add_child(action)

func _on_player_item_pressed(item_id: String) -> void:
	if table_scene:
		table_scene.play_item_effect()
	GameManager.player_use_item(item_id)

func _on_shop_item_pressed(item_id: String) -> void:
	var owned_key := "owned_guns" if shop_category == "gun" else "owned_accessories"
	var owned: Array = GameManager.progress.get(owned_key, [])
	if owned.has(item_id):
		GameManager.equip_cosmetic(shop_category, item_id)
	else:
		if not GameManager.buy_cosmetic(shop_category, item_id):
			_show_message("Недостаточно монет для покупки.")

func _toggle_sound() -> void:
	GameManager.progress["sfx_enabled"] = not bool(GameManager.progress.get("sfx_enabled", true))
	GameManager._save()
	_refresh()

func _on_clear_accessory_pressed() -> void:
	GameManager.equip_cosmetic("dealer", "")
