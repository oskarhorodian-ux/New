# Chess Helper Android — 0.1.0

A native Android overlay helper. It does not contain an offline chessboard or an offline chess game.

## Implemented foundation
- Dark purple launcher screen and Chess Helper branding.
- Android MediaProjection foreground service with user consent, throttled frame capture, and lifecycle cleanup.
- Movable/resizable board calibration rectangle and 8×8 alternating-square validation.
- On-device ONNX classification of all 64 square crops from a straight-on digital board.
- Draft FEN generation from the recognized squares, low-confidence reporting, king-count warnings, and manual side-to-move selection.
- Stockfish analysis of manually entered or recognized FEN. When hints are enabled, a newly recognized position on the selected user's turn is sent to Stockfish automatically.
- Best-move arrow and pseudo-legal attacked / undefended / defended-piece markers.
- Floating draggable knight, overlay panel, pause control, and board-area sizing guide.
- Stockfish 19 full-strength UCI configuration and ARM64 Android packaging.

## Recognition limitations
- The board must be calibrated as a square, straight-on region. Perspective correction and automatic board-corner detection are not integrated.
- The classifier is trained for digital-board square crops; physical chessboard photos and unusual board themes may be misclassified.
- The user must choose board orientation / own side and whose turn it is. Automatic turn detection and opponent-move tracking are not implemented.
- Low-confidence squares and king-count warnings require manual review before analysis.
- Automatic move execution is not implemented.

## Stockfish build and packaging
The GitHub Actions workflow checks out the official Stockfish sf_19 tag, builds it for Android armv8 using NDK 27.2.12479018, and packages the executable as app/src/main/jniLibs/arm64-v8a/libstockfish.so.

The build places the upstream GPL-3.0 license in the APK assets and writes build/source details to STOCKFISH_SOURCE.txt. It fetches the synthetic-square ONNX classifier and its model sidecar from the MIT-licensed Let-It-Chessify Android port at build time. The matching NNUE network is built into the executable by the upstream Makefile's normal build process.

The engine is started as a separate process and communicates over UCI. A desktop Linux binary is not used.

## Licensing
Stockfish is distributed under GPL-3.0. Keep the corresponding source and license available when distributing an APK containing Stockfish. The ONNX classifier source project is MIT-licensed and is referenced in the build workflow.

## Build
The GitHub Actions workflow builds the ARM64 engine and the debug APK: https://github.com/oskarhorodian-ux/New/actions

No offline board is included by design.
