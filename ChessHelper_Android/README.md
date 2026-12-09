# Chess Helper Android — 0.1.0

A native Android overlay helper foundation. It does not contain an offline chessboard or an offline chess game.

## Current foundation
- Purple dark launcher screen and Chess Helper branding.
- Screen-capture consent flow using Android MediaProjection prompt (permission is requested; continuous capture pipeline is not implemented yet).
- Overlay permission flow.
- Floating draggable knight button.
- Floating panel with minimize/pause/close controls, hint toggle, auto-move toggle, and a transparent board-area sizing guide.

## Not implemented yet
- Continuous MediaProjection capture and frame lifecycle.
- Chessboard / piece recognition and player-color detection.
- Turn detection and arrow / shield / threat overlays.
- Chess engine integration and adaptive mate planning.
- Actual move automation. The Auto-moves control is currently a UI placeholder and does not click or move pieces.

## Build
This is a native Android Gradle project. Build debug APK with Gradle 8.9 and Android SDK platform 35:
`gradle :app:assembleDebug`
APK: `app/build/outputs/apk/debug/app-debug.apk`

No offline board is included by design.
