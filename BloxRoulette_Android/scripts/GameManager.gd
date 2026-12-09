extends Node

signal state_changed
signal log_message(message: String)
signal game_finished(won: bool)

const ItemDB = preload("res://scripts/Items.gd")
const AI = preload("res://scripts/DealerAI.gd")
const CosmeticDB = preload("res://scripts/Cosmetics.gd")

var progress: Dictionary = {}
var round_number := 1
var max_rounds := 3
var player_hp := 4
var dealer_hp := 4
var player_max_hp := 4
var dealer_max_hp := 4
var shells: Array[String] = []
var player_items: Array[String] = []
var dealer_items: Array[String] = []
var current_turn := "player"
var player_cuffed := false
var dealer_cuffed := false
var player_saw := false
var dealer_saw := false
var known_current_shell := ""
var dealer_known_current_shell := ""
var player_known_shells: Dictionary = {}
var dealer_known_shells: Dictionary = {}
var last_message := ""
var game_active := false
var player_won := false
var last_chance_available := false
var pro_mode := false
var pro_coins := 0
const ROUND_REWARD := 50
const WIN_REWARD := 300
const STREAK_BONUS := 0.25
var _busy := false

func _ready() -> void:
	randomize()
	progress = SaveSystem.load_progress()
	progress["streak"] = int(progress.get("streak", 0))
	progress["best"] = int(progress.get("best", 0))
	progress["owned_guns"] = progress.get("owned_guns", ["classic"])
	progress["owned_accessories"] = progress.get("owned_accessories", [])
	if not progress["owned_guns"].has("classic"):
		progress["owned_guns"].append("classic")
	progress["equipped_gun"] = str(progress.get("equipped_gun", "classic"))
	progress["equipped_accessory"] = str(progress.get("equipped_accessory", ""))
	progress["sfx_enabled"] = bool(progress.get("sfx_enabled", true))

func start_new_game() -> void:
	round_number = 1
	progress["games"] = int(progress.get("games", 0)) + 1
	game_active = true
	player_won = false
	last_chance_available = false
	pro_coins = 0
	_start_round()
	_log("Матч начался. Раунд 1 из 3.")
	_save()
	state_changed.emit()

func _start_round(opening_turn: String = "player") -> void:
	var low_hp := 3 if round_number == 1 else 4
	var high_hp := 5 if round_number == 1 else 6
	player_max_hp = randi_range(low_hp, high_hp)
	# v21 gives both sides the same maximum health for each round.
	dealer_max_hp = player_max_hp
	player_hp = player_max_hp
	dealer_hp = dealer_max_hp
	player_items.clear()
	dealer_items.clear()
	player_cuffed = false
	dealer_cuffed = false
	player_saw = false
	dealer_saw = false
	known_current_shell = ""
	dealer_known_current_shell = ""
	player_known_shells.clear()
	dealer_known_shells.clear()
	_reload_shells()
	_give_round_items()
	current_turn = opening_turn
	_log("Раунд %d: у тебя %d HP, у Дилера %d HP. Первый ход: %s." % [round_number, player_hp, dealer_hp, "Дилер" if current_turn == "dealer" else "ты"])

func _give_round_items() -> void:
	var ids: Array = ItemDB.ITEMS.keys()
	for i in range(4):
		player_items.append(ids.pick_random())
		dealer_items.append(ids.pick_random())
	if pro_mode and dealer_items.size() < 8:
		dealer_items.append(ids.pick_random())

func _reload_shells() -> void:
	var live_count := randi_range(2, 4)
	var blank_count := randi_range(2, 4)
	shells.clear()
	for i in range(live_count):
		shells.append("live")
	for i in range(blank_count):
		shells.append("blank")
	shells.shuffle()
	known_current_shell = ""
	dealer_known_current_shell = ""
	player_known_shells.clear()
	dealer_known_shells.clear()
	_log("Зарядка обновлена: %d патронов." % shells.size())

func _log(message: String) -> void:
	last_message = message
	log_message.emit(message)

func _current_shell() -> String:
	if shells.is_empty():
		_reload_shells()
	return shells[0]

func _consume_shell() -> String:
	var shell := _current_shell()
	shells.pop_front()
	# Shift remembered future-shell indices after the front shell is consumed.
	var shifted_player: Dictionary = {}
	for key in player_known_shells.keys():
		var next_index := int(key) - 1
		if next_index >= 0:
			shifted_player[next_index] = player_known_shells[key]
	player_known_shells = shifted_player
	var shifted_dealer: Dictionary = {}
	for key in dealer_known_shells.keys():
		var next_index := int(key) - 1
		if next_index >= 0:
			shifted_dealer[next_index] = dealer_known_shells[key]
	dealer_known_shells = shifted_dealer
	known_current_shell = str(player_known_shells.get(0, ""))
	dealer_known_current_shell = str(dealer_known_shells.get(0, ""))
	if shells.is_empty():
		_log("Зарядка опустела.")
	return shell

func player_use_item(item_id: String) -> void:
	if not game_active or current_turn != "player" or _busy:
		return
	if not player_items.has(item_id):
		return
	_busy = true
	player_items.erase(item_id)
	_apply_item("player", item_id)
	# Items do not consume the player's shot/turn; the player may still act.
	_busy = false
	state_changed.emit()

func player_shoot(target: String) -> void:
	if not game_active or current_turn != "player" or _busy:
		return
	_busy = true
	if target != "player" and target != "dealer":
		_busy = false
		return
	var action_round := round_number
	var shell := _consume_shell()
	var damage := 2 if player_saw else 1
	player_saw = false
	if shell == "live":
		if target == "dealer":
			dealer_hp -= damage
			_log("Выстрел: Дилер теряет %d HP." % damage)
		else:
			player_hp -= damage
			_log("Выстрел по себе: −%d HP." % damage)
	else:
		_log("Холостой патрон. Урона нет.")
		if target == "player":
			current_turn = "player"
			_check_end()
			_busy = false
			state_changed.emit()
			return
	_check_end()
	# A defeated Dealer may start the next round immediately. Do not let the
	# previous round's player action overwrite the new round's opening turn.
	if round_number != action_round:
		# The round ended during the player's action. The next round keeps
		# the turn of the side whose action ended the previous round.
		if game_active and current_turn == "dealer":
			state_changed.emit()
			await get_tree().create_timer(0.7).timeout
			_dealer_turn()
		_busy = false
		state_changed.emit()
		return
	if game_active:
		current_turn = "dealer"
		state_changed.emit()
		await get_tree().create_timer(0.7).timeout
		_dealer_turn()
	_busy = false
	state_changed.emit()

func _apply_item(owner: String, item_id: String) -> void:
	var is_player := owner == "player"
	match item_id:
		"magnifying_glass":
			var revealed := _current_shell()
			if is_player:
				known_current_shell = revealed
				player_known_shells[0] = revealed
			else:
				dealer_known_current_shell = revealed
				dealer_known_shells[0] = revealed
			_log("%s использует Лупу: текущий патрон — %s." % [_owner_name(owner), _shell_name(revealed)])
		"screwdriver":
			var removed := _consume_shell()
			_log("%s извлекает патрон: %s. Ход сохраняется." % [_owner_name(owner), _shell_name(removed)])
			if shells.is_empty():
				_reload_shells()
		"handsaw":
			if is_player:
				player_saw = true
			else:
				dealer_saw = true
			_log("%s готовит усиленный выстрел." % _owner_name(owner))
		"handcuffs":
			if is_player:
				dealer_cuffed = true
			else:
				player_cuffed = true
			_log("%s применяет наручники." % _owner_name(owner))
		"cigarettes":
			if is_player:
				player_hp = mini(player_max_hp, player_hp + 1)
			else:
				dealer_hp = mini(dealer_max_hp, dealer_hp + 1)
			_log("%s восстанавливает 1 HP." % _owner_name(owner))
		"inverter":
			var shell := _current_shell()
			shells[0] = "blank" if shell == "live" else "live"
			if is_player:
				known_current_shell = shells[0]
				player_known_shells[0] = shells[0]
				dealer_known_shells.erase(0)
				dealer_known_current_shell = ""
			else:
				dealer_known_current_shell = shells[0]
				dealer_known_shells[0] = shells[0]
				player_known_shells.erase(0)
				known_current_shell = ""
			_log("%s меняет тип текущего патрона." % _owner_name(owner))
		"burner_phone":
			if shells.size() > 1:
				var index := randi_range(1, shells.size() - 1)
				if is_player:
					player_known_shells[index] = shells[index]
				else:
					dealer_known_shells[index] = shells[index]
				_log("%s узнаёт: патрон №%d — %s." % [_owner_name(owner), index + 1, _shell_name(shells[index])])
			else:
				_log("Телефон не нашёл следующих патронов.")
		"expired_medicine":
			var delta := 2 if randf() < 0.5 else -2
			if is_player:
				player_hp = mini(player_max_hp, player_hp + delta) if delta > 0 else player_hp + delta
			else:
				dealer_hp = mini(dealer_max_hp, dealer_hp + delta) if delta > 0 else dealer_hp + delta
			_log("%s: таблетки изменили здоровье на %+d." % [_owner_name(owner), delta])
		"adrenaline":
			var victim_items: Array = dealer_items if is_player else player_items
			var stealable: Array = victim_items.filter(func(id): return id != "adrenaline")
			if stealable.is_empty():
				_log("Адреналин: у противника больше нет предметов.")
			else:
				var stolen: String = stealable.pick_random()
				victim_items.erase(stolen)
				_log("%s крадёт и применяет: %s." % [_owner_name(owner), ItemDB.get_name(stolen)])
				_apply_item(owner, stolen)
	_check_end()

func _dealer_turn() -> void:
	if not game_active:
		return
	if dealer_cuffed:
		dealer_cuffed = false
		_log("Дилер пропускает ход из-за наручников.")
		current_turn = "player"
		state_changed.emit()
		return
	var dealer_action_round := round_number
	var action := AI.choose_action(self)
	match action.get("type", ""):
		"item":
			var item_id := str(action.get("item", ""))
			if dealer_items.has(item_id):
				dealer_items.erase(item_id)
				_apply_item("dealer", item_id)
			if game_active:
				if round_number == dealer_action_round:
					await get_tree().create_timer(0.35).timeout
					_dealer_turn()
				elif current_turn == "dealer":
					# Dealer's item ended the round; Dealer opens the next one.
					await get_tree().create_timer(0.7).timeout
					_dealer_turn()
			return
		"shoot_self":
			var self_shell := _dealer_shoot("dealer")
			if not game_active:
				return
			if self_shell == "blank":
				current_turn = "dealer"
				await get_tree().create_timer(0.35).timeout
				_dealer_turn()
				return
		_:
			_dealer_shoot("player")
	if round_number != dealer_action_round:
		# If the Dealer's shot ended the round, the Dealer also opens the next.
		if game_active and current_turn == "dealer":
			await get_tree().create_timer(0.7).timeout
			_dealer_turn()
		return
	if game_active:
		if player_cuffed:
			player_cuffed = false
			_log("Ты пропускаешь ход из-за наручников.")
			current_turn = "dealer"
			state_changed.emit()
			await get_tree().create_timer(0.45).timeout
			_dealer_turn()
			return
		current_turn = "player"
		state_changed.emit()

func _dealer_shoot(target: String) -> String:
	var shell := _consume_shell()
	var damage := 2 if dealer_saw else 1
	dealer_saw = false
	if shell == "live":
		if target == "player":
			player_hp -= damage
			_log("Дилер стреляет: ты теряешь %d HP." % damage)
		else:
			dealer_hp -= damage
			_log("Дилер стреляет по себе и теряет %d HP." % damage)
	else:
		_log("Дилер получает холостой патрон.")
	_check_end()
	return shell

func _check_end() -> void:
	if not game_active:
		return
	if player_hp <= 0:
		game_active = false
		player_won = false
		last_chance_available = true
		pro_coins = 0
		progress["streak"] = 0
		_log("Матч окончен. Попробуй ещё раз.")
		game_finished.emit(false)
		_save()
		return
	if dealer_hp <= 0:
		if round_number < max_rounds:
			# Capture whose action ended the round before resetting its state.
			var next_opening_turn := current_turn
			_award_round(round_number)
			round_number += 1
			_log("Раунд выигран! Начинается раунд %d." % round_number)
			_start_round(next_opening_turn)
		else:
			game_active = false
			player_won = true
			last_chance_available = false
			progress["wins"] = int(progress.get("wins", 0)) + 1
			progress["streak"] = int(progress.get("streak", 0)) + 1
			progress["best"] = maxi(int(progress.get("best", 0)), int(progress["streak"]))
			var reward := int(floor(WIN_REWARD * (1.0 + STREAK_BONUS * (int(progress["streak"]) - 1))))
			if pro_mode:
				reward = reward * 2 + pro_coins
				pro_coins = 0
			progress["coins"] = int(progress.get("coins", 0)) + reward
			_log("Победа! Награда: %d монет%s." % [reward, " (PRO x2)" if pro_mode else ""])
			game_finished.emit(true)
			_save()
	state_changed.emit()

func _award_round(completed_round: int) -> void:
	var streak := int(progress.get("streak", 0))
	var reward := int(floor(ROUND_REWARD * completed_round * (1.0 + STREAK_BONUS * streak)))
	# v21 credits the round reward immediately and also banks it in PRO mode,
	# so a full PRO victory adds the banked amount once more.
	progress["coins"] = int(progress.get("coins", 0)) + reward
	if pro_mode:
		pro_coins += reward
		_log("Раунд: +%d монет. PRO-бонус за полную победу: ещё %d." % [reward, reward])
	else:
		_log("Награда за раунд: %d монет." % reward)
	_save()

func buy_cosmetic(category: String, item_id: String) -> bool:
	var item: Dictionary = CosmeticDB.get_item(category, item_id)
	if item.is_empty():
		return false
	var owned_key := "owned_guns" if category == "gun" else "owned_accessories"
	var owned: Array = progress.get(owned_key, [])
	if owned.has(item_id):
		return equip_cosmetic(category, item_id)
	var price := int(item.get("price", 0))
	var coins := int(progress.get("coins", 0))
	if coins < price:
		return false
	progress["coins"] = coins - price
	owned.append(item_id)
	progress[owned_key] = owned
	_save()
	state_changed.emit()
	return equip_cosmetic(category, item_id)

func equip_cosmetic(category: String, item_id: String) -> bool:
	if category == "dealer" and item_id == "":
		progress["equipped_accessory"] = ""
		_save()
		state_changed.emit()
		return true
	var item: Dictionary = CosmeticDB.get_item(category, item_id)
	if item.is_empty():
		return false
	var owned_key := "owned_guns" if category == "gun" else "owned_accessories"
	var owned: Array = progress.get(owned_key, [])
	if not owned.has(item_id):
		return false
	progress["equipped_gun" if category == "gun" else "equipped_accessory"] = item_id
	_save()
	state_changed.emit()
	return true

func surrender_last_chance() -> void:
	if not last_chance_available:
		return
	last_chance_available = false
	pro_coins = 0
	_log("Ты сдался. Можно начать новую игру.")
	state_changed.emit()

func _save() -> void:
	SaveSystem.save_progress(progress)

func _owner_name(owner: String) -> String:
	return "Ты" if owner == "player" else "Дилер"

func _shell_name(shell: String) -> String:
	return "боевой" if shell == "live" else "холостой"
