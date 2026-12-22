# ESTADO del proyecto

Última actualización: 2026-12-20
Versión de reglas: 3 · Versión del prototipo: 0.7.4 · Motor: Godot 4.3 stable

## Último hito que funciona

**Hito 4 — Entrega para Android y PC (código fuente).** El proyecto se abre, importa, ejecuta y
prueba desde una instalación limpia de Godot 4.3. Los cuatro hitos están cubiertos en el código:

1. **Primera pelea**: Atrio de la Luna Rota, Yura e Iori contra dos guardianes, combate real,
   pacto en ambas posiciones y reinicio sin cerrar el juego.
2. **Partida completa**: tienda, economía, niveles, reserva, fusiones, bot, fases, vida, resultados
   y revancha. Yura, Iori, Sair y Rika son funcionales desde el primer hito.
3. **Contenido del prototipo**: las doce unidades, sus doce habilidades, las siete sinergias, el
   aspecto de cada evolución, los cuatro patrones de Burst y el registro de eventos.
4. **Entrega**: interacción táctil (objetivo 48 dp), guardado, pausa, sonido, perfiles gráficos y
   ajustes de exportación sin secretos.

## Funcionalidades implementadas

### Dominio (`core/`)
- Partida local contra bot, 100 de vida por bando, tablero 8 × 8, filas 4-7 para el jugador y 0-3
  para el rival.
- Economía: 6 de oro iniciales, tienda de cinco ofertas, actualización por 2, bloqueo con consumo
  al abrir, compra de 4 XP por 4 de oro, subidas encadenadas con excedente, interés
  `min(5, ⌊oro/10⌋)` antes de ingresos, +2 XP por ronda y bono de +1 al ganador.
- Probabilidades de tienda 65/30/5, 45/40/15 y 25/45/30 por nivel, con sorteo uniforme por coste.
- Reserva de ocho huecos, despliegue limitado por nivel (máximo ocho), intercambios y retorno.
- Fusiones encadenadas hasta 3★ con destino priorizado (portador del sello → desplegada → menor
  índice de reserva), conservación del sello y simulación previa de compra con reserva llena.
- Sinergias por identidades distintas: facciones 2/4 y clases 2/3, con tramo más alto alcanzado.
- Comandos con ID único, actor, ronda y fase; rechazo de duplicados, caducados e ilegales sin
  mutar el estado. Registro de comandos y eventos para repetición.
- Fases: preparación, bloqueo, combate y resolución; daño `4 + ronda + 2 × supervivientes`,
  empate a `3 + ronda`, vida mínima cero, liquidación única y final por vida en la ronda 15.
- Guardado en `user://` con versión y escritura segura (ConfigFile + JSON).

### Combate (`combat/`)
- Simulación a pasos fijos de 50 ms (20 pasos/s), tope de 900 pasos, reloj separado del render.
- Navegación BFS en cuatro direcciones, reserva de casillas con prioridad alternada por paso y ID,
  un paso cada 5 pasos y recálculo de rutas bloqueadas.
- Selección de objetivos por menos pasos para entrar en rango, menor porcentaje de vida y menor ID;
  conservación del blanco mientras sea válido y alcanzable.
- Daño `floor(bruto × 100 / (100 + armadura))` con mínimo 1; barreras ordenadas por caducidad;
  curación limitada a la vida máxima; efectos temporales que renuevan sin acumular.
- Maná: 20 por básico acertado, 10 por acción enemiga que quite vida (una vez por acción y
  receptor), habilidad prioritaria al llegar a 100 y consumo solo con objetivo válido.
- Las doce habilidades originales, incluidas zonas persistentes, aturdimiento, reducción de
  armadura, robo de vida y curación.
- Pacto del Eclipse: sello único por bando, vínculo ortogonal de facción, 20 de carga por acción
  básica conectada (una vez por acción), despertar automático al llegar a 100 si el portador vive,
  una vez por bando y combate, y cuatro patrones de Burst por clase.

### Bot (`ai/`)
- Usa los mismos comandos, costes y límites que el jugador; sin oro extra ni lectura de ofertas
  futuras. Compras limitadas por ronda, experiencia, actualización, colocación por filas
  (guardianes delante, tiradores detrás), búsqueda de pareja para el sello y registro de motivos.

### Presentación (`presentation/`, `ui/`)
- Atrio de la Luna Rota: obsidiana azul con juntas de latón, luna de porcelana partida, estandartes,
  ruinas animadas, motas de polvo y fragmentos del eclipse que se alinean al empezar el combate.
- Cámara ortográfica elevada en tres cuartos con encuadre que mantiene visibles las cuatro
  esquinas y deja libres las casillas.
- Héroes articulados procedurales con cel shading, contorno selectivo, proporciones de siete
  cabezas, armas ancladas a la mano y evolución visual por estrellas (hombrera de porcelana,
  media luna en la guarda, segunda hoja y fragmentos orbitales en Yura).
- Animación procedural: reposo, desplazamiento, ataque, habilidad, daño, caída y despertar.
- VFX: cortes, impactos, curación, barreras, aturdimiento, zonas, vínculo y despertar.
- Audio original sintetizado (compra, venta, fusión, vínculo, despertar, impacto, arco, victoria,
  derrota, ronda, error y colocación) con volumen configurable.
- Interfaz en español: franja superior (vidas, ronda, fase, reloj, oro, nivel), sinergias
  plegables, reserva, tienda con retrato/coste/clase/facción/aviso de fusión, ficha de unidad,
  pistas descartables, resultado de ronda con daño y despertares, entrenamiento y ajustes.
- Arrastrar y soltar, tocar y destino, ficha con clic derecho o toque largo, confirmación de venta
  de piezas evolucionadas, atajos configurables y respeto de áreas seguras.

### Pruebas (`tests/`)
- Ejecutor headless con código de salida distinto de cero ante cualquier fallo.
- Suites de datos, economía, fusiones, formación, pacto, combate, repetición y prueba prolongada.
- Prueba prolongada: 100 partidas bot contra bot con semillas registradas; todas terminan, ninguna
  casilla contiene dos unidades, el oro nunca es negativo y cada ronda se liquida una sola vez.
- Herramienta de captura (`tests/capture.tscn`) para verificación visual con xvfb.

## Errores conocidos

- **Binarios generados en este entorno, no instalados en dispositivo**: se instalaron las
  plantillas de exportación 4.3 y se generaron `build/windows/age-of-darkness.exe` (con su `.pck`)
  y `build/android/age-of-darkness.apk` (firmado con un almacén de depuración local, no incluido).
  El ejecutable de Windows es un PE32+ válido producido por el exportador oficial y el APK verifica
  firma y manifiesto (`com.aod.autochess`, minSdk 21) con `apksigner` y `aapt`; **no se han instalado
  ni arrancado en un dispositivo real**, que queda pendiente.
- **Rendimiento móvil no medido**: no se dispone de dispositivo ni emulador Android. Quedan
  pendientes el FPS mediano y el percentil 95 en 8 contra 8 con habilidades simultáneas.
- **Arte provisional**: los modelos son piezas estilizadas generadas en el motor. La silueta, el
  arma y la paleta distinguen a cada héroe, pero no sustituyen a modelado final.
- **Retratos generados**: los bustos de tienda son ilustraciones procedurales simples.
- **Sin música**: solo efectos de sonido; la banda sonora queda pendiente.
- **El bot no reordena piezas ya desplegadas**: coloca desde la reserva y marca el sello, pero no
  reubica unidades veteranas para mejorar sinergias.
- **El guardado se escribe al cerrar la aplicación y al cambiar de ronda**; no hay menú de pausa
  con guardado manual.

## Tareas pendientes (ordenadas)

1. Instalar y arrancar el APK ya generado en un dispositivo Android real; repetir la prueba con el
   ejecutable de Windows en un PC.
2. Medir rendimiento en Android de gama media (8 contra 8, habilidades simultáneas): FPS mediano,
   percentil 95, memoria y pausas; ajustar partículas y sombras según el perfil.
3. Sustituir los modelos provisionales por modelos finales articulados con esqueleto y animaciones
   importadas, manteniendo la interfaz de `AoDHeroView`.
4. Añadir música original y mezclar el bus de música.
5. Reordenación de piezas del bot y política de reserva de oro más fina.
6. Partidas de ocho jugadores, siete bots locales, cuarenta héroes, objetos, incursiones y PvP con
   servidor autoritativo (fuera del menú jugable hasta que funcionen).
7. Menú de pausa con guardado manual y reanudación explícita.

## Comandos realmente ejecutados y resultados

| Comando | Resultado |
| --- | --- |
| `godot --headless --path . --import` | Importación limpia sin errores; caché de clases generada |
| `godot --headless --path . --script res://tests/test_runner.gd` | **73 pruebas aprobadas, 0 fallidas** (incluye 100 partidas bot contra bot) |
| `AOD_SUITE=test_pact godot --headless --path . --script res://tests/test_runner.gd` | 9 pruebas del pacto aprobadas; despertar en el paso 37 |
| `xvfb-run godot --path . --rendering-driver opengl3 res://tests/capture.tscn` | 7 capturas reales (menú, preparación, combate, despertar, resultado) |
| `godot --headless --path . --export-debug "Windows Desktop" build/windows/age-of-darkness.exe` | Ejecutable PE32+ x86-64 generado (84 MB) con su `.pck` |
| `godot --headless --path . --export-debug "Android" build/android/age-of-darkness.apk` | APK firmado generado (48 MB), verificado con `apksigner` y `aapt` |
| Verificación desde el ZIP extraído | `--import` + suite completa: 73 aprobadas, 0 fallidas |

## Punto exacto de continuación

1. Abre el proyecto en Godot 4.3 y ejecuta `godot --headless --path . --import` seguido de
   `godot --headless --path . --script res://tests/test_runner.gd`.
2. Instala el APK generado en un dispositivo y ábrelo; si falla, revisa los ajustes de exportación
   del README (plantillas 4.3 y almacén de depuración).
3. Mide el rendimiento en el dispositivo y anota los valores en este archivo.
4. Para continuar el contenido, empieza por `data/hero_data.gd` y `combat/abilities.gd`; no hace
   falta tocar la tienda ni el simulador.

## Archivos terminados

- Núcleo: `core/defs.gd`, `core/unit.gd`, `core/shop_offer.gd`, `core/player_state.gd`,
  `core/board.gd`, `core/shop.gd`, `core/synergies.gd`, `core/fusion.gd`, `core/match_state.gd`,
  `core/commands.gd`, `core/phases.gd`, `core/replay.gd`.
- Combate: `combat/battle_unit.gd`, `combat/navigation.gd`, `combat/abilities.gd`,
  `combat/battle.gd`.
- Datos: `data/hero_data.gd`.
- Bot: `ai/bot.gd`.
- Presentación: `presentation/main.gd`, `board_view.gd`, `hero_factory.gd`, `hero_view.gd`,
  `vfx.gd`, `audio.gd`, `camera_rig.gd`, `materials.gd`.
- Interfaz: `ui/theme.gd`, `ui/hud.gd`, `ui/menu.gd`.
- Escena y shaders: `scenes/main.tscn`, `shaders/cel.gdshader`, `outline.gdshader`,
  `additive.gdshader`.
- Recursos: `audio/*.wav`, `audio/default_bus_layout.tres`, `assets/portraits/*.png`, `icon.svg`.
- Pruebas: `tests/test_runner.gd` y `tests/cases/*.gd`, más `tests/capture.gd` y
  `tests/flow_capture.gd` para verificación visual.
- Documentación: `README.md`, `ESTADO.md`, `LICENCIAS.md`, `.gitignore`, `export_presets.cfg`.

## 0.5.0 — Atrio de la Luna Rota
- Terraza 3D de obsidiana, arcos apuntados, contrafuertes, luminarias, luna fracturada y senderos exteriores; decoración sin colisiones.
- Cámara ortográfica inclinada en tres cuartos, reserva física y HUD de ocho espacios por encima de la tienda compacta.
- Tipografía DejaVu Sans (subconjunto con estrellas y caracteres españoles; licencia en assets/fonts); retratos originales y coste/facción visibles.
- El dominio de combate, economía y formación no cambia. Godot 4.3 Mobile nativo, Compatibility en la copia web; encuadre 16:9 conservado en pantallas panorámicas.

## 0.6.0 — Fortaleza de la Luna Roja

- Escenario ilustrado original separado de la interfaz y proyectado con cámara fija calibrada.
  El arte de siete cursos se remapea al tablero táctico de 8×8; la reserva conserva ocho plazas.
- HUD real con retratos de los doce héroes, botones de economía y preparación, reserva e inspector.
- Doce piezas anime 2.5D con transparencia. Yura conserva 4 fotogramas de reposo y 4 de ataque;
  los demás tienen ilustración de cuerpo entero y movimiento/reacciones por eventos.
- Partículas ambientales y efectos de combate existentes. Se evita crear geometría de personaje
  oculta para reducir carga. El reset de ronda restaura visibilidad y barras.
- Motor Godot 4.3, reglas intactas, Android horizontal y export web sin hilos.

## 0.6.1 — Encuadre táctico
- Escenario original con zoom sincronizado de cámara e ilustración (1,36 en preparación y 1,44 en combate); viewport expandido para móviles panorámicos.
- HUD adaptado al ancho y centrado de reserva, diálogos y combate; héroes ilustrados ampliados, animación de ataque, marcha y lanzamiento reforzada.
- Efecto de habilidad por evento real, sin cambios en reglas, costes, daño ni catálogo. Godot 4.3, renderizador Android Mobile y exportación web Compatibility sin hilos.

## 0.6.2 — Interfaz del comandante
- HUD propio con XP restante, oro, capacidad, vida y rival real; tienda, reserva y estadísticas táctiles legibles.
- Héroes reducidos al 75 % de 0.6.1; barras de maná de la simulación. Equipamiento identificado como pendiente, sin economía de objetos ficticia.

## 0.6.3 — Campo táctico libre
- Tienda central desplegable con cinco ilustraciones de cuerpo completo, barra de economía inferior y reserva compacta.
- Ficha temporal al mantener pulsado; selección simple sin ventanas, cierre al mover y captura global de liberación del arrastre. Sinergias plegadas, tipografía reforzada y viewport web con soporte de pantalla y recortes. Conserva reglas y arte.

## 0.6.4 — Forja del Eclipse
- Ronda en una sola línea, reserva HUD exclusiva, anclaje de sprites al suelo, estrellas, barras y etiquetas de daño.
- Velocidad ×1/×2 en combate; vínculo sigue las posiciones interpoladas, sin anillos de unidades caídas.
- Forja: selecciona héroe y abre Equipo. Cada componente cuesta 2 oro, dos combinan en seis recetas. Retirar devuelve 1 oro por pieza; las fusiones conservan dos componentes y reembolsan el excedente. Filo del Ocaso añade un crítico cada cuatro básicos. El resto modifica vida, armadura, maná o ataque.
- Las ilustraciones existentes se reutilizan: Yura tiene fotogramas propios; los demás usan poses animadas por clase, VFX y arma/aura de despertar, no nuevas hojas de animación completas.

## 0.6.5 — Atrio de piedra lunar

- Suelo continuo de losas irregulares sobre la ilustración original; se conserva el sello lunar y el entorno anime.
- Superficie ampliada hasta la antigua fila ornamental (512/810 px de ancho y 391 px de profundidad en la referencia); tablero lógico inalterado de 64 casillas, líneas visibles exclusivamente durante selección/arrastre en preparación.
- Sombras de contacto suaves, cámara recalibrada en paisaje 16:9, 20:9 y 21:9; reserva y HUD permanecen separados del campo.
- No se modifican reglas, economía, IA, Pacto del Eclipse, Despertar ni Forja de 0.6.4.
- Pruebas automatizadas: 196 reglas/recursos, 426 viewport, 105 HUD. Validación web táctil con Chromium, sin sustituir la prueba física Android.

## 0.6.6 — Altar de invocación

- Cinco pedestales interactivos singulares directamente sobre la arena, sin fondo rectangular ni tarjetas. Nombres, oro, facción/clase y copias siguen visibles; la tienda oculta temporalmente las vistas de la formación y las restaura al salir.
- Reserva integrada sobre el frente de la fortaleza con el mismo arte de cuerpo completo, selección y pulsación prolongada. No duplica unidades ni altera la formación.
- Animación de espera con fotogramas existentes de Yura y respiración suave para los demás; color y aura de plataforma según coste real. Pulsar un pedestal emite la misma compra validada.
- Iconos originales de heráldica y componentes, controles con bordes redondeados y acabado de latón, críticos con anillo de impacto y evolución visual por estrellas (anillo dorado, violeta y órbita).
- Se conservan arena, 64 casillas, datos, economía, Pacto, Despertar, Forja, IA y exportaciones. Prueba visual en Chromium táctil; no implica validación de rendimiento en móvil físico.

## 0.7.0 — Yura, piloto tridimensional

- Yura usa una malla tridimensional original de una superficie con colores por vértice, materiales cel de tres bandas compatibles con WebGL 2 y 19 huesos de animación (caderas, tronco, cabeza, brazos, manos, piernas, cabello y capa).
- Diseño inspirado en el arte original del proyecto: cabello rojo con mechón blanco, cola alta, coraza oscura con detalles de plata y latón, tabardo carmesí y sable curvo. Las estrellas 2 y 3 agregan piezas de armadura, diadema y cambios de espada; Despertar modifica armadura, cristales y longitud visible del sable.
- Malla compartida por combinación de estrellas y Despertar; cada unidad posee su propio esqueleto. Una vista 3D transparente por rango visible se comparte entre todas las ofertas y reservas. Perfil bajo usa el sprite original y mantiene la misma simulación.
- Poses procedurales articuladas de espera, marcha, ataque, lanzamiento, impacto, Despertar y caída. Se respetan la duración de eventos, x1/x2, selección y las reglas de combate. El suelo ilustrado conserva sombras de contacto.
- El resultado es un primer modelo estilizado de baja geometría, no una escultura comercial: pesos rígidos por segmento, sin texturas faciales pintadas de alta resolución ni animaciones capturadas. Los otros once héroes mantienen su arte 2.5D.
- 206 comprobaciones de reglas/recursos, 426 de encuadre, 117 de HUD; validación táctil en navegador. No se ha probado en un teléfono físico.


## 0.7.1 — Arena panorámica y dirección artística
- Separación horizontal de las 64 casillas +26%, cámara +4.6% en preparación y +6.3% en combate; ampliación proyectada sin agrandar los héroes. El fondo y la selección usan la misma transformación.
- Héroes del campo -25% en escala, HP/maná/estrellas y hitbox ajustados. Tienda y reserva más separadas, nombres y precios más grandes.
- Yura ilustrada 2.5D por defecto; el modelo tridimensional se puede activar en Ajustes > Yura 3D experimental (perfiles alto/medio). La capa continua está ponderada entre dos huesos, con forro rojo, ribete y ondulación. No es una malla esculpida comercial; se conserva el estilo ilustrado hasta obtener un modelo de mayor calidad.
- Conserva las reglas, equipamiento, Pacto del Eclipse, exportación y recursos originales.


## 0.7.2–0.7.4 — Equipos, Forja y Resonancia
- Círculos y etiquetas de bando persistentes (aliados azules, rivales rojos, opción azul/ámbar), HP verde/rojo, maná azul, estados, selección dorada y dirección/alcance planificado. Sombras de contacto dinámicas; no sombras 3D en el fondo pintado.
- Forja independiente con nueve objetos, seis recetas de componentes existentes y tres espacios por héroe. Se compra directamente para un héroe elegido de arena/reserva; sin inventario libre por ahora. Precios 2–8 de oro, devolución de mitad redondeada abajo y una sola receta activa por pieza. Rarezas y límites reales, incluidos en bot y persistencia.
- Resonancia: nueve combinaciones elementales. Parejas ortogonales de la formación inicial, prioridad UID determinista, una pareja por héroe, dos acciones acertadas por miembro, ambos vivos y sin aturdimiento; una activación por pareja por ronda. No consume el Pacto y no requiere que ambos sigan juntos al moverse. Efectos reales de daño, quemadura, debilitamiento, congelación, curación y barreras. VFX procedurales sincronizados, no animaciones cinemáticas nuevas esculpidas.
- Daño a vida, daño recibido y curación efectivos; MVP por daño+curación, desempate por UID, retrato y presentación del resultado. Conserva recursos anime, caja de tienda abierta, reserva, arena 0.7.1 y Yura 3D experimental.
- Se prueban las nueve combinaciones, adyacencia, carga, límite, muerte, estadísticas y economía en Godot 4.3. Balance inicial, pendiente de jugadores reales y Android físico.

## 0.8.0 — animación esquelética de los doce héroes

- 12 escenas glTF con malla anatómica, skinning, esqueleto y siete clips: reposo, locomoción, ataque, habilidad, reacción, caída y Despertar. Sin sprites móviles como personajes del campo, tienda o reserva.
- Huesos secundarios de pelo (cuando es visible), capa y dobladillo; armas deformadas por el hueso de la mano. Los cascos/capuchas ocultan el pelo.
- Hombrera de evolución y capa del Eclipse, cambios de material y clips de Despertar; efectos de habilidad con trazos de energía texturizados. Los clips se reutilizan y adaptan por arma; no son doce coreografías originales capturadas.
- Mecánicas de 0.7.4 sin cambios. Los perfiles gráficos conservan el modelo 3D. Los retratos de interfaz son ilustraciones estáticas.
- Modelos optimizados para navegador: texturas de hasta 256 px, reducción de mallas y animaciones, previews compartidas por héroe/estrella. No se verificó FPS en un dispositivo Android físico.
- Ver LICENCIAS.md para atribuciones y condiciones.
