# Eyeballs

Dos ojos en la barra de menús del Mac que siguen al puntero.

![Los ojos mirando en varias direcciones y con cada expresión](docs/poses.png)

(La hoja de arriba enseña todas las caras. Si prefiere descubrirlas, no la mire mucho.)

Cada ojo apunta por su cuenta, así que bizquean cuando el puntero está cerca y miran casi en paralelo cuando está lejos. Parpadean cada pocos segundos.

## Jugar con ellos

Los ojos responden a lo que se les hace, y no siempre lo mismo: si se insiste se cansan, guardan rencor, y de vez en cuando sueltan una respuesta rara. Parte de la gracia es descubrirlo, así que aquí solo van los gestos:

- **Hacerles clic**, una vez o muchas.
- **Hacerles cosquillas** con la rueda del ratón.
- **Tapar un ojo** dejando el puntero quieto encima.
- **Asustarlos** llegando deprisa y frenando sobre ellos.
- **Tentarlos** arrastrando un archivo por delante.
- **Hipnotizarlos** yendo despacio de un ojo al otro.
- **Pulsar Opción** con el puntero cerca.

También reaccionan a cómo se mueve el ratón por la pantalla: un tirón rápido, agitarlo, dar vueltas, acercarse muy despacio o dejarlo quieto un buen rato.

El menú, con «Acerca de Eyeballs», «Abrir al iniciar sesión» y «Salir de Eyeballs», se abre con **clic derecho** sobre los ojos. También con Control y clic, o manteniendo pulsado.

No pide ningún permiso y no guarda datos.

## Actualizaciones

Una vez al día, Eyeballs mira si hay una versión nueva y la ofrece ([Sparkle](https://sparkle-project.org)). Es lo único para lo que usa la red: lee la lista pública [appcast.xml](appcast.xml) de este repositorio y no envía ningún dato del usuario. Se puede buscar a mano, o quitar la búsqueda automática, en «Acerca de Eyeballs».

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

Genera `dist/Eyeballs-<versión>.dmg`, universal (Apple silicon e Intel) y con las instrucciones de instalación dentro, y el `.zip` con el que se actualizan las copias instaladas.

```bash
tools/test_update.sh
```

Hace una actualización de verdad en una copia aparte, con ese `.zip` servido desde el propio Mac.

## Cómo está hecho

- `Sources/EyeballsKit/` es la lógica, sin AppKit: dónde cae cada pupila (`Gaze.swift`) y qué expresión toca según el movimiento del ratón (`Expression.swift`).
- `Sources/Eyeballs/` es la app: el elemento de la barra de menús, el dibujo y el temporizador que lee el puntero.

El puntero se lee con `NSEvent.mouseLocation` en un temporizador, 60 veces por segundo en movimiento y 8 en reposo. Los clics, la rueda y los arrastres son los que recibe la propia app sobre sus ojos. Por eso no necesita permisos de Accesibilidad.

## Licencia

[MIT](LICENSE).
