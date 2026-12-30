# Licencias y Atribución de Activos

Este proyecto utiliza exclusivamente activos con licencia trazable y procedentes de los repositorios del autor y fuentes CC0 / MIT verificadas.

## 1. Texturas PBR e HDRI — Poly Haven (CC0 1.0 Universal)
Origen: `Mundos-3.0/assets/texturas/pbr/` y descarga directa oficial desde `https://polyhaven.com/` (**CC0 1.0 Public Domain**).

- **HDRI (2K `.hdr`):** `qwantani_dusk_1_puresky_2k.hdr` — Qwantani Dusk 1 (Pure Sky), Poly Haven (CC0).
- **Sets PBR de terreno (1K Albedo + Normal OpenGL `+Y` + ARM lineal + Displacement/Height):**
  - `aerial_grass_rock` (Poly Haven, CC0)
  - `forest_leaves_02` (Poly Haven, CC0)
  - `dry_ground_01` (Poly Haven, CC0)
  - `mossy_cobblestone` (Poly Haven, CC0)
  - `rock_face` (Poly Haven, CC0)
- **Sets PBR de arquitectura medieval (`assets/textures/architecture/`):**
  - `plastered_wall` (Poly Haven, CC0)
  - `medieval_blocks_05` (Poly Haven, CC0)
  - `dark_wood` (Poly Haven, CC0)
  - `roof_slates_02` (Poly Haven, CC0)
  - `clay_roof_tiles_02` (Poly Haven, CC0)
  - `metal_plate` (Poly Haven, CC0)

## 2. Suelos propios HD — Repositorio `Mundos-3.0` / `Mundos-2.0`
Origen: `narcimarquez-eng/Mundos-3.0` (`assets/texturas/terreno_hd/`):
- `camino_adoquin.jpg` / `camino_adoquin_n.jpg`
- `camino_grava.jpg` / `camino_grava_n.jpg`
- `camino_losas.jpg` / `camino_losas_n.jpg`

## 3. Modelos 3D y Librerías Procedurales (Hito 2 revisado)
### Props CC0 — Poly Haven (`Mundos-3.0/assets/models/cc0/`, CC0 1.0)
- `street_lamp_01.glb`
- `rock_moss_set_01.glb`
- `boulder_01.glb`
- `wine_barrel_01.glb`
- `wooden_crate_01.glb`
- `painted_wooden_bench.glb`
- `wooden_lantern_01.glb`

### Casas medievales — Generador de Pueblos (`Mundos-3.0/js/pueblo-casas.js` + `pueblo-piezas.js`)
Horneadas a glTF 2.0 y vestidas con materiales PBR 1K de Poly Haven en Godot:
- `assets/models/architecture/casa_pueblo_a.glb`
- `assets/models/architecture/casa_pueblo_b.glb`
- `assets/models/architecture/casa_pueblo_c.glb`
- Piezas de `Mundos-2.0`: `muro_patio.glb`, `fuente.glb`, `valla.glb`, `lenera.glb`, `tocon.glb`, `tronco.glb`.

### Árboles reales — `@dgreenheck/ez-tree` (MIT, Daniel Greenheck) vía `Mundos-3.0/js/arboles-ez.js`
- `assets/models/foliage/ez_oak_0.glb`, `ez_oak_1.glb` (`roble_real`)
- `assets/models/foliage/ez_pine_0.glb` (`pino_acantilado`)
- `assets/models/foliage/ez_maple_0.glb` (`arce_rojo`)
- Texturas PBR de corteza y hojas (`Mundos-3.0/assets/arboles/`): `oak_*_1k.jpg`, `pine_*_1k.jpg`, `oak_color.png`, `pine_color.png`, `ash_color.png` (convertidas a RGBA).

### Hierba, helechos y flora silvestre — `WeedsJS` (MIT, maxliebscher) vía `Mundos-3.0/js/vendor/weedsjs/geometry.js`
- `assets/models/foliage/weed_grass_meadow.glb` (`meadow`, matas densas)
- `assets/models/foliage/weed_grass_hay.glb` (`hay`)
- `assets/models/foliage/weed_fern_wood_a.glb`, `weed_fern_wood_b.glb` (`woodFern`)
- `assets/models/foliage/weed_shrub_yarrow.glb` (`yarrow`)

## 4. Personajes y NPCs con esqueleto y animaciones — `narcimarquez-eng/rpg-cruce-de-caminos` (v1.1 Cap. I)
Origen: `narcimarquez-eng/rpg-cruce-de-caminos` (modelos glTF 2.0 propios del autor con texturas WebP y esqueletos preparados en Blender).
- **Protagonista Kaelen (`assets/models/characters/heroes/kaelen.glb`, desde `darian.glb`):** 13 animaciones embebidas (`Idle`, `Walk`, `run`, `jump`, `golpe1`, `golpe2`, `dodge`, `Hit`, `victory`, `Death`, `h1`, `h2`, `h3`).
- **Armadura de Centinela (`assets/models/characters/heroes/centinela.glb`):** recompensa del Capítulo I, comparte el mismo esqueleto y 13 animaciones.
- **Torin, Herrero de Piedralta (`assets/models/characters/npcs/torin.glb`, desde `herrero.glb`):** 5 animaciones nativas (`idle`, `talk`, `arms_crossed`, `thumbs_up`, `repair`).
- **Sira, Vigía del Cruce (`assets/models/characters/npcs/sira.glb`, desde `violante.glb`):** esqueleto animado proceduralmente por `NpcGestures` (`idle`, `talk`, `arms_crossed`), con la malla secundaria `Lejos` oculta en primer plano.
- Las 46 texturas extraídas bajo `assets/models/characters/{heroes,npcs}/` están comprimidas a **ETC2/ASTC + S3TC/BPTC (`compress/mode=2`)** con mipmaps (`compress/normal_map=1` en mapas de relieve).

## 5. Enemigo Demonio — `narcimarquez-eng/enemigos-demonios` (Hito 5)
Origen: `narcimarquez-eng/enemigos-demonios` (`glb/demonio_lobo_LOD1.glb`), basado en animales de **animaJS** (**licencia MIT**, copia íntegra en `assets/models/enemies/fenrok/LICENCIA-animaJS.txt`).
- **Fenrok, Lobo del Averno (`assets/models/enemies/fenrok/demonio_lobo.glb`):** esqueleto y 7 animaciones integradas (`Idle`, `Walk`, `Run`, `Attack`, `Hit`, `Death`, `SpecialSkill`); texturas embebidas optimizadas a `512×512` JPEG y pelaje convertido a PNG `RGBA` explícito (`3,01 MB → 2,36 MB`).

## 6. Banco de Audio y Optimizaciones Android (v1.0–v1.1)
- **Audio procedural propio (`assets/audio/`, CC0 1.0):** 17 archivos WAV PCM 16-bit 22 050 Hz (~496 KB totales) sintetizados deterministamente para el proyecto: ambiente de viento/bosque en bucle (`dusk_wind_forest.wav`), 5 pisadas por superficie (`cobble`, `dirt`, `grass`, `forest`, `rock`), 9 efectos de combate (`sword_swing`, `sword_hit`, `shield_block`, `dodge_whoosh`, `player_hurt`, `wolf_growl`, `wolf_bite`, `wolf_hit`, `wolf_death`) y 2 efectos de interfaz (`ui_click`, `dialogue_open`).
- **Optimización Android:** eliminado el activo huérfano `muro_patio.glb`, eliminados los antiguos maniquíes rígidos de `Armaduras-glb` en v1.1 y activada la compresión VRAM **ETC2/ASTC + S3TC/BPTC (`compress/mode=2`)** con mipmaps en texturas 3D (`compress/normal_map=1` en mapas normales y `fix_alpha_border=true` en follaje y pelaje).

