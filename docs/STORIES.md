# Historias de Eyeballs

Páginas de snapshot (`tools/snap.sh`): `ojos-claro` y `ojos-oscuro`, una hoja con los ojos mirando a varios puntos sobre barra clara y oscura. El menú se comprueba a mano.

## M1 Los ojos miran

### S-001 Ver los ojos en la barra de menús
Como usuario, abro Eyeballs y veo dos ojos en la zona derecha de la barra de menús; no aparece ventana ni icono en el Dock.
Screens: ojos-claro, ojos-oscuro
Acceptance:
- [snap] Dos ojos como los del dibujo de referencia: contorno grueso, esclerótica blanca, pupila negra con brillo blanco arriba a la derecha.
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

### S-009 Los ojos se toman con humor que se les haga bizquear, hasta que se cansan
Como usuario, paso el puntero entre los ojos una y otra vez y se ríen, se alegran, bizquean o me miran de reojo; solo si no paro fruncen el ceño unos segundos.
Acceptance:
- [unit] Desde la segunda entrada a menos de 16 pt del punto entre los ojos en 12 s, cada una recibe una respuesta afable distinta (risa, alegría, bizquera, ceja levantada). Solo la sexta da enfado con rencor, unos 4 s, y pincharles mientras tanto no lo alarga. Una sola entrada no hace nada.
- [unit] Tras un rencor hay 45 s de tregua: ni pinchazos ni toques vuelven a enfadarlos.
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

### S-013 Los ojos guiñan al abrirse el menú
Como usuario, abro el menú de los ojos y me guiñan.
Acceptance:
- [unit] El guiño dura medio segundo y cierra solo el ojo derecho.
- [snap] Un ojo abierto y el otro como línea fina.
- [manual] Se ve al abrir el menú.
Status: done (falta la comprobación [manual]). Desde S-018 el menú ya no se abre con un clic normal.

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

## M4 Juego

Lo que el usuario hace sobre los propios ojos. Nada de esto tiene pausa: repetir el gesto cambia la respuesta. Cada gesto tiene además una respuesta rara, que sale una de cada ocho veces. Los números están en `MoodEngine.Tuning`.

### S-018 Un clic juega y el menú se abre de otra forma
Como usuario, hago clic en los ojos para jugar con ellos, y abro el menú con clic derecho, Control y clic, o manteniendo pulsado.
Acceptance:
- [selftest] `EYEBALLS_SELFTEST=1`: un clic llega a los ojos y no abre el menú; clic derecho, Control-clic y pulsación larga (0,45 s) lo abren.
- [manual] Comando y arrastrar sigue moviendo los ojos por la barra.
- [manual] VoiceOver abre el menú al pulsar el elemento.
Status: done (faltan las comprobaciones [manual])

### S-019 Los ojos responden a los toques y se cansan
Como usuario, hago clic en los ojos y parpadean del susto o me guiñan; si insisto se ríen, luego se enfadan, y si sigo se hacen los dormidos.
Acceptance:
- [unit] Un toque da parpadeo de susto o guiño; rara vez guiñan el otro ojo.
- [unit] El tercer toque seguido (menos de 4 s entre uno y otro) da risa y el cuarto una ceja levantada; el quinto, enfado con rencor; el sexto, se hacen los dormidos, abren un ojo para comprobar y lo vuelven a cerrar. Un toque mientras tanto solo consigue que un ojo se asome.
- [unit] Toques espaciados nunca enfadan.
- [snap] Susto, un ojo que comprueba, guiño con el otro ojo.
- [manual] Se ve al hacer clic varias veces.
Status: done (falta la comprobación [manual])

### S-020 Los ojos se ríen con las cosquillas
Como usuario, paso la rueda del ratón sobre los ojos y se ríen; si sigo, lloran de risa y acaban mareados.
Acceptance:
- [unit] La risa dura hasta 0,7 s después del último giro; a los 2,5 s seguidos hay lágrimas; tras 5,5 s quedan mareados.
- [unit] Rara vez aguantan la risa hasta dos segundos y luego estallan.
- [snap] Risa, llanto de risa en dos momentos, aguantando la risa.
- [manual] Se ve con la rueda y con el trackpad.
Status: done (falta la comprobación [manual])

### S-021 Tapar un ojo lo cierra
Como usuario, dejo el puntero quieto sobre un ojo y ese ojo se cierra mientras el otro me mira de reojo.
Acceptance:
- [unit] 0,8 s a menos de 7 pt del centro de un ojo lo cierra; a los 4 s se cierran los dos; al irse, vuelven.
- [unit] Rara vez el ojo tapado se asoma por debajo del párpado. Un clic no cuenta como tapar.
- [snap] Cada ojo tapado, el que se asoma y los dos resignados.
- [manual] Se ve al dejar el puntero sobre un ojo.
Status: done (falta la comprobación [manual])

### S-022 Llegar deprisa los asusta, pero solo una vez
Como usuario, lanzo el puntero contra los ojos y freno encima: se encogen y abren primero un ojo. Si lo repito, me miran con cara de «otra vez».
Acceptance:
- [unit] 450 pt en 0,3 s acabando parado a menos de 26 pt da susto y un ojo que comprueba. Pasar de largo no.
- [unit] Un segundo susto antes de 20 s da suficiencia y una mirada a cámara. Rara vez se quedan bizcos.
- [snap] Bizcos.
- [manual] Se ve al llegar deprisa.
Status: done (falta la comprobación [manual])

### S-023 Un archivo que pasa por delante los tienta
Como usuario, arrastro un archivo sobre los ojos y lo siguen con las pupilas enormes; cuando me lo llevo, lo miran con pena.
Acceptance:
- [unit] Mientras dura el arrastre sobre ellos, tentados; al acabar, pena durante 2,5 s.
- [snap] Tentados y pena.
- [manual] Se ve al arrastrar un archivo desde el Finder. Los ojos no aceptan lo que se suelta.
Status: done (falta la comprobación [manual]; es el único gesto sin prueba automática de que el arrastre llega a la vista)

### S-024 El péndulo los hipnotiza
Como usuario, paso el puntero despacio de un ojo al otro varias veces y se quedan hipnotizados hasta dormirse.
Acceptance:
- [unit] Tres vaivenes lentos (más de 0,3 s cada uno) los hipnotizan; seis los duermen 3 s. Un meneo rápido no cuenta.
- [unit] Rara vez un ojo se queda atrás.
- [snap] Hipnotizados y un ojo que se queda.
- [manual] Se ve al ir y venir despacio.
Status: done (falta la comprobación [manual])

### S-025 Con la tecla Opción, los ojos miran al usuario
Como usuario, pulso Opción con el puntero cerca de los ojos y dejan el puntero para mirarme a mí.
Acceptance:
- [unit] Con Opción pulsada y el puntero a menos de 150 pt miran al frente, como mucho 4 s. Lejos, nada. Rara vez levantan un párpado.
- [snap] Le miran e incrédulos.
- [manual] Se ve al pulsar Opción.
Status: done (falta la comprobación [manual])

### S-026 Los ojos tienen carácter
Como usuario, noto que los ojos guardan rencor tras un enfado, miran a cámara después de una gracia y de vez en cuando desobedecen.
Acceptance:
- [unit] Tras el enfado miran al lado contrario, comprueban de reojo y vuelven a apartar la mirada.
- [unit] Cada pocos minutos, con el puntero lejos, un ojo se queda atrás o los dos miran al revés durante 0,7 s.
- [snap] Rencor hacia cada lado, a cámara, un ojo que se queda, miran al revés.
- [manual] Se nota con el uso.
Status: done (falta la comprobación [manual])

### S-027 Las versiones nuevas llegan solas
Como usuario, recibo las versiones nuevas sin volver a la web, y puedo buscarlas cuando quiera.
Acceptance:
- [self] El menú tiene «Acerca de Eyeballs», que abre una ventana con la versión; Escape la cierra.
- [snap] La ventana en claro, en oscuro y con una versión nueva esperando.
- [self] `tools/test_update.sh`: una copia antigua encuentra la nueva, comprueba su firma, la instala y se vuelve a abrir, firmada ad hoc y con certificado. Con `TAMPER=1`, un archivo alterado se rechaza.
- [manual] Con la 0.5 instalada desde la web en otro Mac, llega la siguiente versión.
UX:
- Flow: clic derecho > Acerca de Eyeballs -> Buscar actualizaciones -> Instalar -> se vuelve a abrir. Escape o Comando-W cierran.
- Surface: ventana propia, la de costumbre en macOS para «Acerca de».
- States: sin novedades, solo la versión; con una versión esperando, «Ya está lista la versión 0.6.», el botón dice «Actualizar…» y el menú lleva un distintivo. Los errores los explica Sparkle.
- Access: Retorno pulsa el botón; VoiceOver lee los mismos textos.
Status: done (falta la comprobación [manual])

## Later

## Dropped
- Ventana de ajustes: el menú basta.
- Tamaños, colores y estilos de ojos a elegir.
- Cuentas, sincronización, analítica.
