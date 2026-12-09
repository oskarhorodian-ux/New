# Chess Helper Android — 0.1.0

A native Android overlay helper foundation. It does not contain an offline chessboard or an offline chess game.

## Current foundation
- Purple dark launcher screen and Chess Helper branding.
- Screen-capture consent flow using Android MediaProjection prompt (permission is requested; continuous capture pipeline is not implemented yet).
- Overlay permission flow.
- Floating draggable knight button.
- Floating panel with minimize/pause/close controls, hint toggle, auto-move toggle, and a transparent board-area sizing guide.
- Initial Stockfish UCI process adapter in `StockfishEngine.kt`: startup handshake, FEN position command, depth-limited search, info/PV parsing, and best-move callback.

## Not implemented yet
- Stockfish 19 Android executable and matching NNUE network are not bundled yet; therefore the engine adapter cannot start a real engine in this build.
- Continuous MediaProjection capture and frame lifecycle.
- Chessboard / piece recognition and player-color detection.
- Turn detection and arrow / shield / threat overlays.
- Connecting recognized screen positions to FEN and feeding them into Stockfish.
- Adaptive mate planning and opponent-move re-analysis.
- Actual move automation. The Auto-moves control is currently a UI placeholder and does not click or move pieces.

## Stockfish licensing / source
The planned engine version is the official Stockfish `sf_19` release. Stockfish is GPL-3.0 software. Before shipping an APK containing it, include the exact corresponding source (or a durable source offer/link), the GPL license text, and build instructions for the exact Android binary. Do not distribute an engine binary without its corresponding compliance materials.

Upstream: https://github.com/official-stockfish/Stockfish/tree/sf_19
License: https://github.com/official-stockfish/Stockfish/blob/sf_19/Copying.txt

## Build
This is a native Android Gradle project. Build debug APK with Gradle 8.9 and Android SDK platform 35:
`gradle :app:assembleDebug`
APK: `app/build/outputs/apk/debug/app-debug.apk`

No offline board is included by design.
