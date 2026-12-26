# Changelog - Orgrimmar Desokupa Dashboard (ODD)

Todas las versiones notables y cambios de este proyecto están documentados aquí.

---

## [1.4.7] - 2026-12-26

### Español

- **Rachas PvP en mundo abierto:** Nuevo seguimiento de rachas de bajas contra jugadores enemigos (desactivado en campos de batalla para evitar spam), con avisos a la hermandad en hitos (`3`, `5`, `8`, `10+`), aviso de caída al perder una racha de `3` o más y contador **Racha** integrado en el HUD.
- **Entrega fiable de alertas y sincronización P2P:** Corregida la recepción y el envío de avisos de **SOS**, **Duelos**, bajas y logros; ahora los datos se sincronizan siempre con la hermandad incluso si tienes silenciados los anuncios locales.
- **Recuperación automática entre ordenadores:** Corregido el flujo de sincronización para que, al entrar desde otro equipo con menos bajas locales, se restaure automáticamente el total registrado en la hermandad.
- **Mayor estabilidad de red:** Protegidos los perfiles contra sobrescrituras a `0`, mejorado el manejo de nombres compartidos o con prefijos similares, caracteres especiales, mensajes largos y reintentos automáticos ante el límite de mensajes del juego.

### English

- **Open-world PvP killstreaks:** New tracking for enemy player killstreaks (disabled in battlegrounds to avoid spam), with guild announcements at milestones (`3`, `5`, `8`, `10+`), shutdown alerts when dying on a streak of `3` or more, and a **Streak** counter built into the HUD.
- **Reliable P2P alerts & sync delivery:** Fixed sending and receiving of **SOS**, **Duels**, kills, and achievement messages; guild data now always syncs even when local announcements are muted.
- **Automatic cross-PC kill recovery:** Fixed the sync flow so logging in from another computer with fewer local kills properly restores your guild-recorded total.
- **Improved network stability:** Protected guild profiles from being overwritten to `0`, improved handling of shared first names or name prefixes, special characters, long messages, and automatic retries on Blizzard message throttling.

---

## [1.4.6] - 2026-12-24

### Español

- **100% de logros con icono propio:** Completados los **7 últimos iconos artesanales** (*Jornada Laboral Completa*, *Cuadrilla de Desahucio*, *Comité de Desahucio Masivo*, *Desahucio Sindical*, *Señor de la Arena*, *Invicto en Durotar* y *Saco de Boxeo*).
- **Icono ampliado en ficha de logro:** Aumentado el tamaño del icono en el modal de **Logros** (`80×80`) para apreciar mejor las ilustraciones.
- **Corrección en atribución de bajas en grupo y solitario:** Ya no se cuentan bajas de gnomos simplemente por tenerlos seleccionados en `target`; ahora exige evidencia real de autoría o combate reciente.
- **Recuperación automática de bajas al cambiar de PC:** Si te conectas desde otro ordenador con menos bajas locales que las registradas en la hermandad, el addon recupera tu total automáticamente y te avisa en el chat.
- **Mejoras en alertas SOS:** Añadido cooldown de `60` segundos al botón **SOS** y respaldo en el chat de hermandad (`/g`).

### English

- **100% custom achievement icons:** Completed the final **7 custom icons** (*Full Workday*, *Eviction Squad*, *Mass Eviction Committee*, *Union Eviction*, *Arena Lord*, *Undefeated in Durotar*, and *Punching Bag*).
- **Larger icon in achievement modal:** Increased the icon size in the **Achievements** detail modal (`80×80`) to better showcase the artwork.
- **Fixed group & solo kill attribution:** Gnome kills are no longer credited just for targeting a dying gnome; real kill or recent combat evidence is now required.
- **Automatic kill recovery across PCs:** When logging in from another computer with fewer local kills than recorded by the guild, the addon automatically recovers your total and notifies you in chat.
- **SOS alert improvements:** Added a `60`-second cooldown to the **SOS** button and guild chat (`/g`) fallback.

---

## [1.4.5] - 2026-12-16

### Español

- **Sincronización P2P de Duelos:** Los resultados de duelos se comparten ahora automáticamente con el resto de miembros conectados de la hermandad.
- **Botón rápido SOS en cabecera:** Envía al instante una alerta de auxilio a la hermandad con tu ubicación y coordenadas actuales, mostrando un aviso visual y sonoro en pantalla (con opción en **Ajustes** para silenciar alertas SOS).
- **Filtro de razas en Últimos Desahucios:** Añadido el botón **Incluir resto de razas** en **Gnomómetro** y mostrada la raza de cada víctima entre paréntesis.
- **27 nuevos iconos artesanales de logros:** Incorporadas nuevas ilustraciones para cadenas de zonas (*Tuercespina*, *Trabalomas*, *Los Baldíos*, *Arathi*, *Tanaris*), hazañas de gnomos (*Visita a Domicilio*, *Control Portuario*, comida, montura, rachas rápidas, sesión) y duelos.

### English

- **P2P Guild Duels Sync:** Duel results are now automatically shared with connected guildmates.
- **Quick SOS Header Button:** Instantly broadcasts a distress alert to your guild with your current zone and coordinates, displaying an on-screen visual and audio alert (with a toggle in **Settings** to mute SOS alerts).
- **Race filter in Recent Evictions:** Added the **Include other races** toggle in **Gnomometer** and displayed each victim's race in parentheses.
- **27 new custom achievement icons:** Added custom artwork for zone chains (*Stranglethorn*, *Hillsbrad*, *Barrens*, *Arathi*, *Tanaris*), gnome feats (*Home Visit*, *Port Control*, eating, mounted, rapid kills, session), and duels.

---

## [1.4.4] - 2026-12-13

### Español

- **Nueva pestaña Duelos de Hermandad:** Registro automático de duelos con tarjetas de *Victorias / Derrotas*, *Racha Actual* y *Campeón de Hermandad*, **Ranking de Duelistas**, historial de **Últimos Duelos** y fondos ilustrados propios.
- **5 nuevos logros y 4 títulos de Duelos:** Añadidos *Primer Duelo*, *Duelista de Orgrimmar*, *Señor de la Arena*, *Invicto en Durotar* y *Saco de Boxeo* con sus respectivos títulos honoríficos.
- **Seguimiento de Hermandades Rivales:** Nuevo apartado **Rivales** en **Némesis** con gráficas de las hermandades enemigas más cazadas y las que más nos abaten.
- **Registro de coordenadas en mundo abierto:** Cada nueva baja de gnomo guarda su mapa y coordenadas `(x, y)` para estadísticas y exportación.
- **Acabado visual unificado:** Añadido fondo ahumado sutil a todas las cajas de sección del panel.
- **Exportación completa con `/odd export`:** Permite copiar en JSON los perfiles de hermandad (con clase y nivel), zonas, clases, hermandades rivales, Némesis de hermandad, misiones de caza, contratos semanales, historial y coordenadas.

### English

- **New Guild Duels tab:** Automatic duel tracking with *Wins / Losses*, *Current Streak*, and *Guild Champion* cards, **Duelist Ranking**, **Recent Duels** history, and custom illustrated backgrounds.
- **5 new Duel achievements & 4 titles:** Added *First Duel*, *Orgrimmar Duelist*, *Arena Lord*, *Undefeated in Durotar*, and *Punching Bag* along with their unlockable titles.
- **Rival Guilds tracking:** New **Rivals** view in **Nemesis** displaying charts of the most hunted enemy guilds and those that defeat us most.
- **Open-world coordinates tracking:** Each new gnome kill records its map and `(x, y)` coordinates for stats and export.
- **Unified panel finish:** Added a subtle smoky background texture across all dashboard section boxes.
- **Full export via `/odd export`:** Copy a single JSON containing guild profiles (with class and level), zones, classes, rival guilds, guild Nemesis, bounty quests, weekly contracts, history, and coordinates.

---

## [1.4.3] - 2026-12-10

### Español

- **Nuevos sonidos al morir contra un gnomo:** Añadidos **10 nuevos audios** (5 masculinos y 5 femeninos) que se reproducen automáticamente cuando un gnomo te abate en mundo abierto, con botones de prueba **Chico / Chica** en **Ajustes**.
- **Iconos en el Soundboard:** Cada clip del **Soundboard** muestra ahora un icono propio de Warcraft asignado de forma consistente para todos los jugadores.
- **Ajustes más limpios:** Reorganizado el panel de **Prueba de Alertas y Sonidos** para dar cabida a los nuevos controles.

### English

- **New sounds when killed by a gnome:** Added **10 new audio clips** (5 male and 5 female) that play automatically when a gnome defeats you in the open world, along with **Male / Female** preview buttons in **Settings**.
- **Soundboard clip icons:** Each **Soundboard** clip now displays a dedicated Warcraft icon assigned consistently for all players.
- **Cleaner Settings layout:** Adjusted the **Alert & Sound Testing** section to neatly fit the new controls.

---

## [1.4.2] - 2026-12-09

### Español

- **8 nuevos marcos de retrato de dragón:** Añadidos *Dragón Mercenario*, *Dragón Ejecutor* y *Dragón Gran Desokupador* (por completar 1, 3 y 5 Contratos Semanales), además de *Dragón Gurubashi*, *Dragón de Obsidiana*, *Dragón Cazarrecompensas*, *Dragón Interdisciplinar* y *Dragón Señor de la Guerra*, junto con un **Dragón Hispano** renovado y mejor ajustado al retrato.
- **3 nuevos logros de Contratos Semanales:** Añadidos *Mercenario de la Horda*, *Ejecutor Semanal* y *Gran Desokupador* con seguimiento automático de contratos completados.
- **8 nuevos iconos de logros:** Ilustraciones propias para *Sin Piedad*, *Turista en Tuercespina*, *Safari en Tuercespina*, *Trabalomas No se Negocia*, *Pesadilla de Molino Tarren* y los 3 logros de Contratos Semanales.
- **Iconos personalizados en Eventos del Soundboard:** Nuevas ilustraciones para *Subida de Nivel*, *Victoria en Jefe*, *Muerte / Wipe* y *Botín Raro o Épico*.
- **Avisos de recompensa al desbloquear logros:** Las notificaciones en pantalla y chat destacan ahora el Título o Marco desbloqueado.
- **Ajustes simplificados y escalado libre hasta 200%:** Limpiadas las opciones redundantes en **Ajustes**, ampliado el zoom hasta el **200%** y añadido un tirador en la esquina inferior derecha del panel para redimensionarlo arrastrando.

### English

- **8 new Dragon Portrait Frames:** Added *Mercenary Dragon*, *Enforcer Dragon*, and *Grand Evictor Dragon* (for completing 1, 3, and 5 Weekly Contracts), plus *Gurubashi Dragon*, *Obsidian Dragon*, *Bounty Hunter Dragon*, *Interdisciplinary Dragon*, and *Warlord Dragon*, along with a refreshed and better-fitted *Spanish Dragon*.
- **3 new Weekly Contract achievements:** Added *Horde Mercenary*, *Weekly Enforcer*, and *Grand Evictor* with automatic tracking of completed weekly contracts.
- **8 new custom achievement icons:** Custom artwork for *No Mercy*, *Stranglethorn Tourist*, *Stranglethorn Safari*, *Hillsbrad Non-Negotiable*, *Tarren Mill Nightmare*, and the 3 Weekly Contract achievements.
- **Custom Soundboard Event icons:** New artwork for *Level Up*, *Boss Kill*, *Death / Wipe*, and *Rare or Epic Loot*.
- **Reward highlights on achievement unlock:** On-screen toasts and chat alerts now highlight the unlocked Title or Portrait Frame.
- **Streamlined Settings & free scaling up to 200%:** Removed redundant toggles in **Settings**, increased max zoom to **200%**, and added a bottom-right drag handle to resize the dashboard freely.

---

## [1.4.1] - 2026-12-08

### Español

- **Tarjetas de estadísticas renovadas en Cuartel General:** Añadidos **4 fondos ilustrados personalizados** para *Tus Bajas*, *Hermandad*, *Puntos de Logro* y *Hoy / Semana*, unificados con el borde de la temática de clase activa.
- **Buscador de logros:** Nueva barra de búsqueda en la pestaña **Logros** para filtrar medallas en tiempo real por nombre o descripción.
- **11 nuevos iconos artesanales de logros:** Incorporadas nuevas ilustraciones para logros de Pícaro, Guerrero, *Desalojo Interdisciplinar*, gnomos de nivel gris y caza territorial.
- **Filtro en Miembros:** La pestaña **Miembros** muestra ahora únicamente a los compañeros de hermandad que tienen el addon.
- **Orden en Némesis:** La lista de Némesis se ordena ahora del más reciente al más antiguo (mostrando los últimos 50 registros).
- **Nuevos sonidos de muerte:** Añadidos **10 nuevos audios** de muerte de gnomos (5 masculinos y 5 femeninos) a la rotación.

### English

- **Redesigned Headquarters stat cards:** Added **4 custom illustrated backgrounds** for *Your Kills*, *Guild*, *Achievement Points*, and *Today / Week*, unified with the active class theme border.
- **Achievement search bar:** Added a real-time search box in the **Achievements** tab to filter medals by name or description.
- **11 new custom achievement icons:** Added new artwork for Rogue, Warrior, *Interdisciplinary Eviction*, gray-level gnome, and territorial hunting achievements.
- **Roster filtering:** The **Members** tab now displays only guildmates who have the addon installed.
- **Nemesis ordering:** The Nemesis list is now sorted from most recent to oldest (displaying the latest 50 entries).
- **New gnome death sounds:** Added **10 new gnome death audio clips** (5 male and 5 female) to the rotation.

---

## [1.4.0] - 2026-12-07

### Español

#### Escenarios 3D por Clase y Temática Visual Automática
- **Fondos temáticos por clase en Cuartel General:** Añadidas **9 ilustraciones ambientales** detrás del modelo 3D de tu personaje (*Altar de Durotar*, *Forja de Orgrimmar*, *Sagrario de Lunargenta*, *Claro de los Baldíos*, *Callejón de Sombras*, *Templo Crepuscular*, *Observatorio Arcano*, *Cámara de Ritual Vil* y *Arboleda Lunar*). Se aplica automáticamente el de tu clase, con un nuevo selector inferior para alternar entre **Automático**, **Sin fondo** o cualquier escenario de clase.
- **Colores de interfaz por clase en Ajustes:** La paleta visual del panel se adapta ahora automáticamente al color de tu clase de WoW (**Auto** por defecto), permitiendo también elegir manualmente cualquiera de las 9 clases desde **Ajustes**.

#### Marcos de Retrato de Dragón y Selector de Identidad
- **10 marcos de retrato de dragón desbloqueables:** Nueva colección de marcos decorativos obtenidos por hitos de gnomos, PvP y venganzas Némesis (con el primer marco conmemorativo al abatir tu primer gnomo), visibles alrededor del retrato de compañeros sincronizados y del tuyo propio con soporte de nivel legible sobre el marco.
- **Selectores en Cuartel General y sincronización P2P:** Elige qué título honorífico y qué marco de retrato quieres lucir en los nuevos desplegables de **Cuartel General**; tu selección se sincroniza automáticamente con el resto de miembros conectados de la hermandad.

#### Logros con Recompensa, Modal con Preview y Nuevas Ilustraciones
- **Filtro `Con Recompensa` en Logros:** Nuevo botón de filtro para listar únicamente los logros que otorgan título o marco, mostrando el premio asociado en cada tarjeta.
- **Ventana modal interactiva al hacer clic:** Al pulsar cualquier logro se abre su ficha detallada con descripción, puntos, progreso, el título desbloqueado y una **vista previa visual** del marco de dragón sobre el retrato de tu personaje (manteniendo `Shift + Clic` para compartir en el chat).
- **10 nuevos iconos artesanales de logros:** Incorporadas nuevas ilustraciones propias para hitos clave de gnomos (`75`, `1000`, `David contra Goliat`) y especialidades de Guerrero, Pícaro y Brujo.

### English

#### Class 3D Backdrops & Automatic Class UI Themes
- **Class-themed 3D showcase backdrops in Headquarters:** Added **9 custom environmental backdrops** rendered behind your 3D character model (*Durotar Altar*, *Orgrimmar Forge*, *Silvermoon Sanctum*, *Barrens Clearing*, *Shadow Alley*, *Twilight Temple*, *Arcane Observatory*, *Fel Ritual Chamber*, and *Moonlit Grove*). Defaults automatically to your class, with a bottom dropdown selector to switch between **Auto**, **None**, or any class backdrop.
- **Class-based UI theme colors in Settings:** The dashboard accent palette now adapts automatically to your WoW class (**Auto** by default), with manual selection for all 9 classes available in **Settings**.

#### Dragon Portrait Frames & Identity Customization
- **10 unlockable dragon portrait frames:** Added a collectible set of decorative portrait frames earned through gnome-hunting, PvP, and Nemesis milestones (including an instant commemorative frame on your first gnome kill), displayed around synced guildmates' unit portraits with clean level badge layering.
- **Headquarters selectors & guild sync:** Choose your active honorary title and portrait dragon frame directly from the new dropdowns in **Headquarters**; your selection automatically syncs with online guildmates.

#### Reward Filter, Interactive Achievement Modal & New Icons
- **`Con Recompensa` filter in Achievements:** Added a dedicated filter tab listing only achievements that grant titles or portrait frames, displaying the unlocked reward right on each card.
- **Interactive Achievement Detail Modal:** Clicking any achievement card opens a detail modal showing requirements, points, progress, unlocked title badges, and a **live visual preview** of any unlocked dragon frame over your character portrait (`Shift + Click` continues to link achievements in chat).
- **10 new hand-painted achievement icons:** Expanded the custom icon collection with artwork for major gnome milestones (`75`, `1000`, `David contra Goliat`) and Warrior, Rogue, and Warlock specialist medals.

---

## [1.3.0] - 2026-12-06

### Español

#### Sistema Némesis y Radar de Proximidad
- **Registro fiable de asesinos y notas rápidas en el chat:** Al morir frente a un enemigo Alianza, el addon lo añade automáticamente a **Mis Némesis** utilizando la información de combate disponible y muestra en el chat el mensaje con el enlace interactivo `[Añadir nota]` / `[Editar nota]` para anotar el motivo al instante.
- **Notas visibles en el Radar y cierre seguro en combate:** Las tarjetas del Radar muestran ahora directamente la nota guardada (`Info: ...`) e incluyen soporte para cerrarse de forma segura incluso durante el combate.
- **Niveles de amenaza automáticos:** Los Némesis se clasifican automáticamente según sus bajas sobre ti (**3+ muertes:** `[PELIGRO]` en naranja; **5+ muertes:** `[PRIORIDAD HORDA]` en rojo intenso) tanto en la pestaña **Némesis** como en las alertas del Radar.
- **Misiones de caza directas y destacado dorado:** Ahora puedes pulsar **Crear Misión** directamente desde el modal de cualquier Némesis personal. Cuando existe un contrato activo sobre el objetivo detectado, el Radar resalta la alerta en dorado mostrando la recompensa y el progreso de bajas (`ej. 50g (0/2)`).
- **Correcciones de estabilidad:** Mejorada la detección de razas femeninas, la deduplicación de muertes registradas, el respaldo de clase/raza y la limpieza de notas al compartir un objetivo con la hermandad.

#### Títulos Visibles e Información de Hermandad
- **Título honorífico de ODD al pasar el ratón y en el objetivo:** Al pasar el cursor sobre compañeros sincronizados (**Tooltip**) o al seleccionarlos (**TargetFrame**), se muestra su título honorífico de hermandad junto a un resumen compacto de bajas, logros y venganzas. Ambas opciones pueden activarse o desactivarse en **Ajustes**.
- **Columna `Ném / Mis` en Miembros:** La pestaña **Miembros** incorpora ahora el contador sincronizado de Némesis abatidos y misiones de caza completadas por cada compañero, junto al desglose completo en su tooltip.

#### Sonidos Personalizados e Iconos de Logros
- **Voces y alarmas aleatorias por género y prioridad:** Añadidos sonidos aleatorios personalizados para detección de gnomos en el Radar (*chico* y *chica*), muerte de gnomos (*chico* y *chica*), alerta de Némesis y alerta prioritaria para Némesis con misión activa, con botones de escucha directa (**Probar**) en **Ajustes**.
- **25 nuevos iconos de logros artesanales:** Ampliada la colección hasta **37 de 92** medallas con ilustración propia (completando toda la rama de Némesis y sumando los primeros hitos principales y de especialista Mago).

### English

#### Nemesis System & Proximity Radar
- **Reliable killer tracking & quick chat notes:** When slain by an Alliance player, the addon automatically records them in **My Nemeses** using available death details and prints an interactive `[Añadir nota]` / `[Editar nota]` link in chat to add context right away.
- **Visible Radar notes & combat-safe dismissal:** Radar popups now display saved player notes (`Info: ...`) directly on the alert card and can be dismissed safely even while in combat.
- **Automatic Threat Tiers:** Nemeses are automatically classified by repeat deaths inflicted on you (**3+ deaths:** orange `[PELIGRO]`; **5+ deaths:** crimson `[PRIORIDAD HORDA]`) across both the **Nemesis** tab and Radar popups.
- **Direct bounty creation & golden Radar highlight:** You can now launch **Crear Misión** straight from any personal Nemesis modal. Targets with an active guild bounty display a golden Radar border with reward text and kill progress (`e.g. 50g (0/2)`).
- **Reliability fixes:** Improved localized feminine race recognition, death event deduplication, class/race fallbacks, and clean author-note handling when sharing Nemeses with the guild.

#### Visible Addon Titles & Guild Roster Stats
- **Honorary ODD titles in Tooltip & Target Frame:** Hovering over synced guildmates (**Tooltip**) or targeting them (**TargetFrame**) now displays their honorary ODD title along with a compact summary of gnome kills, achievement points, and Nemeses avenged. Both options can be toggled in **Settings**.
- **Synchronized `Ném / Mis` column in Roster:** The **Roster** tab now displays each member's synced Nemesis takedowns and completed bounty contracts both in the table and in the hover tooltip.

#### Custom Random Audio & Achievement Artwork
- **Gender-aware and priority sound pools:** Added custom randomized sound effects for female/male gnome Radar alerts, female/male gnome deaths, Nemesis alerts, and active-bounty Nemesis alerts, complete with direct test buttons in **Settings**.
- **25 new hand-painted achievement icons:** Expanded custom achievement artwork to **37 of 92** medals (completing the entire Nemesis branch plus core kill milestones and Mage specialist medals).

---

## [1.2.2] - 2026-12-05

### Español

#### Correcciones Visuales
- **Corregido el aviso emergente de logros (Toast):** Solucionado el fallo por el cual el fondo oscuro tapaba el icono y los textos de notificación de logro desbloqueado, añadiendo además marco redondeado para el icono, ajuste de salto de línea en la descripción y botón de cierre acorde al diseño.

### English

#### Visual Fixes
- **Fixed Achievement Toast popup visibility:** Fixed a layering issue where the dark background frame covered the achievement icon and notification text, adding a rounded icon frame, clean description wrapping, and matching minimalist close button.

---

## [1.2.1] - 2026-12-05

### Español

#### Correcciones de Combate y Mascotas
- **Bajas atribuidas correctamente a Cazadores y mascotas:** El Gnomómetro y el rastreador Némesis ahora contabilizan las bajas realizadas por tu mascota, bestias invocadas o guardianes tanto en solitario como en grupo, incluso si no tenías al enemigo seleccionado en tu objetivo principal en el momento del golpe final.
- **Protección frente a bajas compartidas en grupo:** Se mantiene la atribución precisa para evitar contar bajas asestadas directamente por otro compañero de grupo.

#### Nuevos Logros del Sistema Némesis
- **23 nuevos logros de Némesis y Misiones de Caza:** Añadidos retos de venganza personal (`Deuda Saldada`, `Lista Limpia`, `Sin Cuentas Pendientes`, `Cobrando Intereses`, `No Fue Suerte`, `Sin Tiempo para Enfriarse`, `Memoria de Elefante`), cooperación con la hermandad (`El Chivato Oficial`, `Red de Vigilancia`, `Justiciero de la Horda`, `Patrulla de Venganza`, `Brazo Armado de Orgrimmar`, `Trabajo en Equipo`), raza/clase/Radar (`¿Gnomo y Encima Némesis?`, `Cazador de Sombras`, `Ojo del Radar`, `Enemigo Público de Azeroth`) y contratos de caza (`Se Busca`, `Patrocinador de Cacerías`, `Cazarrecompensas`, `Sicario de Orgrimmar`, `Contrato de Alto Riesgo`, `Palabra de Orco`).
- **Iconos artesanales en progreso:** Añadidas las primeras 12 ilustraciones propias estilo Warcraft para los nuevos logros de Némesis (el resto irá incorporándose progresivamente).

### English

#### Combat & Pet Tracking Fixes
- **Proper kill credit for Hunters & pets:** Both Gnomometer and Nemesis tracking now accurately credit kills landed by your pet, summoned beasts, or guardians in both solo and group play—even when the enemy wasn't your active primary target on the killing blow.
- **Accurate party kill attribution:** Preserves teammate kill ownership so killing blows confirmed for other party members are not double-credited.

#### New Nemesis Achievements
- **23 new Nemesis & Bounty Hunt achievements:** Added milestones for personal revenge, guild cooperation & shared targets, Radar reaction time, Alliance races, stealth Nemesis hunting, and bounty contracts (`Se Busca`, `Cazarrecompensas`, `Contrato de Alto Riesgo`, `Palabra de Orco`, and more).
- **Custom hand-painted icons:** Added the first 12 custom Warcraft-style achievement illustrations for the new Nemesis medals (with the remaining icons following in upcoming updates).

---

## [1.2.0] - 2026-12-04

### Español

#### Rediseño Integral Obsidian UI
- **Interfaz redondeada de alto contraste:** Ventana principal con borde exterior reforzado, tarjetas, paneles, modales (`Logros`, `Némesis`, `Misiones` y `Soundboard`), alerta del **Radar** y notificaciones **Toast** renovados con superficies oscuras redondeadas y acabado limpio.
- **Barra lateral unificada con iconos propios:** Navegación reorganizada en 7 secciones (`Cuartel General`, `Gnomómetro`, `Némesis`, `Logros`, `Miembros`, `Soundboard` y `Ajustes`) con iconos minimalistas teñidos dinámicamente según el tema activo, resaltado al pasar el cursor ajustado a cada botón y botón de acceso rápido al **HUD** en la cabecera.
- **Acabado mate satinado y los 7 temas refinados:** Botones y filtros con acabado mate limpio sin brillos estridentes, manteniendo una coherencia cromática completa en los 7 temas (`Orco Clásico`, `Magma`, `Vil`, `Rasganorte`, `Vudú`, `Druida` y `Paladín`).

#### Mejoras de Vistas y Usabilidad
- **Gnomómetro y Desahucios unificados:** Las estadísticas de **Zonas Calientes** y el historial de **Últimos Desahucios** (con filtros `Todos`, `Propios` y `Hermandad`) se integran ahora directamente dentro de **Gnomómetro**.
- **HUD compacto en pantalla:** Rediseñado como una barra horizontal compacta arrastrable con actualización instantánea de tema y contadores.
- **Pestañas renovadas:** Cuadrícula visual y filtros (`Todos`, `Completados`, `En Curso`) en **Logros**, botones claros de inspección (`Ver`) y confirmación de pago en **Némesis**, y panel de **Ajustes** organizado en bloques.

### English

#### Complete Obsidian UI Redesign
- **High-contrast rounded interface:** Main dashboard window with a thickened outer border, cards, panels, modals (`Medals`, `Nemesis`, `Quests`, and `Soundboard`), **Radar** popup alert, and **Toast** notifications redesigned with sleek dark rounded surfaces.
- **Unified 7-tab sidebar with custom icons:** Streamlined navigation (`HQ`, `Gnomometer`, `Nemesis`, `Medals`, `Roster`, `Soundboard`, and `Settings`) with minimalist icons tinted dynamically by the active theme, form-fitted hover highlights, and a quick **HUD** toggle button in the header.
- **Matte satin buttons & refined themes:** Updated all buttons and filters to a clean matte satin finish without harsh glare across all 7 themes (`Classic Orc`, `Magma`, `Fel`, `Northrend`, `Voodoo`, `Druid`, and `Paladin`).

#### View & Usability Improvements
- **Unified Gnomometer & Evictions view:** **Hot Zones** and **Recent Evictions** (with `All`, `Own`, and `Guild` filters) are now integrated directly into **Gnomometer**.
- **Compact on-screen HUD:** Redesigned as a compact draggable horizontal bar with live theme updates and stats counters.
- **Upgraded tab layouts:** Card grid layout and status filters (`All`, `Completed`, `In Progress`) in **Medals**, clearer `View` and `Confirm Payment` actions in **Nemesis**, and structured blocks in **Settings**.

---

## [1.1.1] - 2026-12-02

### Español

#### Mejoras de Interfaz y Temas Visuales
- **Botones 3D interactivos adaptados al tema:** Todos los botones de navegación principal, filtros y acciones en **PvP / Némesis / Misiones**, **Gnomómetro**, **Desahucios**, **Soundboard** y **Ajustes** cuentan ahora con marco biselado 3D, brillo al pasar el ratón y efecto de pulsación al hacer clic.
- **Colores coherentes en los 7 temas:** Actualizadas todas las paletas (`Orco Clásico`, `Hierro y Magma`, `Añublo Vil`, `Hielo Rasganorte`, `Vudú Trol`, `Espíritu Druida` y `Luz Sagrada`) para que tanto los botones activos como el brillo al pasar el cursor respeten fielmente el color del tema seleccionado.
- **Ajustes simplificados:** Eliminado el selector de **Rol preferido** y renovados los botones de escala (`-`, `+`, `100%`, `Auto-Ajustar`) y del interruptor del **HUD** (mantiene verde/rojo fijo para indicar su estado al instante).

### English

#### UI & Visual Theme Improvements
- **Theme-aware 3D beveled buttons:** Main navigation tabs, filters, and action buttons across **PvP / Nemesis / Quests**, **Gnomometer**, **History**, **Soundboard**, and **Settings** now feature a 3D beveled frame, hover glow, and click press feedback.
- **Consistent colors across all 7 themes:** Updated all theme palettes (`Classic Orc`, `Iron & Molten`, `Fel Blight`, `Northrend Frost`, `Troll Voodoo`, `Druid Spirit`, and `Holy Light`) so active buttons and hover highlights match the chosen theme cleanly.
- **Streamlined Settings:** Removed the **Preferred Role** selector and upgraded the scale controls (`-`, `+`, `100%`, `Auto-Adjust`) and **HUD** toggle button (keeping dedicated green/red state colors).

---

## [1.1.0] - 2026-12-02

### Español

#### Némesis Interactivos y Lista Compartida de Hermandad
- Al caer ante un jugador enemigo aparece el enlace interactivo `[Añadir a Némesis]` en el chat para registrar detalles de lo ocurrido y consultarlos posteriormente desde la lista.
- Nueva lista compartida de Némesis de hermandad con sincronización automática entre miembros conectados que usen el addon.
- Tracking automático de los Némesis de hermandad en el **Radar** con alerta visual y sonido propio.

#### Misiones de Caza sobre Némesis de Hermandad
- Nueva vista **Misiones** dentro de la pestaña **PvP** para fijar contratos de caza con número objetivo de bajas y recompensa.
- Cancelación global restringida exclusivamente al creador de la misión.
- Al completarse una misión suena el audio nativo de misión completada de WoW y aparece una ventana informativa tanto para el jugador que la completa (recompensa y pagador) como para el creador (a quién debe pagar).
- Confirmación de pago y cierre global por parte del jugador que completó la misión.
- Sincronización automática al conectarse para avisar al creador si alguien completó su misión mientras estaba desconectado.

#### Correcciones
- Corregido el enlace interactivo de logros compartidos en el chat para mostrar correctamente la puntuación, la fecha y el autor.
- Ajustada la barra de progreso dentro de los márgenes del modal de logros.

### English

#### Interactive Nemesis Details & Shared Guild List
- Being killed by an enemy player displays an interactive `[Añadir a Némesis]` link in chat to record incident details and inspect them later from the Nemesis list.
- Added a shared guild Nemesis list automatically synced between guild members using the addon.
- Guild Nemeses are now tracked by the **Radar** with visual alerts and a dedicated sound cue.

#### Guild Nemesis Bounty Missions
- Added a **Misiones** view inside the **PvP** tab to create kill-count bounties on guild Nemeses with custom rewards.
- Global mission cancellation is restricted strictly to the mission creator.
- Completing a mission triggers the native WoW quest-complete sound and displays a completion popup for both the finisher (reward and payer) and the creator (who to pay).
- Finisher-confirmed global closure once reward payment is received.
- Automatic login check notifies creators if their mission was completed while they were offline.

#### Fixes
- Fixed shared achievement chat links displaying swapped player names, timestamps, and point values.
- Fixed the progress bar in the achievement modal overflowing outside the card frame.

---

## [0.4.1-alpha] - 2026-11-26

### 🔄 Sincronización P2P y Resolución de Nombres
- **Normalización Unificada de Nombres:** Implementación de `NormalizeName` e `IsSamePlayer` en `API/Forever.lua`. Garantiza que las bases de datos locales, el Roster y los rankings no generen duplicados ni discrepancias entre nombres con o sin apellido/reino.
- **Actualización de Bajas en Tiempo Real:** Al recibir un anuncio de kill `KILL` de un compañero, su cuenta total de bajas se actualiza inmediatamente en la base de datos local y refresca la interfaz sin requerir esperas ni peticiones manuales.
- **Refresco en Vivo del Roster:** La pestaña Miembros (`RosterTab`) y el `HUD` ahora se actualizan reactivamente al recibir paquetes de presencia `HELLO`, réplicas `GOSSIP` o bajas `KILL`.
- **Búsqueda Flexible en Miembros:** `RosterTab` realiza búsqueda cruzada de estadísticas independientemente de cómo el cliente catalogue el nombre del miembro en la hermandad.

### ⚔️ Gnomómetro: Detección Robusta de Bajas
- **Resiliencia ante Restricciones de WoW Forever:** El observador de salud en combate registra las muertes directas del objetivo aunque el evento `PARTY_KILL` del servidor omita el autor o venga protegido por secretos de identidad del cliente (tótems, venenos, DoTs o daño indirecto).

### 🎨 Rediseño del Panel General (Cuartel General)
- **Modelo 3D Ampliado:** Modelo del personaje aumentado a 220x260px con soporte de rotación interactiva mediante arrastre con ratón.
- **Tarjeta de Puntos de Logro:** Nueva tarjeta dedicada para los Puntos de Logro integrada en la cabecera principal junto a las bajas personales y de hermandad.
- **Contratos Semanales Optimizados:** Reorganización espacial y ampliación de los contratos semanales deterministas en la zona inferior.

### 🔊 Soundboard: Ámbito Estricto de Grupo / Banda
- **Exclusión de Hermandad:** Las emisiones de audio del Soundboard quedan restringidas exclusivamente a grupos (`PARTY`) y bandas (`RAID`). Si el jugador no está en grupo, el sonido solo se reproduce en local, evitando spam en el canal de hermandad.

---

## [0.4.0-alpha] - 2026-11-26

### ⚔️ Radar de Proximidad Interactivo con Modelo 3D
- **Detección Anticipada en Mundo Abierto:** Alerte visual y sonora interactiva al detectar gnomos de la Alianza en placas de nombre, mouseover u objetivo visible.
- **Modelo 3D y Datos de Combate:** Muestra el modelo animado en 3D del gnomo enemigo, nombre con color de clase de WoW, nivel y distinción especial si es tu Némesis registrada.
- **Sistema de Colores por Nivel de Dificultad:** El borde de la alerta y el nivel del enemigo se adaptan dinámicamente al sistema oficial de dificultad de WoW (Gris, Verde, Amarillo, Naranja, Rojo).
- **Targeteo Seguro con Clic Izquierdo:** Macro seguro (`/cleartarget`, `/targetexact`) con soporte para nombres y apellidos completos de WoW Forever, libre de errores de taint y sin interferencias de ratón.
- **Voz Nativa de Gnomo:** Reproducción de la voz nativa de gnomo de WoW (`SOUNDKIT.GNOME_MALE_AGGRO`) y alerta de banda (`SOUNDKIT.RAID_WARNING`) a través del canal Master.
- **Comandos de Prueba In-Game:** Pruebas directas con `/odd radar` y `/odd sound [radar|kill|achieve]`.

### 🛡️ HUD Flotante Panorámico Horda (Alta Definición)
- **Textura HD Dedicada:** Marco de hierro forjado, remaches y blasones de Orgrimmar adaptado a proporción panorámica en alta definición.
- **Diseño Limpio y Ajustado:** Fondo oscuro central sin solapamiento de tela roja con estadísticas bien alineadas:
  - Bajas de hoy (verde) y de la semana (naranja).
  - Bajas personales acumuladas (dorado) y bajas totales de hermandad (cian).
- **Arrastre y Posición Persistente:** Mueve el HUD con clic izquierdo a cualquier parte de la pantalla; la posición se guarda automáticamente. Clic derecho abre el dashboard principal.

### 🗺️ Mapa de Zonas Calientes (Heatmap de Desalojo)
- **Top Áreas de Operación en el Gnomómetro:** Nueva sección interactiva en la pestaña Gnomómetro con barras visuales térmicas y porcentajes de las 4 zonas con mayor actividad de desalojo.
- **Agregación P2P:** Sincroniza las zonas con más bajas entre los compañeros de hermandad para reflejar el mapa colectivo de caza en vivo.

### 💬 Compartir Logros y Némesis por Chat (Shift + Clic)
- **Integración con el Chat:** `Shift + Clic` sobre cualquier logro en la pestaña Medallas o sobre una ficha de Némesis en la pestaña PvP pega automáticamente el progreso formateado en la ventana de chat activa para compartirlo con la hermandad o grupo.
- **Apertura Inteligente:** Si no tenías la caja de chat abierta, el addon la activa e inserta el enlace automáticamente.

### 📜 Títulos Honoríficos y Fichas en el Roster
- **Títulos Cómicos de Hermandad:** Asignación automática de títulos honoríficos en la pestaña Miembros según las bajas y medallas conseguidas:
  - *«El Fumigador Jefe»* (Líder en bajas de la hermandad).
  - *«Inspector de Desokupaciones»* (Líder en puntos de logro).
  - *«Azote de Manitas»*, *«Desalojador Élite»*, *«Cazarratas»*, *«Desokupador Novato»*, *«Coleccionista de Medallas»* y *«Aspirante»*.
- **Tooltips Enriquecidos:** Al pasar el ratón por los miembros de la hermandad, se despliega una tarjeta emergente completa con su nivel, clase, rol, bajas verificadas, puntos de medallas y estado.

---

## [0.3.5-alpha] - 2026-11-23

### 🏆 Sistema de Puntos de Logro
- **Puntuación por Dificultad:** Se asignan puntos (de 5 a 50 pts) a cada logro y medalla según su complejidad y rareza.
- **Visualización en la UI:**
  - En la pestaña **General** (`HQTab`), la ficha del personaje muestra la suma total de puntos de logro junto a la clase y nivel.
  - En la pestaña **Logros**, la cabecera resume el progreso en logros y puntos totales (`Progreso: X / Y logros • Puntos de Logro: X / Y pts`). Cada fila detalla los puntos que otorga la medalla.
- **Clasificación y Ordenación en el Gnomómetro:**
  - El Leaderboard de hermandad muestra tanto las bajas como los puntos de logro conseguidos (`X bajas • Y pts`).
  - Nuevos botones de filtrado rápido: **`[Más Bajas]`** (orden por gnomos abatidos) y **`[Más Puntos]`** (orden por puntuación de logros).
- **Sincronización P2P:** El protocolo de red incluye `ap` (achievement points) en el intercambio entre miembros de hermandad.

### 🎯 Sistema de Némesis en PvP
- **Sustitución de Historial:** La pestaña **PvP** reemplaza el registro genérico de partidas por un rastreador interactivo de Némesis.
- **Identificación de Agresores:** Registra a los jugadores de la Alianza que te derrotan, indicando su clase, zona, fecha y marcador de venganzas.
- **Estados de Búsqueda:** Clasificación dinámica con etiquetas `[BUSCADO]` (si te van ganando el marcador) y `[VENGADO]` (en cuanto igualas o superas las bajas).
- **Rangos de Honor:** Visualización del rango PvP oficial de WoW Forever (`GetPVPRankInfo`) en lugar de etiquetas numéricas genéricas.

### 🔊 Efectos de Sonido Personalizados
- **Módulo `Core/Audio.lua`:** Detección y reproducción nativa de efectos sonoros sin dependencias externas.
- **Eventos con Sonido:**
  - Sonido al abatir un gnomo (`Media/Sounds/kill.mp3` o `.ogg`).
  - Sonido al desbloquear un nuevo logro (`Media/Sounds/achievement.mp3` o `.ogg`).
- **Control en Ajustes:** Nueva opción de configuración para silenciar todos los sonidos del addon.

### 📢 Mensajes Dinámicos e Identidad en Hermandad
- **10 Frases Ingeniosas de Desalojo:** Al abatir un gnomo, el mensaje enviado al chat de hermandad elige aleatoriamente entre 10 frases cómicas y temáticas de Orgrimmar Desokupa.
- **Anuncio Natural de Logros:** Al desbloquear un logro se anuncia de forma limpia y directa al chat de hermandad: *"He conseguido el logro [Nombre del Logro]"*.
- **Nombre y Apellido Oficiales:** Adaptada la lectura de identidad para extraer el nombre y apellido completos tal como están registrados en el Roster de hermandad de WoW Forever (ej. `Holgar Stormaxe`).

### ⚡ Red, Rendimiento y Correcciones Críticas
- **Solución al Límite de 250 Bytes:** Corregido el desbordamiento en el canal de addon limitando el broadcast de talleres a las 2 profesiones primarias y añadiendo un fallback automático al codificador plano `S1`.
- **Deduplicación Estricta del Jugador Local:** Implementada la función `IsMe()` para comparar de forma insensible a mayúsculas nombres simples y nombres con reino (`Nombre`, `Nombre-Reino`, `Nombre Reino`). Corrige el bug donde el HUD y la pestaña General duplicaban las bajas del propio jugador sumándolas como si fueran de un compañero remoto.
- **Renombrado y Pulido de Pestañas:** Pestañas renombradas a *General, Gnomómetro, Logros, PvP, Profesiones, Miembros y Ajustes*. Retirados campos obsoletos de "Personaje Principal".
- **Ajuste de ScrollFrames:** Corregida la altura de todas las listas con scroll para evitar solapamientos con los botones inferiores.

---

## [0.1.8-alpha] - 2026-11-23

### ⚔️ Detección Directa de Bajas y Descarte de UnitCanAttack
- **Eliminación del bloqueo de `UnitCanAttack` tras la muerte:** En el momento exacto en que un jugador muere en WoW, `UnitCanAttack("player", "target")` pasa a devolver `false` porque un cadáver no es atacable. Esto provocaba que tanto `UNIT_HEALTH` como la comprobación de autoría en solitario descartaran la baja justo al producirse la muerte.
- **Doble resolución en `GetPlayerInfoByGUID`:** Soportada la estructura variante de retorno de `GetPlayerInfoByGUID` para asegurar que razas localizadas ("Gnomo") y en inglés ("Gnome") se validen siempre.

## [0.1.7-alpha] - 2026-11-23

### 🛡️ Protección de Motor contra Valores Secretos (Secret Values Taint)
- **Error en `UNIT_HEALTH` subsanado:** En WoW Camelot/Forever, los valores numéricos de vida (`UnitHealth`) o nivel (`UnitLevel`) durante el combate de jugadores de facción opuesta pueden estar encapsulados como `secret number value`. Las comparaciones directas en Lua como `hp <= 0` provocan una excepción de taint.
- **Validación Segura:** Todas las lecturas de salud, nivel y raza se realizan ahora con comprobación estricta de `ODD.API.Forever:IsSecret()` y `tonumber()` seguro, evitando excepciones en tiempo de combate.

## [0.1.6-alpha] - 2026-11-23

### ⚔️ Detección en Solitario, Mascotas y Tótems
- **Atribución Universal de Bajas:** Detecta kills tanto en solitario como en grupo. Añadido soporte para mascotas, tótems (Chamanes) y guardianes mediante `UnitTokenFromGUID` y `UnitGUID("pet")`.
- **Detección por `UNIT_HEALTH`:** Añadido observador en tiempo real de salud cero y muerte sobre el objetivo (`UnitHealth("target") <= 0` o `UnitIsDead("target")`), asegurando que las muertes por DoTs o golpes finales en solitario se registren inmediatamente aunque `PARTY_KILL` tarde o no despache payload.
- **Blindaje de Inspección de Auras:** Envuelto el escaneo de auras en `pcall` seguro con comprobaciones de tipo (`type(...) == "function"`) para prevenir errores de lua ante cualquier variación de API del cliente.

## [0.1.5-alpha] - 2026-11-22

### 🔍 Detección Infalible de Gnomos (Inspirado en arquitectura GRS)
- **Resolución nativa por `GetPlayerInfoByGUID`:** Implementada resolución directa de raza y nombre mediante el GUID del jugador muerto, exactamente como hace GRS. Si el gnomo muere, el cliente de WoW sigue conociendo su raza a través de su identificador permanente sin depender de que esté seleccionado en el objetivo.
- **Escáner pasivo de entorno:** Escucha activa de `NAME_PLATE_UNIT_ADDED`, `UPDATE_MOUSEOVER_UNIT` y `PLAYER_TARGET_CHANGED` para indexar gnomos presentes en el combate.
- **Doble escucha de muerte:** Activado fallback con `UNIT_DIED` si el evento de grupo `PARTY_KILL` no se dispara.

## [0.1.4-alpha] - 2026-11-22

### 🐛 Corrección Crítica en Detección de Bajas
- **Persistencia de metadatos de víctimas:** En el milisegundo en que un gnomo muere, el cliente de WoW limpia el token `"target"`. Se ha añadido una caché de combate que guarda automáticamente la raza, nombre, clase y nivel del gnomo durante el combate, permitiendo validar la baja aunque el jugador ya no lo tenga en el objetivo en el momento exacto del golpe final.
- **Robustez en parámetros de `PARTY_KILL`:** Añadida resolución de fallback para `attackerGUID` y `targetGUID` si el cliente despacha el evento sin payload directo.

## [0.1.3-alpha] - 2026-11-22

### ✨ Nuevas Características
- **Botón de Minimapa Nativo:** Creado botón circular en el minimapa con icono nativo de cabeza de gnomo (`INV_Misc_Head_Gnome_01`), borde oficial de Blizzard y efecto de brillo al pasar el ratón.
- **Interacción y Tooltip:**
  - Clic izquierdo: Abre o cierra el panel del dashboard.
  - Clic derecho o Shift+Arrastrar: Permite mover libremente el botón alrededor del borde del minimapa en 360°, guardando la posición en los ajustes.
  - Tooltip: Muestra información de ayuda y el contador total de gnomos abatidos en tiempo real.

## [0.1.2-alpha] - 2026-11-22

### 🐛 Correcciones
- **Error en `UnitAura` (attempt to call a nil value):** En el motor moderno de WoW Forever, la función clásica global `UnitAura` está retirada. Se ha adaptado la detección de auras a `C_UnitAuras.GetAuraDataByIndex` con compatibilidad hacia atrás segura.

## [0.1.1-alpha] - 2026-11-22

### 🪓 Interfaz y Arte
- **Marco Temático Horda / Orgrimmar:** Integrado marco personalizado con maderas oscuras, hierro forjado, púas orcas y trofeos cómicos de cabezas de gnomos abatidos en las esquinas.
- **Transparencia Nativa:** Textura en canal alfa puro de 32 bits (`1024x1024`), sin halos ni artefactos blancos residuales.
- **Prioridad Visual en Pantalla:** Configurado `FrameStrata = HIGH` y `Toplevel(true)` para que la ventana y el marco ornamental permanezcan siempre por delante de las barras y elementos de la interfaz.
- **Visualizador 3D del Personaje:** Añadido modelo 3D interactivo en vivo en la pestaña Cuartel General con fondo transparente y rotación libre en 360° mediante arrastre con el ratón.
- **Alineación de Roster:** Espaciado corregido entre los estados de conexión `[ON]` / `[OFF]` y los nombres de personaje.

### ⚙️ Automatización y Fluidez
- **Retirados botones manuales innecesarios:**
  - Eliminado el botón manual "Refrescar Roster": el roster se solicita y refresca automáticamente al seleccionar la pestaña.
  - Eliminado el botón manual "Re-escanear": las habilidades y recetas del jugador se inspeccionan y actualizan automáticamente al entrar a Talleres.
  - Eliminado el botón manual "Sincronizar hermandad": el protocolo de sincronización P2P emite automáticamente la señal de presencia al abrir la ventana y entrar a Cuartel General.
- **Deduplicación en Talleres:** Corregido el listado de artesanos para evitar que el jugador local aparezca dos veces (como observado localmente y como declarado sincronizado).

### 🏆 Catálogo Ampliado de Logros (33 Medallas)
- **Nuevos logros por situación especial:**
  - *Pisotón Desprevenido:* Abate a un gnomo mientras come o bebe (con memoria de combate de auras previas).
  - *Pisa-flores:* Abate a un gnomo que se desplace en Mecazancudo.
- **Nuevos logros por territorio:**
  - *¡A mi casa no entras!:* Abate a un gnomo en Durotar o Los Baldíos.
  - *Safari en Tuercespina:* Abate a 5 gnomos en Vega de Tuercespina.
  - *Trabalomas No se Negocia:* Abate a 5 gnomos en Laderas de Trabalomas.
  - *Visita a Domicilio:* Abate a un gnomo en Dun Morogh o puertas de Gnomeregan.
  - *Control Portuario:* Abate a un gnomo en Bahía del Botín o Trinquete.
  - *Desokupa Global:* Abate gnomos en al menos 10 zonas distintas de Azeroth.
- **Nuevos logros por racha y cooperación:**
  - *Doble Desahucio:* 2 gnomos abatidos con menos de 60 segundos de diferencia.
  - *Desokupación Exprés:* 3 gnomos abatidos en menos de 5 minutos.
  - *Jornada Laboral Completa:* 5 gnomos abatidos en una misma sesión de juego.
  - *Comité de Desahucio Masivo:* 10 gnomos abatidos en grupo con compañeros de hermandad.
- **Corrección de Iconos:** Sustitución de rutas inexistentes en el cliente clásico por iconos oficiales y universales del catálogo de Blizzard.

### 🛠️ Comandos
- **Comando `/odd reset` (o `/odd wipe`):** Permite reiniciar la base de datos local y purgar registros temporales en un solo paso con `/reload` automático.

---

## [0.1.0-alpha] - 2026-11-22

### Versión Inicial
- Estructura base nativa para WoW Forever (Interface 16001).
- 6 pestañas principales: Cuartel General, Gnomómetro, Frente PvP, Talleres, Roster y Ajustes.
- Tracking de bajas de gnomos con `PARTY_KILL` y verificación estricta de raza y autoría.
- Red P2P y protocolo de sincronización incremental mediante `C_ChatInfo`.
