# Procedencia y licencias de recursos

Todos los recursos de este prototipo son **originales** y se han creado para el proyecto. No se
han utilizado personajes, logotipos, modelos, texturas, sonidos ni fragmentos de código de otros
videojuegos o de las obras citadas como referencia artística (Epic Seven, Guilty Gear Strive,
Honkai: Star Rail y Teamfight Tactics).

## Código

- Lenguaje: GDScript tipado sobre Godot 4.3.
- Licencia: MIT (ver más abajo). Puedes reutilizarlo, modificarlo y distribuirlo manteniendo la
  atribución.

## Modelos y escenas 3D

- Construidos de forma procedural con mallas primitivas de Godot en
  `presentation/hero_factory.gd` y `presentation/board_view.gd`.
- Son piezas provisionales: silueta, peinado, postura y arma distinguen a cada héroe, pero están
  pensadas para sustituirse por modelos finales sin tocar las reglas.

## Arte original de 0.6.0

- Ilustración de la Fortaleza Gótica Bajo la Luna Roja, editada desde el concepto original
  aprobado para eliminar la interfaz, y retratos de los doce héroes generados para el proyecto.
- Sprites 2.5D originales del proyecto, reutilizando el atlas piloto de Yura y nuevas ilustraciones
  de cuerpo completo de los otros once personajes. Texturas optimizadas WebP.
- Los recursos anteriores permanecen como referencia, no se renderizan como sustitutos del arte.

## Retratos anteriores

- Generados con `scripts/generate_portraits.py` (Pillow) a partir de formas y paletas propias.
- Archivos: `assets/portraits/*.png`.

## Sonidos

- Sintetizados con `scripts/generate_audio.py` (senos, sierras, ruido y envolventes), sin samples
  de terceros.
- Archivos: `audio/*.wav`.

## Shaders

- `shaders/cel.gdshader`, `shaders/outline.gdshader` y `shaders/additive.gdshader`, escritos para
  este proyecto.

## Marcas y referencias

- "Age of Darkness: Auto Chess", sus héroes, facciones, habilidades y textos son originales.
- Las referencias artísticas citadas en la documentación de diseño se usan solo para describir
  cualidades generales (ritmo, silueta, claridad de interfaz), no para copiar recursos.

## Licencia MIT

Copyright (c) 2026 Age of Darkness

Por la presente se concede permiso, libre de cargo, a cualquier persona que obtenga una copia de
este software y de los archivos de documentación asociados (el "Software"), para tratar el
Software sin restricción, incluidos sin limitación los derechos de usar, copiar, modificar, fusionar,
publicar, distribuir, sublicenciar y/o vender copias del Software, y para permitir a las personas a
las que se proporcione el Software a hacer lo mismo, sujeto a las siguientes condiciones:

El aviso de copyright anterior y este aviso de permiso se incluirán en todas las copias o partes
sustanciales del Software.

EL SOFTWARE SE PROPORCIONA "TAL CUAL", SIN GARANTÍA DE NINGÚN TIPO, EXPRESA O IMPLÍCITA, INCLUIDAS
PERO NO LIMITADAS A LAS GARANTÍAS DE COMERCIABILIDAD, IDONEIDAD PARA UN PROPÓSITO PARTICULAR Y NO
INFRACCIÓN. EN NINGÚN CASO LOS AUTORES O TITULARES DEL COPYRIGHT SERÁN RESPONSABLES DE NINGUNA
RECLAMACIÓN, DAÑO U OTRA RESPONSABILIDAD, YA SEA EN UNA ACCIÓN CONTRACTUAL, AGRAVIO O DE OTRO MODO,
QUE SURJA DE, O EN RELACIÓN CON EL SOFTWARE O EL USO U OTRO TIPO DE ACCIONES EN EL SOFTWARE.

## Candidato 0.8.0 — modelos y animaciones esqueléticas

- **Quaternius**, Modular Character Outfits – Fantasy (Standard) y Universal Animation Library 1/2 (Standard), CC0 1.0: https://quaternius.com/packs/modularcharacteroutfitsfantasy.html, https://quaternius.com/packs/universalanimationlibrary.html y https://quaternius.com/packs/universalanimationlibrary2.html. Mallas y clips adaptados de https://github.com/marginsystems/the-lost-storm (véase ASSETS.md de esa fuente).
- **VRoid Project (pixiv)**, HairSample_Male (CC0), ヴィクトリア・ルービン y ヴィータ (licencia VRoid de uso comercial, modificación y redistribución permitidos). Cabezas, cabello y texturas adaptados; no se distribuyen como modelos originales. Condiciones incluidas en los metadatos VRM: https://hub.vroid.com/license?allowed_to_use_user=everyone&characterization_allowed_user=everyone&corporate_commercial_use=allow&credit=unnecessary&modification=allow&personal_commercial_use=profit&redistribution=allow&sexual_expression=allow&version=1&violent_expression=allow
- **The Lost Storm contributors**, sword_1h, tower_shield, hand_crossbow, echo_bell_staff, flanged_mace, bone_javelin, MIT; https://github.com/marginsystems/the-lost-storm/blob/main/ASSETS.md. Adaptación de tamaño, orientación y skinning. Texto MIT: docs/LICENSE-lost-storm.txt.
- **Peter Nox**, Silver Bladed weapons - Fantasy weapon set (silver_dagger), CC BY 4.0, https://sketchfab.com/3d-models/silver-bladed-weapons-fantasy-weapon-set-d5189211a1d348b0a9d7ddc052a22989; versión derivada de The Lost Storm, modificada para el rig.
- **Lessien**, Gothic Bascinet asset, CC BY 4.0, https://sketchfab.com/3d-models/gothic-bascinet-asset-f6c5e9ee150342fa85c1ca36e5688625; versión derivada de The Lost Storm, modificada para Orien.
- CC BY 4.0: https://creativecommons.org/licenses/by/4.0/. No implica respaldo de los autores.
- Capas, abanico, arco y tomo: mallas originales de esta adaptación.
