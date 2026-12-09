extends RefCounted
class_name DealerAI

# Lightweight opponent decision logic. It only uses information the Dealer
# could reasonably infer from the current round.
static func choose_action(game: Node) -> Dictionary:
	var pro: bool = game.pro_mode
	var items: Array = game.dealer_items
	var player_items: Array = game.player_items

	# Recover first when the Dealer is injured.
	if items.has("cigarettes") and game.dealer_hp < game.dealer_max_hp:
		if game.dealer_hp <= 2 or randf() < (0.82 if pro else 0.58):
			return {"type": "item", "item": "cigarettes"}

	# Adrenaline is useful when the player still has an item to steal.
	var stealable: Array = player_items.filter(func(id): return id != "adrenaline")
	if items.has("adrenaline") and not stealable.is_empty():
		if randf() < (0.62 if pro else 0.38):
			return {"type": "item", "item": "adrenaline"}

	# If the Dealer knows the current shell is live, remove or invert it
	# rather than taking a dangerous shot.
	if game.dealer_known_current_shell == "live":
		if items.has("inverter") and (pro or game.dealer_hp <= 2):
			return {"type": "item", "item": "inverter"}
		if items.has("screwdriver") and game.dealer_hp <= 2:
			return {"type": "item", "item": "screwdriver"}

	# A known blank is a safe self-shot and keeps the Dealer's turn.
	if game.dealer_known_current_shell == "blank":
		return {"type": "shoot_self"}

	if items.has("magnifying_glass") and not game.shells.is_empty():
		if randf() < (0.68 if pro else 0.38):
			return {"type": "item", "item": "magnifying_glass"}
	if items.has("burner_phone") and game.shells.size() > 1:
		if randf() < (0.48 if pro else 0.2):
			return {"type": "item", "item": "burner_phone"}
	if items.has("handsaw") and game.shells.size() > 0:
		if randf() < (0.58 if pro else 0.28):
			return {"type": "item", "item": "handsaw"}
	if items.has("handcuffs") and randf() < (0.42 if pro else 0.22):
		return {"type": "item", "item": "handcuffs"}

	# Avoid the risky expired medicine unless health is critical and there
	# is no guaranteed healing item available.
	if items.has("expired_medicine") and game.dealer_hp <= 2 and not items.has("cigarettes"):
		if randf() < (0.18 if pro else 0.08):
			return {"type": "item", "item": "expired_medicine"}

	return {"type": "shoot_player"}
