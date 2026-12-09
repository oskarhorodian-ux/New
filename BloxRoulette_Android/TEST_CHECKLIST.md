# Runtime test checklist

The project source has not yet been executed in Godot. Use this checklist after opening it in Godot 4.3+; do not mark a case complete until it has been tested in the editor and on an Android device.

## Match flow
- [ ] Start a new match; confirm round 1, equal randomized HP, and four random items per side.
- [ ] Finish round 1 with a player action; confirm round 2 opens with the player.
- [ ] Finish round 1 with a Dealer shot; confirm round 2 opens with the Dealer.
- [ ] Finish round 1 with a Dealer item effect (for example, expired medicine); confirm round 2 opens with the Dealer.
- [ ] Finish round 2 from both sides; confirm the same opening-turn rule for round 3.
- [ ] Win round 3; confirm match-end screen, streak and coin rewards.
- [ ] Lose the match; confirm Last Chance restart and surrender both work.

## Items and AI
- [ ] Verify all nine items, including Adrenaline stealing and immediately applying a non-Adrenaline item.
- [ ] Confirm a blank self-shot preserves the player's turn.
- [ ] Confirm handcuffs skip exactly the next turn of the affected side.
- [ ] Confirm Burner Phone knowledge shifts correctly after each consumed shell.
- [ ] Confirm Dealer self-shooting a blank preserves the Dealer's turn.
- [ ] Confirm Dealer item use can continue into another Dealer action.

## Progression and interface
- [ ] Buy a shotgun skin; verify coins, ownership, equipment and save persistence after restart.
- [ ] Buy, equip and remove each Dealer accessory; verify its position on the Dealer model.
- [ ] Toggle sound off and on; verify the setting persists after restart.
- [ ] Open/close Rules and Shop repeatedly; verify overlays do not block or duplicate controls.
- [ ] Verify HUD, shop, rules and touch buttons on at least one small-screen Android device.
- [ ] Confirm backup save restores progress if the primary save is unavailable.

## Android export
- [ ] Run the project in Godot 4.3+ and fix all parser/runtime errors.
- [ ] Install Android export templates and configure Android SDK/JDK.
- [ ] Export a debug APK and install it on a physical Android device.
- [ ] Test a complete three-round match, shop, audio and save/load on device.
