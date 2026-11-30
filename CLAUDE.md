# Eyeballs

Dos ojos en la barra de menús de macOS que siguen al puntero. App nativa en
AppKit, solo barra de menús (`LSUIElement`), sin ventana, sin datos y sin red.

## Layout

- `Sources/EyeballsKit/Gaze.swift` la geometría: tamaños del ojo y dónde cae cada pupila. Sin AppKit. Tests en `Tests/EyeballsKitTests/`.
- `Sources/Eyeballs/` la app: `AppDelegate.swift` (elemento de barra, menú, temporizador, inicio de sesión), `EyesView.swift` (vista dentro del botón), `EyesRenderer.swift` (dibujo), `Snapshot.swift`, `main.swift`.
- `Package.swift` un paquete Swift. No hay proyecto de Xcode.
- `build.sh` compila, firma e instala `~/Applications/Eyeballs.app`.
- `Icon/AppIcon.icon` el icono (Icon Composer: JSON y capas SVG). `tools/icon_review.sh` renderiza todas sus variantes.
- `docs/` brief, historias, glosario y el dibujo de referencia.

## Build and check

- Compilar e instalar: `./build.sh`. Con `--open` reinicia la app.
- Tests: `swift test --scratch-path ~/Library/Developer/Eyeballs/test-build`.
- Tras tocar el dibujo o la geometría: `tools/snap.sh` y mirar `/tmp/Eyeballs-shots/ojos-claro.png` y `ojos-oscuro.png`.
- Un cambio está hecho cuando compila sin avisos, los tests pasan y se han mirado las dos hojas.

## Rules

- El puntero se lee con `NSEvent.mouseLocation` en un temporizador (60 Hz en movimiento, 8 Hz en reposo). No usar event taps ni monitores globales: piden permisos.
- Toda la matemática de la mirada vive en `Gaze` y lleva test. La vista solo convierte coordenadas y dibuja.
- Las proporciones del ojo salen de `docs/reference/ojos.jpg`; se cambian en `EyeGeometry`.
- Textos del menú en español, con los nombres de `docs/GLOSSARY.md`.

## Git

- Un commit por cambio que funciona, con un mensaje que diga qué puede hacer ahora el usuario.
