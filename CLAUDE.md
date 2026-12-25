# Eyeballs

Dos ojos en la barra de menús de macOS que siguen al puntero. App nativa en
AppKit, solo barra de menús (`LSUIElement`), sin datos y sin más ventana que «Acerca de». Solo usa la red para buscar versiones nuevas.

## Layout

- `Sources/EyeballsKit/` la lógica, sin AppKit: `Gaze.swift` (tamaños del ojo y dónde cae cada pupila) y `Expression.swift` (`Mood`, `EyePose` y `EyePoses` con una pose por ojo, `GazeStyle` para cuando una expresión mueve las pupilas por su cuenta, `MoodEngine` que decide la expresión según el ratón y los gestos, `PupilEase` para que las pupilas no salten al cambiar de mirada, y `Blinker`), y `Pace.swift` (cuántas veces por segundo se mira el puntero). Tests en `Tests/EyeballsKitTests/`.
- `Sources/Eyeballs/` la app: `AppDelegate.swift` (elemento de barra, menú, temporizador, inicio de sesión), `EyesView.swift` (vista dentro del botón; recibe clics, rueda y arrastres), `EyesRenderer.swift` (dibujo), `Snapshot.swift`, `SelfTest.swift`, `main.swift`, `Updater.swift` (Sparkle) y `AboutWindow.swift`.
- `Package.swift` un paquete Swift. No hay proyecto de Xcode.
- `build.sh` compila, firma e instala `~/Applications/Eyeballs.app`. `tools/make_dmg.sh` genera `dist/Eyeballs-<versión>.dmg` para repartir y el `.zip` de las actualizaciones; `tools/release.sh` lo firma y lo apunta en `appcast.xml`.
- `Icon/AppIcon.icon` el icono (Icon Composer: JSON y capas SVG). `tools/icon_review.sh` renderiza todas sus variantes.
- `docs/` brief, historias, glosario y la hoja de poses. El dibujo de referencia (`docs/reference/`) no está en git.

## Build and check

- Compilar e instalar: `./build.sh`. Con `--open` reinicia la app.
- Tests: `swift test --scratch-path ~/Library/Developer/Eyeballs/test-build`.
- Tras tocar el dibujo o la geometría: `tools/snap.sh` y mirar `/tmp/Eyeballs-shots/ojos-claro.png` y `ojos-oscuro.png`.
- Tras tocar clics, menú o gestos: `EYEBALLS_SELFTEST=1 ~/Applications/Eyeballs.app/Contents/MacOS/Eyeballs`. Envía a los ojos un clic, clic derecho, Control-clic, pulsación larga y rueda por su propia ventana, sin mover el puntero real; el menú parpadea tres veces.
- Tras tocar Sparkle, la firma o el empaquetado: `tools/make_dmg.sh` y `tools/test_update.sh` (una actualización real en una copia aparte; con `TAMPER=1` debe fallar).
- Un cambio está hecho cuando compila sin avisos, los tests pasan, se han mirado las dos hojas y, si tocó gestos, la autoprueba sale bien.

## Rules

- El puntero se lee con `NSEvent.mouseLocation` en un temporizador cuyo ritmo decide `Pace` (60 Hz con movimiento rápido o animación, 30 con la pupila a la deriva, 8 en reposo, 2 con los ojos dormidos), y la tecla Opción con `NSEvent.modifierFlags`. No usar event taps ni monitores globales: piden permisos.
- Toda la matemática de la mirada y de las expresiones vive en `EyeballsKit` y lleva test. La vista solo convierte coordenadas y dibuja.
- Un clic en los ojos juega con ellos; no abre el menú. El menú se abre con clic derecho, Control-clic o pulsación larga, y el elemento solo tiene `menu` mientras está abierto. Comando-clic se deja pasar al botón para que se puedan arrastrar por la barra.
- Hay dos clases de reacción. Las que responden a cómo se mueve el puntero por la pantalla son pequeñas y tienen pausa mínima entre repeticiones. Las de juego, sobre los propios ojos, no tienen pausa: repetir el gesto cambia la respuesta, y cada gesto tiene una respuesta rara (`rareChance`). El enfado es el último escalón de una insistencia, nunca la primera respuesta, y tras un rencor hay tregua (`truce`). Un guion de juego (rango 3) corta un rencor (2), y este a las reacciones lejanas (1). Todo en `MoodEngine.Tuning`.
- Las expresiones son cambios de párpados, tamaño y mirada que duran pocos segundos. Una expresión nueva es un caso de `Mood` con sus `poses`, su disparador con test y su celda en `Snapshot.swift`.
- `EYEBALLS_REPORT=1 ~/Applications/Eyeballs.app/Contents/MacOS/Eyeballs` imprime dónde quedó el elemento en la barra y si es visible (en un MacBook la muesca puede taparlo).
- Lo caro no es calcular, es redibujar: cada `needsDisplay` hace que macOS repinte también el botón y sus copias en las otras pantallas. No redibujar lo que no se ve (`visibleStep`) y medir antes y después de tocar el ritmo.
- Solo puede haber una copia abierta: la última en abrirse cierra a las demás (`becomeTheOnlyCopy`). La autoprueba y el informe se lo saltan.
- Publicar: subir la versión en `Info.plist.in`, escribir `docs/novedades/<versión>.html`, `tools/release.sh` y seguir los pasos que imprime. `appcast.xml` en `main` es lo que leen las copias instaladas: subirlo ofrece la versión a todo el mundo, así que va lo último y solo con el visto bueno de Sergio.
- La clave que firma las actualizaciones está en el llavero, cuenta `InnovaVoz`, compartida con NookIA. No cambiar `SUPublicEDKey`: las copias instaladas dejarían de aceptar versiones.
- El DMG y el `.zip` se firman ad hoc a propósito, para que no lleven un certificado personal.
- Las proporciones del ojo salen del dibujo de referencia; se cambian en `EyeGeometry`.
- Textos del menú en español, con los nombres de `docs/GLOSSARY.md`.

## Git

- Un commit por cambio que funciona, con un mensaje que diga qué puede hacer ahora el usuario.
