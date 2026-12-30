# Cruce de Sombras — RPG 3D en Godot 4.5 (Android Móvil y Tablet)

Vertical Slice de un RPG de fantasía medieval realista/oscura desarrollado en **Godot 4.5** con renderer **Vulkan Mobile (`mobile`)**, pipeline **PBR completo**, compresión **ETC2/ASTC**, iluminación **IBL (HDRI 2K)**, **ACES Filmic** y terreno con **height-based blending** sin tiling evidente.

## Estado actual: Hito 3 completado (Protagonista modular + 3ª Persona + Controles táctiles)
- **Ensamblador modular reutilizable (`armaduras_character.gd`):** construye un esqueleto humanoide articulado con cota de malla base (`underlayer`) a partir de los anclajes exactos de **`narcimarquez-eng/Armaduras-glb`** (preparado para reutilizar en Hito 4 NPC y Hito 5 enemigo).
- **Protagonista «León Rugiente» (`assets/models/characters/armaduras/leon/`):** cabeza esculpida (`cabeza.glb` + `piel_hombre.webp`), casco, coraza, hombreras, guanteletes, cinturón, escarcelas, musleras, rodilleras, grebas, espada y escudo con **PBR completo** (optimizado a `5,88 MB` totales), y animaciones procedurales suaves (*Idle*, *Walk*, *Sprint*, *Dodge*).
- **Controlador 3ª persona (`player_controller.gd`) + cámara `SpringArm3D` (`camera_rig.gd`):** movimiento sobre pendientes, esquiva con cooldown, colisión de cámara contra terreno/edificios, detección de superficie en cada pisada y soporte completo táctil (Android) y escritorio (WASD + Shift + Espacio + ratón).
- **HUD táctil móvil y tablet (`slice_inspector_hud.tscn`):** joystick virtual izquierdo, botones **Correr** y **Esquiva**, órbita de cámara arrastrando en la mitad derecha, pellizco zoom y botón **Cámara: Jugador / Mapa** para alternar entre jugar o inspeccionar.
- **Base Hitos 1 y 2:** terreno esculpido `160 × 160 m`, *height-based blending*, casas `pueblo-casas.js` con PBR Poly Haven, muro de sillería triplanar, árboles reales `EZ-Tree`, flora `WeedsJS`, faroles CC0 `street_lamp_01.glb` y CSM de 2 cascadas.

## Probar en Android (móvil o tablet)
Cada push a `main` compila automáticamente el **APK nativo ARM64 (`arm64-v8a`)** mediante GitHub Actions:
1. Abre la pestaña **Actions** en GitHub → selecciona la última ejecución de **Build Android APK (Godot 4.5.2)**.
2. Descarga el artefacto **`cruce-de-sombras-android-apk`**, descomprime el `.zip` e instala `cruce-de-sombras.apk` en tu móvil o tablet Android.

## Próximos hitos
- **Hito 4:** NPC aldeano modular (`Armaduras-glb`) con interacción `[E]` / botón táctil y diálogo en el cruce.
- **Hito 5:** Enemigo modular (`Armaduras-glb`) con IA por estados y combate básico (ataque, bloqueo, esquiva con i-frames).
- **Hito 6:** HUD RPG completo (vida, resistencia, vida enemigo), audio y pulido final de rendimiento móvil.
