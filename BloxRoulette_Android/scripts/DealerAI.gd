extends RefCounted
class_name DealerAI

# Lightweight opponent decision logic. It only uses information the Dealer
# could reasonably infer from the current round.
static func choose_action(game: Node) -> Dictionary:
	var pro: bool = game.pro_mode
	var items: Array = game.dealer_items

	if items.has("cigarettes") and game.dealer_hp < game.dealer_max_hp:
		if randf() < (0.8 if pro else 0.55):
			return {"type": "item", "item": "cigarettes"}

	# In PRO mode the Dealer tries to turn a known live shell into a blank
	# before taking a self-shot, preserving the extra turn.
	if pro and game.dealer_known_current_shell == "live" and items.has("inverter"):
		return {"type": "item", "item": "inverter"}
	if game.dealer_known_current_shell == "blank":
		return {"type": "shoot_self"}

	if items.has("magnifying_glass") and not game.shells.is_empty():
		if randf() < (0.6 if pro else 0.35):
			return {"type": "item", "item": "magnifying_glass"}
	if pro and items.has("burner_phone") and game.shells.size() > 1 and randf() < 0.35:
		return {"type": "item", "item": "burner_phone"}
	if items.has("handsaw") and game.shells.size() > 0:
		if randf() < (0.5 if pro else 0.25):
			return {"type": "item", "item": "handsaw"}
	if items.has("handcuffs") and randf() < (0.35 if pro else 0.2):
		return {"type": "item", "item": "handcuffs"}
	return {"type": "shoot_player"}
