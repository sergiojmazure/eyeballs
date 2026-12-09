# Eyeballs

Dos ojos en la barra de menús del Mac que siguen al puntero.

![Los ojos mirando en varias direcciones y con cada expresión](docs/poses.png)

Cada ojo apunta por su cuenta, así que bizquean cuando el puntero está cerca y miran casi en paralelo cuando está lejos. Parpadean cada pocos segundos y, de vez en cuando, reaccionan a cómo se mueve el ratón:

| Expresión | Qué la provoca |
|---|---|
| Asombro | Un tirón rápido del ratón |
| Enfado | Hacerles bizquear dos veces seguidas |
| Suficiencia | Agitar el ratón de lado a lado |
| Mareo | Dar vueltas con el ratón |
| Timidez | Dejar el puntero quieto encima de ellos |
| Escepticismo | Acercarse muy despacio |
| Guiño | Hacer clic en ellos |
| Sueño | Dejar el ratón quieto un minuto; a los tres minutos se duermen |
| Alegría | Mover el ratón cuando están dormidos |

No pide ningún permiso, no guarda datos y no usa la red.

## Instalar

Descarga el DMG desde [sergio.ec/apps](https://sergio.ec/apps/). Necesita macOS 26 o posterior. La app no está notarizada por Apple, así que macOS la bloquea la primera vez: los pasos para abrirla están en [docs/INSTALAR.md](docs/INSTALAR.md).

## Compilar

Hace falta Xcode 26 con sus herramientas de línea de comandos. No hay proyecto de Xcode: es un paquete Swift.

```bash
./build.sh --open
```

Compila, firma e instala la app en `~/Applications/Eyeballs.app`, y la abre. Sin un certificado de desarrollo en el llavero, firma ad hoc.

```bash
swift test
```

Ejecuta los tests de la geometría de la mirada, el parpadeo y las expresiones.

```bash
tools/snap.sh
```

Genera las hojas de poses en `/tmp/Eyeballs-shots/`, sobre barra clara y oscura.

```bash
tools/make_dmg.sh
```

Genera `dist/Eyeballs-<versión>.dmg`, universal (Apple silicon e Intel) y con las instrucciones de instalación dentro.

## Cómo está hecho

- `Sources/EyeballsKit/` es la lógica, sin AppKit: dónde cae cada pupila (`Gaze.swift`) y qué expresión toca según el movimiento del ratón (`Expression.swift`).
- `Sources/Eyeballs/` es la app: el elemento de la barra de menús, el dibujo y el temporizador que lee el puntero.

El puntero se lee con `NSEvent.mouseLocation` en un temporizador, 60 veces por segundo en movimiento y 8 en reposo. Por eso no necesita permisos de Accesibilidad.

## Licencia

[MIT](LICENSE).
