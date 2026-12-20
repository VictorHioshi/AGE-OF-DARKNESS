# Age of Darkness: Auto Chess

Estrategia automática de fantasía oscura anime para Android y PC, construida con **Godot 4.3**.
El prototipo jugable es el **Duelo del Eclipse**: un tablero de 8 × 8, doce héroes originales,
tres facciones, cuatro clases, tienda, reserva, fusiones, sinergias y el **Pacto del Eclipse**
con su **Awakening Burst**.

> Estado: prototipo completo del hito 4 con arte provisional generado en el propio motor.
> Los modelos 3D son piezas estilizadas articuladas, sustituibles sin tocar estadísticas ni IA.

---

## Requisitos

| Necesario | Versión |
| --- | --- |
| Godot Engine (editor completo) | **4.3 stable** (probado con `4.3.stable.official.77dcf97d8`) |
| Sistema operativo para desarrollar | Linux, Windows o macOS |
| Opcional para capturas | `xvfb-run` (Linux) |

El proyecto no usa dependencias externas ni addons de terceros. Todos los recursos
(modelos, retratos, sonidos y shaders) son originales y se generan con scripts incluidos.

---

## Abrir y ejecutar

1. Instala Godot 4.3 stable desde <https://godotengine.org/download/archive/4.3-stable/>.
2. Abre Godot, pulsa **Importar** y selecciona la carpeta `AGE-OF-DARKNESS` (la que contiene `project.godot`).
   La primera apertura importa los recursos y crea la caché `.godot/` (ignorada por git).
3. Pulsa **F5** (o el botón de ejecutar) para arrancar la escena principal `res://scenes/main.tscn`.

Desde terminal, con Godot en el PATH:

```bash
cd AGE-OF-DARKNESS
godot --path .            # abre el editor
godot --path . --editor   # idem, explícito
```

El juego arranca en el **menú principal**:

- **Nueva partida**: Duelo del Eclipse contra el bot, 100 de vida por bando, hasta 15 rondas.
- **Entrenamiento**: escenario reproducible «Dos hojas bajo la luna» con semilla, repetición y
  visualización de alcance.
- **Ajustes**: volumen, reducción de destellos, vibración, perfil gráfico y atajos de PC.
- **Salir**: cierra el juego (se oculta automáticamente en Android).

---

## Controles

| Acción | PC | Android |
| --- | --- | --- |
| Comprar oferta | Clic en la carta de la tienda | Toque en la carta |
| Desplegar / mover | Arrastrar y soltar, o seleccionar y luego tocar destino | Arrastrar y soltar, o tocar y luego destino |
| Intercambiar | Soltar sobre una casilla propia ocupada | Igual |
| Volver a reserva | Arrastrar a la reserva o botón «A reserva» | Igual |
| Ficha de unidad | Clic derecho o toque largo | Toque largo |
| Vender | Botón «Vender» de la ficha (pide confirmar si tiene 2★ o más) | Igual |
| Marcar sello | Botón «Marcar sello» de la ficha de una unidad desplegada | Igual |
| Actualizar tienda | `R` (configurable) o botón | Botón |
| Comprar experiencia | `X` o botón | Botón |
| Bloquear tienda | `L` o botón | Botón |
| Marcar listo | `Espacio` o botón | Botón |
| Ver alcance | Casilla «Ver alcance» del panel de entrenamiento | Igual |

Los atajos se reconfiguran en **Ajustes → Atajos de PC** y se guardan en `user://settings.cfg`.

---

## Cómo se juega

1. **Preparación** (35 s, o sin reloj en entrenamiento): compra hasta cinco ofertas, sube de nivel,
   despliega hasta tu nivel y marca un sello del pacto. El bot prepara su bando con los mismos
   comandos y límites que tú.
2. **Bloqueo**: se congelan sinergias y vínculos, y se crea una copia independiente para la pelea.
   Las bajas de la copia nunca modifican tus piezas compradas.
3. **Combate**: 45 s como máximo (900 pasos de 50 ms). Gana el último bando con unidades vivas;
   si ambos quedan vacíos o se agota el tiempo, hay empate.
4. **Resolución**: el perdedor recibe `4 + ronda + 2 × supervivientes enemigos`. En empate ambos
   reciben `3 + ronda`. Al terminar la ronda 15 gana quien conserve más vida.
5. **Ronda siguiente**: 5 de oro, +1 si ganaste, interés de `min(5, ⌊oro/10⌋)` calculado antes de
   pagar, y 2 de experiencia.

### El Pacto del Eclipse

Durante la preparación puedes marcar **un sello por bando** sobre un héroe desplegado. Al bloquear,
el portador se vincula con un héroe **distinto de su misma facción** situado justo arriba, abajo,
a la izquierda o a la derecha (si hay varias opciones, eliges; el menor ID es el predeterminado).
Una diagonal activa la sinergia de facción, pero **deja el sello inactivo**.

Cada ataque básico que conecte (aunque golpee una barrera) aporta **20 de 100 de carga**. Solo
cuentan los ataques del portador y su compañero, una vez por acción. Al llegar a 100, si el
portador sigue vivo al cerrar el paso, se activa el **Awakening Burst** una vez por bando y combate:
el portador conserva vida, maná y estrellas, cambia de arma y silueta, y sus básicos cambian hasta
el final del combate según su clase.

### Sinergias

| Facción (2 / 4 identidades) | Bonificación |
| --- | --- |
| Abisales | 10 % / 22 % de robo de vida con básicos |
| Celestiales | Barrera inicial del 12 % / 25 % de la vida máxima |
| Espectrales | 25 / 50 de maná inicial |

| Clase (2 / 3 identidades) | Bonificación |
| --- | --- |
| Guardianes | +20 / +40 de armadura |
| Duelistas | −15 % / −25 % de intervalo de ataque |
| Tiradores | +15 % / +30 % de ATQ |
| Místicos | +5 / +10 de maná por básico acertado |

Se cuentan **identidades distintas desplegadas**: las copias adicionales reciben la bonificación,
pero no aumentan el contador.

---

## Pruebas automatizadas

El ejecutor corre en modo sin interfaz gráfica y termina con código de salida distinto de cero si
falla cualquier comprobación. Desde la raíz del proyecto:

```bash
# 1) Importar recursos y construir la caché de clases (solo la primera vez o si se añaden scripts)
godot --headless --path . --import

# 2) Ejecutar la suite completa
godot --headless --path . --script res://tests/test_runner.gd
```

Suites incluidas:

| Suite | Qué comprueba |
| --- | --- |
| `test_data` | Catálogo: 12 héroes, 4/4/4 costes, facciones y curvas de tienda |
| `test_economy` | Compras, actualización, bloqueo, experiencia, ingresos, interés |
| `test_fusion` | 9 copias → 3★ (1800 vida / 188 ATQ), reserva llena, cadena, sello |
| `test_formation` | Filas válidas, límite de nivel, ventas repetidas, intercambios, identidades |
| `test_pact` | Quinta acción despierta, diagonal inactiva, caída de portador/compañero, un despertar |
| `test_combat` | Fórmula de daño, barreras, las 12 habilidades, ruta bloqueada, aturdimiento, límite de 900 pasos |
| `test_replay` | Misma semilla y comandos → mismos eventos; guardado y reanudación sin pagos duplicados |
| `test_soak` | 100 partidas bot contra bot: todas terminan, sin dos unidades por casilla, oro nunca negativo |

Ejecutar una sola suite:

```bash
AOD_SUITE=test_pact godot --headless --path . --script res://tests/test_runner.gd
```

### Prueba visual reproducible: «Dos hojas bajo la luna»

1. Menú → **Entrenamiento**.
2. Pulsa **Dos hojas bajo la luna**: Yura portadora en (3,4), Iori aliado en (4,4), Iori enemigo en
   (3,3) y Sair enemigo en (4,3), todos a 1★, sin sello rival.
3. Pulsa **Listo**: la quinta acción básica conjunta válida (carga 20 → 100) despierta a Yura en el
   paso 37. El registro del panel muestra cada carga y el despertar.
4. Pulsa **Iori en diagonal (sin vínculo)** y repite: la bonificación abisal se conserva (10 % de
   robo de vida) y el vínculo queda inactivo; Yura no despierta.
5. **Repetir pelea** vuelve a ejecutar el mismo combate desde el bloqueo de formación.

Capturas reales del juego (menú, preparación, combate, despertar y resultado) se generan con:

```bash
xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/capture.tscn
# Las imágenes quedan en /tmp/shots/
```

---

## Exportación

Los ajustes de exportación están en `export_presets.cfg` (sin credenciales ni claves).
Instala las **plantillas de exportación 4.3** desde el editor
(**Editor → Administrar plantillas de exportación → Descargar**) y luego:

```bash
# Windows (ejecutable de depuración)
godot --headless --path . --export-debug "Windows Desktop" build/windows/age-of-darkness.exe

# Android (APK de depuración; requiere SDK de Android y almacén de depuración configurados)
godot --headless --path . --export-debug "Android" build/android/age-of-darkness.apk
```

**Binarios incluidos en esta entrega** (generados y verificados en el entorno de desarrollo):

- `build/windows/age-of-darkness.exe` + `age-of-darkness.pck` — ejecutable de depuración para
  Windows x86-64.
- `build/android/age-of-darkness.apk` — APK de depuración firmado (`com.aod.autochess`, minSdk 21).

No se han instalado ni arrancado en un dispositivo real; esa verificación queda pendiente y está
documentada en `ESTADO.md`.

Para firmar una versión de release, crea tu propio almacén de claves **fuera del repositorio** y
configúralo en el editor; nunca versiones `.keystore`, `.jks` ni contraseñas. El `.gitignore` ya
los excluye.

---

## Estructura del proyecto

```
AGE-OF-DARKNESS/
├── project.godot          # Godot 4.3, renderizador móvil, orientación horizontal
├── export_presets.cfg     # Android y Windows Desktop, sin secretos
├── core/                  # Estado de partida, tablero, economía, tienda, fusiones,
│                          # sinergias, comandos, fases, repetición y generadores con semilla
├── combat/                # Simulador por pasos, navegación BFS, habilidades, pacto y burst
├── data/                  # Definiciones de héroe, clase, facción y balance (IDs estables)
├── ai/                    # Política de preparación del bot
├── presentation/          # Atrio de la Luna Rota, héroes articulados, cámara, VFX y audio
├── ui/                    # HUD, menú, ajustes y tema en español
├── scenes/                # Escena principal
├── shaders/               # Cel shading, contorno y materiales aditivos
├── audio/                 # Efectos WAV originales y bus layout
├── assets/portraits/      # Retratos generados para tienda y reserva
├── tests/                 # Ejecutor headless, suites y herramientas de captura
├── README.md
├── ESTADO.md
├── LICENCIAS.md
└── .gitignore
```

### Flujo de datos en una sola dirección

Los controles y el bot **proponen comandos** (`AoDCommands.apply`). El dominio **valida y actualiza
el estado** (`AoDMatch`, `AoDPhases`, `AoDBattle`). Las vistas **reproducen eventos confirmados**
(`AoDHud`, `AoDHeroView`, `AoDVFX`). Una animación jamás decide el daño y una etiqueta de la
interfaz nunca conserva el saldo real.

Un comando contiene `id` único, `actor`, `round` y `type`; se rechazan órdenes repetidas, caducadas
o ilegales sin mutar el estado. Los eventos llevan `step`, `seq`, origen, objetivos y valores.

### Añadir un héroe

1. Añade una entrada a `AoDHeroData.HEROES` (ID, nombre, facción, clase, coste, habilidad y parámetros
   visuales `pelo`, `color_pelo`, `traje`, `acento`, `arma`, `capa`).
2. Implementa su habilidad en `AoDAbilities` con un caso para su `habilidad.id`.
3. Genera su retrato con `python3 scripts/generate_portraits.py` (o coloca un PNG en
   `assets/portraits/`).
4. No hay que tocar la tienda, el simulador ni la interfaz: el coste regula el acceso y el poder
   inicial sale del perfil de clase y de la habilidad.

### Reemplazar un modelo provisional

Los modelos se construyen en `presentation/hero_factory.gd` a partir de los parámetros `visual` de
cada héroe. Para sustituirlos por modelos finales, cambia esa fábrica (o instancia tus propias
escenas por héroe) sin modificar `combat/`, `data/` ni `ai/`. El sello, las estrellas y el despertar
se aplican sobre la vista, no sobre las reglas.

---

## Capturas reales de ejecución

Las imágenes de `docs/capturas/` son capturas del juego ejecutándose en este entorno (no arte
conceptual): menú, preparación con tienda y vínculo, combate, despertar de Yura y resultado de ronda.

| | |
| --- | --- |
| ![Menú](docs/capturas/01_menu.png) | ![Preparación](docs/capturas/02_preparacion.png) |
| ![Combate](docs/capturas/03_combate.png) | ![Despertar](docs/capturas/04_despertar.png) |
| ![Resultado](docs/capturas/05_resultado.png) | |

## Depuración y rendimiento

- El simulador puede ejecutarse sin cámara, audio ni GPU: `AoDBattle.create_from_snapshot(...).run()`.
- La repetición compara `JSON.stringify(eventos)` y `AoDMatch.state_hash()`.
- Perfiles gráficos en Ajustes: Alto (sombras y resolución completa), Medio (escala 3D 85 %) y Bajo
  (sin sombras, escala 70 %). No cambian reglas ni ocultan avisos.
- La medición de rendimiento en Android (FPS mediano y percentil 95 en un dispositivo de gama
  media) queda pendiente: este entorno no dispone de dispositivo ni emulador Android.

## Problemas conocidos y siguientes pasos

Consulta `ESTADO.md` para el último hito funcional, los fallos conocidos y el punto exacto de
continuación.

## Jugar en el navegador (Cloudflare Pages)

El export web utiliza Godot 4.3 stable y WebGL 2.0 sin hilos. La compilación
ocurre en una carpeta temporal con el renderizador Compatibility y relación de
aspecto fija. El proyecto nativo conserva Mobile y sus ajustes Android/Windows.
Los tres shaders se incluyen en el mismo PCK. La web no requiere R2, Workers,
un servidor de juego, una clave API ni servicios de pago.

Desde Linux, con Python 3, Bash, curl y unzip:

```bash
bash scripts/build_web.sh
python3 -m http.server 8000 --directory build/web
```

Abre http://localhost:8000. La primera compilación descarga el editor oficial
4.3 y sus plantillas, y ejecuta la suite del dominio antes de exportar. Se puede
reutilizar el editor y el archivo de plantillas con GODOT_BIN y
GODOT_TEMPLATES_ARCHIVE. El archivo de plantillas oficial ocupa aproximadamente
1 GiB, pero no se publica como parte del juego.

Configura un proyecto de Cloudflare Pages con integración Git de este
repositorio. Usa la rama de producción main, framework None, comando de build
`bash scripts/build_web.sh`, directorio de salida `build/web` y raíz del
repositorio. La integración de Pages ejecuta las pruebas y despliega de forma
automática cuando se actualiza main. Es necesario autorizar la integración de
GitHub desde una sesión de Cloudflare.

El empaquetador comprime el WASM original con gzip y verifica la igualdad del
contenido después de descomprimirlo. El cargador del navegador lo recupera
como WebAssembly mediante DecompressionStream. Todos los archivos se
comprueban frente al límite individual de 25 MiB antes de publicar.
En móviles utiliza Chrome moderno y orientación horizontal.
