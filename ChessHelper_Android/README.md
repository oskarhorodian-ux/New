# Chess Helper Android — 0.1.0

A native Android overlay helper foundation. It does not contain an offline chessboard or an offline chess game.

## Implemented foundation
- Dark purple launcher screen and Chess Helper branding.
- Android MediaProjection foreground service with user consent, throttled frame capture, and lifecycle cleanup.
- Movable/resizable board calibration rectangle, robust 8×8 contrast validation, and an on-device ONNX classifier for digital chessboard square crops.
- On-device 64-square classification to draft FEN from the calibrated screen region; low-confidence squares and missing/multiple kings are reported for manual review. Side-to-move is manually selectable.\n- Stockfish analysis of the recognized or manually entered FEN, best-move arrow, and pseudo-legal attacked / undefended / defended-piece markers.
- Overlay permission flow and floating draggable knight button.
- Floating panel with controls, hint/auto-move placeholders, and a board-area sizing guide.
- StockfishEngine.kt: UCI process adapter with handshake, FEN shape validation, depth-limited search, info/PV parsing, and best-move callback.
- StockfishInstaller.kt: resolves the packaged ARM64 engine from Android's native library directory.
- StockfishRuntime.kt: starts/stops the engine off the UI thread and exposes an analysis entry point.
- Overlay displays whether Stockfish 19 started successfully.

## Stockfish build and packaging
The GitHub Actions workflow checks out the official sf_19 tag, builds Stockfish for Android armv8 using NDK 27.2.12479018, and packages the executable as app/src/main/jniLibs/arm64-v8a/libstockfish.so.

The build also places the upstream GPL-3.0 license in the APK assets and writes build/source details to STOCKFISH_SOURCE.txt. It fetches the synthetic-square ONNX classifier and its model sidecar from the MIT-licensed Let-It-Chessify Android port at build time. The matching NNUE network is built into the executable by the upstream Makefile's normal build process.

The engine is started as a separate process and communicates over UCI. A desktop Linux binary is not used.

## Not implemented yet
- Continuous MediaProjection capture and frame lifecycle.
- Chessboard / piece recognition and player-color detection.
- Turn detection and arrow / shield / threat overlays.
- Connecting recognized screen positions to FEN and feeding them into Stockfish.
- Adaptive mate planning and opponent-move re-analysis.
- Actual move automation. The Auto-moves control is currently a UI placeholder and does not click or move pieces.

## Stockfish licensing
Stockfish is distributed under GPL-3.0. The official upstream source for the version used is https://github.com/official-stockfish/Stockfish/tree/sf_19. The app build workflow records the exact source tag and build command. Keep the corresponding source and license available when distributing an APK containing Stockfish. Stockfish's own project is separate from the overlay app and communicates through UCI.

## Build
Native Android Gradle project. The GitHub Actions workflow builds the ARM64 engine first, then builds the debug APK: https://github.com/oskarhorodian-ux/New/actions

No offline board is included by design.
