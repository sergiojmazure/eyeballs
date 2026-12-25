# Eyeballs

Dos ojos en la barra de menús del Mac que siguen al ratón allá donde esté. Para Sergio, por gusto.

Bundle id: `com.sergio.eyeballs`.

## Replaces
Nada. Es un adorno vivo en la barra de menús (heredero de `xeyes`).

## Main jobs
1. Mostrar dos ojos en la zona derecha de la barra de menús, siempre visibles.
2. Mover las pupilas hacia el puntero en todo momento, esté la app que esté delante y en cualquier pantalla, sin que el usuario haga nada.
3. Dar sensación de profundidad: cada ojo apunta por su cuenta, así que convergen (bizquean) cuando el puntero está cerca y miran casi en paralelo cuando está lejos; la pupila se desplaza más cuanto más lejos está el puntero.

4. Dar vida sin distraer: parpadean a ritmo humano y, de vez en cuando, reaccionan a cómo se mueve el ratón (asombro, enfado, suficiencia, mareo, timidez, escepticismo, alegría, guiño, sueño). Los cambios son pequeños y vuelven solos a la calma.

## Data
Ninguna. Solo una preferencia: abrir al iniciar sesión (sí/no).

## Shape
Solo barra de menús (sin ventana ni icono en el Dock), macOS 26 o posterior.
Sin datos. Funciona sin conexión; solo la usa para buscar versiones nuevas (desde la 0.5). Sin cuentas.
Clic en los ojos: juegan. Clic derecho, Control-clic o pulsación larga: menú con «Abrir al iniciar sesión» y «Salir».

## System hooks
Elemento de barra de menús (`NSStatusItem`). Posición global del puntero leída con `NSEvent.mouseLocation`, que no pide permisos de Accesibilidad. Inicio de sesión con `SMAppService`.

## Reference
Un dibujo de referencia que eligió Sergio (`docs/reference/ojos.jpg`, fuera del repositorio). Dos círculos con contorno negro grueso, esclerótica blanca, pupila negra y un brillo blanco arriba a la derecha de la pupila.

## Look
Propio: los ojos del dibujo de referencia, redibujados en vector a la altura de la barra (unos 18 pt). En barra oscura el contorno pasa a claro para que se sigan viendo; la esclerótica es siempre blanca y la pupila negra. Decidido por el agente.

## Not in version one
- Elegir tamaño, color o estilo de los ojos.
- Ventana de ajustes.
