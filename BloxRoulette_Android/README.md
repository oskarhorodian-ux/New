# Blox Roulette — Android port (prototype)

This is a separate Godot 4 project based on the gameplay logic in `Blox_Roulette_3D_v21.lua`. The original Roblox Lua file is not modified.

## Open
1. Install Godot 4.3 or newer.
2. Download this folder from the repository.
3. Open `project.godot` in Godot.
4. Run the project (F6/F5).

## Current prototype
- Original procedural 3D table scene with first-person camera, stylized seated Dealer, warm overhead spotlight, shell tray and item cards. It is rendered behind the gameplay HUD.
- Dealer idle head movement and subtle breathing, turn gesture, detailed coat/tie/hat silhouette, and visible overhead brass lamp; separate Dealer shot gesture with flash and camera feedback; Dealer hand-reach animation and table glow when using items; Dealer hit reaction; player shot recoil/light flash; warm glow on item use.
- 3D shell tray updates its visible shell count from game state; a subtle light marks whose turn it is, and the Dealer posture shifts between turns. These indicators are connected to the gameplay state.
- Original synthesized 3D one-shot audio for player/Dealer shots, item use, turn changes and Dealer hit reactions. Audio is generated in code; no third-party game audio is bundled.
- Player vs Dealer, three rounds.
- Shared randomized health per round and live/blank shell loading.
- v21 economy: round rewards (50 × round), final-game reward (300 base), +25% streak bonus, streak reset on defeat, and best-streak tracking. PRO mode credits round rewards immediately and banks an additional payout for a full-match win.
- Turn handling, including the blank-shell extra turn when shooting yourself. If the Dealer ends a round during the Dealer's turn, the Dealer automatically opens the next round; if the player ends it, the player opens next.
- The nine v21 item types: magnifying glass, screwdriver, handsaw, handcuffs, cigarettes, inverter, burner phone, expired medicine and adrenaline. Burner Phone knowledge is remembered as shells advance and shown in the HUD.
- Dealer decision logic uses known shells, healing, shell manipulation, handcuffs, the phone, handsaw and Adrenaline; optional PRO Dealer mode adds one item, improves decision probabilities and doubles match payout including banked round rewards.
- Last Chance prompt after defeat with separate restart and surrender actions; surrender returns to the idle game state without carrying over the original Roblox-only character-death side effect.
- Local progress save file using Godot's `user://` storage, including coins, wins, games, current streak and best streak, with a backup save for recovery.
- Touch-friendly landscape HUD with scrollable inventory, round/health/shell status, local coin/win counters and large action buttons.
- In-game rules guide explaining turn flow, all nine items, shell intel and PRO mode; shop/rules overlays can also be closed with Escape when using a keyboard.
- Persistent sound on/off control; the setting is saved locally and can be changed at any time.
- First-person player forearms and an original cosmetic shotgun model with 12 selectable skins; generated sound effects are cached after first use to reduce repeat allocations.
- Cosmetic shop with the 12 v21 shotgun skin names/prices and 18 Dealer accessories, coin purchases, ownership, equipment selection, and local persistence. Dealer accessories have original low-poly visual approximations positioned on the Dealer model.

## Not finished yet
This is the first gameplay and 3D-scene prototype, not a finished 3D game or APK. The current Dealer, hands and table are procedural placeholder geometry rather than final authored models. The port still needs a Godot runtime test, balancing against every v21 edge case, final authored character/weapon art, complete accessory-specific model detailing, full item interaction polish, and Android export verification. The Android project is not an APK yet. The source currently contains no borrowed Buckshot Roulette assets.

## Validation status
The repository source has not yet been run in the Godot editor or on an Android device. Do not treat the current source as a tested release. Before APK delivery, open with Godot 4.3+, resolve any parser/runtime issues, install Android export templates and SDK/JDK, export a debug APK, and test it on a physical device.

## Important
The game uses fictional, non-real-world mechanics. No real-money wagering or cashout is implemented.
