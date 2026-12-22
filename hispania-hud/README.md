# HISPANIA HUD 2.0 — recurso único

Este paquete contiene **un solo recurso**: `hispania-hud`. El chat, el HUD y el velocímetro están dentro de la misma carpeta, comparten una única página NUI y se inician con un único `ensure`.

## Instalación
1. Copia la carpeta `hispania-hud` en `resources/`.
2. Desactiva/elimina los `ensure chat`, `ensure hispania-speedometer` y el antiguo `ensure hispania-hud` (no dejes copias antiguas activas).
3. En `server.cfg`, deja únicamente `ensure hispania-hud`.
4. Reinicia el servidor.

## Controles y comandos
- `ENTER`: abre el chat.
- `ESC`: cierra el chat.
- `/ooc`, `/me`, `/do`, `/try`, `/tweet`, `/med`: canales básicos.
- `/hud`: muestra/oculta el HUD.

## Integración de datos
Se conservan los exports del HUD original: `setCash`, `addCash`, `getCash`, `setBank`, `addBank`, `getBank`, `setFood`, `addFood`, `setThirst`, `addThirst`, `setConcentration`, `addConcentration`, `setCharacter`, `getData` y `resetPlayer`.

## Importante
El ZIP de origen no incluía un cliente de chat NUI: su recurso `chat` solo emitía mensajes de conexión/salida/muerte al chat nativo. Esta versión incorpora una interfaz de chat y un relay de mensajes básico en el mismo recurso. El sistema de jugadores, dinero y necesidades depende de los exports/eventos de tu framework. La compatibilidad de natives y el binding de tecla `RETURN` deben probarse en tu build concreto de VI:MP; no se ha ejecutado en un servidor VI:MP real desde este entorno.


## Ajustes de esta revision
- `/hud` abre el menu para activar/desactivar piezas y cambiar sus colores.
- `/hudtoggle` oculta o muestra toda la interfaz.
- Se elimina la columna duplicada de indicadores y el contador de jugadores.
- El radar intenta ocultarse a pie y mostrarse al entrar en un vehiculo.
- Hambre y sed bajan automaticamente cada 5 minutos; los valores viven en memoria y se reinician al reiniciar el servidor.
- La resistencia usa la native `GetPlayerSprintStaminaRemaining` si esta disponible y un estimador de sprint como respaldo.

### Ocultar el HUD nativo de VI:MP / GTA VI
En `server.cfg` agrega estas convars (VI:MP las documenta como opciones del servidor):
```cfg
setr vimp_builtin_ui off
setr vimp_game_hud off
setr vimp_game_notifications off
setr vimp_game_progress off
```
No se desactiva `vimp_game_navigation` porque eso tambien elimina la navegacion/minimapa que quieres mostrar al conducir.

Nota: la visibilidad del radar depende de que la build de VI:MP exponga `DisplayRadar`; la llamada esta protegida con `pcall`. La comprobacion final debe hacerse dentro del cliente VI:MP.


## Ajustes de esta revision
- `/hud` abre el menu para activar/desactivar piezas y cambiar sus colores.
- `/hudtoggle` oculta o muestra toda la interfaz.
- Se elimina la columna duplicada de indicadores y el contador de jugadores.
- El radar intenta ocultarse a pie y mostrarse al entrar en un vehiculo.
- Hambre y sed bajan automaticamente cada 5 minutos; los valores viven en memoria y se reinician al reiniciar el servidor.
- La resistencia usa la native `GetPlayerSprintStaminaRemaining` si esta disponible y un estimador de sprint como respaldo.

### Ocultar el HUD nativo de VI:MP / GTA VI
En `server.cfg` agrega estas convars (VI:MP las documenta como opciones del servidor):
```cfg
setr vimp_builtin_ui off
setr vimp_game_hud off
setr vimp_game_notifications off
setr vimp_game_progress off
```
No se desactiva `vimp_game_navigation` porque eso tambien elimina la navegacion/minimapa que quieres mostrar al conducir.

Nota: la visibilidad del radar depende de que la build de VI:MP exponga `DisplayRadar`; la llamada esta protegida con `pcall`. La comprobacion final debe hacerse dentro del cliente VI:MP.


## V4: cabecera, GPS y velocimetro
- Nombre/ID/dinero/banco y fecha/hora se integran en una sola cabecera transparente.
- El radar se solicita oculto a pie y visible en vehiculo mediante `DisplayRadar`; la posicion del bloque de localizacion se desplaza a la derecha mientras se esta dentro de un vehiculo para no tapar el minimapa.
- El velocimetro usa lecturas protegidas (`pcall`) y se oculta al salir del vehiculo. La deteccion se basa en las natives de vehiculo expuestas por la build instalada.
- Ya no se usa el nickname de la cuenta como nombre IC. El HUD espera a que el framework informe el nombre del personaje.

### Conectar nombre del personaje
Cuando el sistema de personajes termine de cargar/crear el personaje, desde el servidor llama:
```lua
exports['hispania-hud']:setCharacter(source, nombre .. ' ' .. apellido, idPersonaje)
```
Este paso es necesario para mostrar el nombre IC real. Sin integrar el evento/export de tu framework, el HUD mostrara `Personaje sin cargar` en vez de inventar un nombre.

## Consola del chat
En `server.cfg`:
```cfg
setr vimp_ui_chat off                      # quita el chat de VI:MP (evita mensajes dobles)
add_ace group.admin hispania.console allow # ver errores de scripts en el chat
# comandos start/stop/restart/ensure/refresh desde el chat
add_ace group.admin command.restart allow
add_ace resource.hispania-hud command.restart allow
# (repite las dos lineas para start, stop, ensure y refresh)
```
Los mensajes automaticos se editan en `Config.Announcements` (config.lua).
