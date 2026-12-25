# Cómo instalar Eyeballs

Eyeballs pone dos ojos en la barra de menús del Mac que siguen al puntero.
Necesita macOS 26 o posterior.

## 1. Copiar la app

1. Abra `Eyeballs.dmg` con doble clic.
2. Arrastre **Eyeballs** sobre la carpeta **Aplicaciones**.
3. Expulse el disco «Eyeballs» desde el Finder.

## 2. Abrirla la primera vez

Eyeballs no pasa por la App Store ni por la revisión de Apple, así que macOS
la bloquea la primera vez. Solo hay que autorizarla una vez.

1. Abra **Eyeballs** desde Aplicaciones. Aparecerá un aviso que dice que
   Apple no ha podido verificar que la app no contenga software malicioso.
   Pulse **Aceptar** (no «Trasladar a la papelera»).
2. Abra **Ajustes del Sistema > Privacidad y seguridad**.
3. Baje hasta el apartado **Seguridad**. Verá el texto «Se ha bloqueado
   "Eyeballs" para proteger el Mac». Pulse **Abrir igualmente**.
4. Confirme con **Abrir igualmente** y escriba su contraseña del Mac o use
   Touch ID.

Los ojos aparecen en la barra de menús, cerca del reloj.
A partir de ahora la app se abre con normalidad.

El botón «Abrir igualmente» solo está disponible durante una hora después
de intentar abrir la app. Si ya no aparece, repita el paso 1.

### Alternativa con Terminal

Si prefiere no pasar por Ajustes del Sistema, abra Terminal y pegue esta
línea después de copiar la app a Aplicaciones:

```bash
xattr -dr com.apple.quarantine /Applications/Eyeballs.app
```

Quita la marca que macOS pone a lo descargado de internet. Después la app
se abre con doble clic.

## 3. Usarla

- Los ojos siguen al puntero sin hacer nada más. No piden ningún permiso.
- Parpadean solos y a veces reaccionan a cómo mueve el ratón: un tirón brusco, vueltas, acercarse muy despacio o dejarlo quieto un buen rato.
- Se puede jugar con ellos. Pruebe a hacerles clic, una vez o muchas; a pasarles la rueda del ratón por encima; a dejar el puntero sobre uno de los dos; a llegar deprisa y frenar encima; a pasearles un archivo por delante; a ir despacio de un ojo al otro, o a pulsar la tecla Opción con el puntero cerca. No siempre responden lo mismo.
- **El menú se abre con clic derecho** sobre los ojos. También con Control y clic, o manteniendo pulsado. Desde ahí se elige **Acerca de Eyeballs**, **Abrir al iniciar sesión** o **Salir de Eyeballs**.
- Para cambiarlos de sitio en la barra, mantenga pulsada la tecla Comando y
  arrástrelos.

## 4. Actualizarla

Desde la versión 0.5, Eyeballs se actualiza sola: una vez al día mira si hay
una versión nueva y la ofrece. No hace falta volver a descargar el DMG ni
repetir el paso 2. Para buscarla en el momento, abra **Acerca de Eyeballs**
en el menú y pulse **Buscar actualizaciones**. Ahí mismo se puede quitar la
búsqueda automática.

## Desinstalar

Salga de Eyeballs desde su menú (clic derecho sobre los ojos) y arrastre la app de Aplicaciones a la
papelera.

## Por qué sale el aviso

macOS solo abre sin preguntar las apps que su autor ha enviado a Apple para
que las revise, y eso exige una cuenta de desarrollador de pago. Eyeballs
no la tiene. El aviso no significa que macOS haya encontrado un problema en
la app: significa que Apple no la ha visto.
