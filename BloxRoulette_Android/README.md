# Blox Roulette — Android port (prototype)

This is a separate Godot 4 project based on the gameplay logic in `Blox_Roulette_3D_v21.lua`. The original Roblox Lua file is not modified.

## Open
1. Install Godot 4.3 or newer.
2. Download this folder from the repository.
3. Open `project.godot` in Godot.
4. Run the project (F6/F5).

## Current prototype
- Original procedural 3D table scene with first-person camera, stylized seated Dealer, warm overhead spotlight, shell tray and item cards. It is rendered behind the gameplay HUD.
- Dealer idle head movement and turn gesture; separate Dealer shot gesture with flash and camera feedback; Dealer hit reaction; player shot recoil/light flash; warm glow on item use.
- 3D shell tray updates its visible shell count from game state; a subtle light marks whose turn it is, and the Dealer posture shifts between turns. These indicators are connected to the gameplay state.
- Original synthesized 3D one-shot audio for player/Dealer shots, item use, turn changes and Dealer hit reactions. Audio is generated in code; no third-party game audio is bundled.
- Player vs Dealer, three rounds.
- Randomized health and live/blank shell loading.
- Turn handling, including the blank-shell extra turn when shooting yourself.
- The nine v21 item types: magnifying glass, screwdriver, handsaw, handcuffs, cigarettes, inverter, burner phone, expired medicine and adrenaline.
- Basic Dealer decision logic.
- Local progress save file using Godot's `user://` storage.
- Touch-friendly 2D test interface.

## Not finished yet
This is the first gameplay and 3D-scene prototype, not a finished 3D game or APK. The current Dealer and table are procedural placeholder geometry; detailed models, full-body animation, sound and interaction polish are still pending. The next stages are to test/fix the rules against v21, build the first-person 3D table and Dealer, add original art/audio, improve mobile UI, then export and test an Android APK. The source currently contains no borrowed Buckshot Roulette assets.

## Important
The game uses fictional, non-real-world mechanics. No real-money wagering or cashout is implemented.
