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

## M3 Vida

Páginas de snapshot: las dos filas inferiores de `ojos-claro` y `ojos-oscuro`.

### S-007 Los ojos parpadean
Como usuario, veo que los ojos parpadean de vez en cuando, como los de una persona.
Acceptance:
- [unit] Entre parpadeos pasan de 5 a 14 segundos (la mitad de frecuencia que una persona, a petición de Sergio); a veces hay dos seguidos.
- [unit] Un parpadeo dura menos de 0,3 segundos y llega a cerrar el ojo.
- [snap] La hoja muestra el parpadeo a medias y el ojo cerrado como una línea fina.
- [manual] El parpadeo se ve en la barra con el puntero quieto.
Status: done

### S-008 Los ojos se asombran con un movimiento brusco
Como usuario, doy un tirón rápido al ratón y los ojos se abren más durante un segundo.
Acceptance:
- [unit] 700 pt recorridos en un cuarto de segundo dan asombro durante 1,3 s; después vuelven a la calma.
- [unit] Un movimiento lento no cambia nada. El asombro no se repite antes de 15 s.
- [snap] Ojos algo más grandes y pupilas más pequeñas.
- [manual] Se ve al dar un tirón al ratón.
Status: done (falta la comprobación [manual])

### S-009 Los ojos se enfadan si se les hace bizquear
Como usuario, llevo el puntero entre los ojos dos veces seguidas y fruncen el ceño unos segundos.
Acceptance:
- [unit] Dos entradas a menos de 16 pt del punto entre los ojos en 10 s dan enfado durante 4 s. Una sola no.
- [unit] Quedarse encima moviendo el puntero cuenta como una sola entrada.
- [snap] Párpados superiores inclinados hacia dentro.
- [manual] Se ve al pasar el puntero dos veces por los ojos.
Status: done (falta la comprobación [manual])

### S-010 Los ojos miran con suficiencia si se agita el ratón
Como usuario, agito el ratón de lado a lado y los ojos entornan los párpados, poco impresionados.
Acceptance:
- [unit] Cuatro cambios de sentido en 1,2 s dan suficiencia durante 3,5 s. No se repite antes de 30 s.
- [snap] Párpados a media altura, rectos.
- [manual] Se ve al agitar el ratón.
Status: done (falta la comprobación [manual])

### S-011 Los ojos se duermen si no se usa el ratón
Como usuario, dejo el ratón quieto y los ojos se van cerrando; al moverlo, despiertan.
Acceptance:
- [unit] Un minuto sin mover el puntero da sueño; tres minutos, dormido. Cualquier movimiento los despierta.
- [snap] Párpados caídos en sueño; línea fina en dormido.
- [manual] Se ve tras un minuto y tras tres minutos sin tocar el ratón.
Status: done (falta la comprobación [manual])

### S-012 Los ojos aparecen junto al reloj
Como usuario de un MacBook con muesca, abro Eyeballs por primera vez y veo los ojos, no quedan tapados por la muesca.
Acceptance:
- [manual] En la primera apertura los ojos salen cerca del reloj. `EYEBALLS_REPORT=1` imprime su posición y si son visibles.
- [manual] Si el usuario los arrastra con Comando, se quedan donde los deja.
Status: done (falta comprobar el arrastre)

### S-013 Los ojos guiñan al hacer clic
Como usuario, hago clic en los ojos para abrir el menú y me guiñan.
Acceptance:
- [unit] El guiño dura medio segundo y cierra solo el ojo derecho.
- [snap] Un ojo abierto y el otro como línea fina.
- [manual] Se ve al abrir el menú.
Status: done (falta la comprobación [manual])

### S-014 Los ojos se alegran al despertar
Como usuario, muevo el ratón después de que los ojos se hayan dormido y sonríen un par de segundos.
Acceptance:
- [unit] El primer movimiento tras estar dormidos da alegría durante 2,5 s; después, calma.
- [snap] Párpado inferior en arco y pupilas mirando al frente.
- [manual] Se ve al volver tras tres minutos sin tocar el ratón.
Status: done (falta la comprobación [manual])

### S-015 Los ojos se marean si el ratón da vueltas
Como usuario, hago círculos con el ratón y las pupilas giran descoordinadas un momento.
Acceptance:
- [unit] Dos vueltas en 3 s dan mareo durante 2,5 s, y no suficiencia. Agitar de lado a lado no marea. No se repite antes de 30 s.
- [unit] Las pupilas giran en sentidos opuestos sin salirse del contorno.
- [snap] Dos momentos del mareo.
- [manual] Se ve al hacer círculos.
Status: done (falta la comprobación [manual])

### S-016 Los ojos apartan la mirada si se les mira fijamente
Como usuario, dejo el puntero quieto sobre los ojos y, a los tres segundos, miran hacia otro lado.
Acceptance:
- [unit] Tres segundos a menos de 22 pt dan timidez durante 4 s. No se repite antes de 20 s.
- [snap] Pupilas hacia un lado y párpados algo bajados.
- [manual] Se ve al dejar el puntero encima.
Status: done (falta la comprobación [manual])

### S-017 Los ojos desconfían si el puntero se acerca despacio
Como usuario, acerco el puntero muy despacio a los ojos y uno de ellos se entorna.
Acceptance:
- [unit] Acercarse 30 pt en un segundo, a menos de 400 pt/s, hasta quedar a entre 40 y 110 pt, da escepticismo durante 3 s. Llegar deprisa no. No se repite antes de 30 s.
- [snap] Un ojo entornado y el otro algo más abierto.
- [manual] Se ve al acercarse despacio.
Status: done (falta la comprobación [manual])

## Later
- Reacción al clic (los ojos se abren más).

## Dropped
- Ventana de ajustes: el menú basta.
- Tamaños, colores y estilos de ojos a elegir.
- Cuentas, sincronización, analítica.
