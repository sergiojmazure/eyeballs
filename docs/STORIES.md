# Historias de Eyeballs

Páginas de snapshot (`tools/snap.sh`): `ojos-claro` y `ojos-oscuro`, una hoja con los ojos mirando a varios puntos sobre barra clara y oscura. El menú se comprueba a mano.

## M1 Los ojos miran

### S-001 Ver los ojos en la barra de menús
Como usuario, abro Eyeballs y veo dos ojos en la zona derecha de la barra de menús; no aparece ventana ni icono en el Dock.
Screens: ojos-claro, ojos-oscuro
Acceptance:
- [snap] Dos ojos como los de `docs/reference/ojos.jpg`: contorno grueso, esclerótica blanca, pupila negra con brillo blanco arriba a la derecha.
- [snap] En barra oscura el contorno es claro y los ojos se distinguen igual de bien.
- [manual] La app no sale en el Dock ni en el selector Comando-Tab.
UX:
- Nombre del elemento para VoiceOver: «Eyeballs».
- Sin texto junto a los ojos. Ancho fijo, para que no empuje a los demás iconos.
Status: done (faltan las comprobaciones [manual])

### S-002 Los ojos siguen al puntero
Como usuario, muevo el ratón y las pupilas lo miran, esté la app que esté delante.
Screens: ojos-claro
Depends: S-001
Acceptance:
- [unit] Con el puntero a la izquierda, abajo, o abajo a la izquierda de un ojo, su pupila se desplaza en esa dirección.
- [unit] La pupila nunca se sale del contorno, por lejos que esté el puntero.
- [snap] La hoja muestra los ojos mirando a ocho direcciones.
- [manual] Con Safari u otra app delante, y con el puntero en una segunda pantalla, los ojos lo siguen sin retraso visible.
- [manual] La app no pide permiso de Accesibilidad ni ningún otro.
UX:
- El movimiento es directo, sin inercia ni rebote: los ojos miran, no flotan.
Status: done (faltan las comprobaciones [manual])

### S-003 Percibir la distancia
Como usuario, acerco el puntero a los ojos y veo que bizquean; lo alejo y miran casi en paralelo.
Screens: ojos-claro
Depends: S-002
Acceptance:
- [unit] Con el puntero justo debajo y entre los dos ojos, la pupila izquierda se va a la derecha y la derecha a la izquierda (convergen).
- [unit] Con el puntero a 1.500 pt, las dos pupilas apuntan en direcciones que difieren menos de 2 grados.
- [unit] La pupila se desplaza más del centro cuanto más lejos está el puntero, hasta el tope del contorno.
- [unit] Con el puntero dentro de un ojo, su pupila queda centrada en el puntero.
- [snap] La hoja muestra el puntero cerca, a media distancia y lejos.
Status: done

### S-004 Salir desde el menú
Como usuario, hago clic en los ojos y elijo «Salir de Eyeballs».
Screens: menu
Depends: S-001
Acceptance:
- [manual] El menú tiene «Abrir al iniciar sesión», un separador y «Salir de Eyeballs» (Comando-Q).
- [manual] Al salir, los ojos desaparecen de la barra.
UX:
- Menú estándar del sistema. Verbos en infinitivo, como en macOS en español.
Status: doing (hecho; faltan las comprobaciones [manual])

### S-005 Abrir al iniciar sesión
Como usuario, marco «Abrir al iniciar sesión» en el menú y los ojos están ahí la próxima vez que enciendo el Mac.
Screens: menu
Depends: S-004
Acceptance:
- [manual] Al marcarlo, Eyeballs aparece en Ajustes del Sistema > General > Ítems de inicio.
- [manual] La marca del menú refleja el estado real, también si se cambia desde Ajustes del Sistema.
Status: doing (hecho; faltan las comprobaciones [manual])

## M2 Pulido

### S-006 Icono de la app
Como usuario, veo un icono de Eyeballs con los dos ojos en el Finder y en Ítems de inicio.
Screens: —
Acceptance:
- [manual] `Eyeballs.app` muestra el icono de los ojos en el Finder.
Status: done

## Later
- Parpadeo cada cierto tiempo.
- Reacción al clic (los ojos se abren más).

## Dropped
- Ventana de ajustes: el menú basta.
- Tamaños, colores y estilos de ojos a elegir.
- Cuentas, sincronización, analítica.
