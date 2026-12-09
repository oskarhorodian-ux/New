extends RefCounted
class_name DealerAI

# Lightweight opponent decision logic. It only uses information the Dealer
# could reasonably infer from the current round.
static func choose_action(game: Node) -> Dictionary:
	if game.player_cuffed:
		return {"type": "skip"}
	if game.dealer_items.size() > 0 and game.dealer_hp < game.dealer_max_hp:
		if game.dealer_items.has("cigarettes") and randf() < 0.55:
			return {"type": "item", "item": "cigarettes"}
	if game.dealer_items.has("magnifying_glass") and not game.shells.is_empty():
		if randf() < 0.35:
			return {"type": "item", "item": "magnifying_glass"}
	if game.dealer_items.has("handsaw") and game.shells.size() > 0 and randf() < 0.25:
		return {"type": "item", "item": "handsaw"}
	if game.dealer_items.has("handcuffs") and randf() < 0.2:
		return {"type": "item", "item": "handcuffs"}
	# If the Dealer knows the current shell is blank, taking the self-shot is safer.
	if game.known_current_shell != "" and game.known_current_shell == "blank":
		return {"type": "shoot_self"}
	return {"type": "shoot_player"}
