# Ashfall 3D — Release History & Changelog

**Studio:** DCQuijano Studios  
**Repository:** https://github.com/dcquijano/ashfall-3d-story  

---

## v3.0.0 — Dynamic Biomes, Weather, Season 1 (The Ashen Curse), AAA Game Hub, Adventure Mode & Quest Journal (2026-12-10)
### Dynamic Biome Management & 8 New Expanded 3D Regions (22 Total Biomes)
- Introduced reusable `BiomeDef` Godot Resources (`scripts/biome_def.gd`) and centralized `Biomes` registry (`scripts/biomes.gd`) preserving all **14 Canonical Story Realms** and adding **8 Expanded Explorable Regions**:
  - **Forsaken Forest**, **Frozen Highlands**, **Forgotten Sands**, **Ashen Badlands**, **Rotting Marshlands**, **Crimson Kingdom**, **Shattered Void**, and **Drowned Coast**.
- Generated 16 seamless 512×512 PBR diffuse + Sobel normal textures (`tools/generate_biome_textures.gd`) and upgraded `Dungeon3D` with multi-layered 3D biome scenery kits, custom mountain horizon palettes, optional external `.glb`/`.gltf` scene drop-in support, LOD `visibility_range_end` culling, 8 Regional Bosses, and biome-specific crafting materials.

### Dynamic World Weather, Day/Night Cycle & 4 Environmental Seasons (`scripts/weather_mgr.gd`)
- Added independent world weather supporting **9 conditions** (*Sunny, Cloudy, Thunderstorm, Blizzard, Sandstorm, Ashfall Storm, Heavy Fog, Blood Moon, Cosmic Storm*), configurable day/night solar lighting, Spring/Summer/Autumn/Winter environmental tints, pooled 3D `MultiMesh` precipitation/ash/snow/sand particles, procedural weather ambient loops in `Sfx`, combat-safe fog caps, and Host multiplayer sync.

### Eternal & Seasonal Realms + Season 1: The Ashen Curse (`scripts/season_def.gd`, `scripts/season_mgr.gd`)
- Implemented strict **Eternal Realm** vs. **Seasonal Realm** isolation with automatic, non-destructive migration of all v2.1.0 saves into the Eternal Realm (`Save Schema v10`).
- Launched complete playable **Season 1 — The Ashen Curse**: Ashen Corruption Zones, Cursed enemy variants, 5 temporary upgradable Ashen Relics, **Vaelkor, the Ashen Sovereign** (custom 3D boss rig in `Rig3D`, 3 escalating combat phases in `Enemy3D`, and real-time 3D cinematic intro), a **7-Chapter Seasonal Journey**, Daily/Weekly/Seasonal Objectives, and a **100-Tier Free Cosmetic Reward Track** (zero pay-to-win).
- Configured **Seasons 2–10** as non-playable upcoming roadmap resources (`Blood Moon` through `The Apocalypse`), plus idempotent backed-up **End-of-Season Rollover** and a **Safe Overflow Hero Archive Vault**.

### AAA Game Hub (`[G]`), Quest Journal, 12 Dynamic World Events, Adventure Mode & 3D Cinematics
- Built `UITheme` (`scripts/ui_theme.gd`) and `HubUI` (`scripts/hub_ui.gd`) connecting live game state across **RPG** (live 3D rotating hero with visible equipment rarity visuals, stats, build swap, regional crafting, mounts/pets/titles, endgame), **Adventures** (World Events with live Featured *Ashen Invasion*, Nightmare/Corrupted/Abyss/Ascension Dungeons, Bounties, Elite Hunts, 4 Titans + Vaelkor, 22-Biome Browser), **Main Quest & Quest Journal** (`scripts/quest_mgr.gd`), **14-Act Story Timeline & Codex** (`scripts/cinematic_mgr.gd`), and **Season Dashboard**.
- Upgraded `CreatorUI` (Eternal/Seasonal realm picker + unlocked Campaign Skip), `RosterUI` (realm badges), `WorldMapUI` (22-biome filterable Atlas + live event countdowns), `Hud` (Hub button + weather/time bar + active event tracker), `NetCoop` (realm/season handshake validation, cross-realm trade isolation, weather/event/quest RPC sync), and `Rankings` + Cloudflare Worker relay + GitHub Actions workflow (separated Eternal vs. Season 1 leaderboards with verification tags).

### Validation & Testing
- Verified via Godot 4.7.2 headless automated suite (`tools/test_expansion.gd`): **41/41 assertions passed** covering v2.1.0 save migration, all 22 biomes, 12 classes / 24 builds, strict 1.0% Legendary loot rate, 9 weathers, Vaelkor 3-phase combat, 100-tier track anti-duplicate claims, 12 world events, crafting, rankings isolation, and idempotent season rollover.

---

## v2.1.0 — Colossal World Boss Raids, 4 New Story Acts (14 Realms), 7 Dungeon Layouts, Fair Rebalance & Deep FPS Optimization (2026-12-05)
### Fair Progression & Combat Rebalance (Owned Mounts & Hero Saves 100% Preserved!)
- **Tamed Overpowered Mounts & Pets + Raised Shop Prices**:
  - Reduced Mount & Pet stat bonuses by ~60% so combat stays fair, tactical, and rewarding, while keeping your already-owned Mounts (`Celestial Winged Steed`, etc.), Pets, Hero levels, items & gold **100% untouched** (`Save Schema v8`).
  - Raised Mount Stables prices (`1,200G` up to **`25,000G + 15 Arcane Crystals`**) and Pet Menagerie prices (`900G` up to **`20,000G + 12 Arcane Crystals`**), plus Arcane Crystal pricing (`350G` single / `1,500G` 5-pack) and tamed Crystal stat rolls.
- **Fair Skill, Stat & Item Caps Across All 12 Classes**:
  - Balanced skill multipliers, storm strike counts, buff percentages, and Skill Rank scaling (`+10% Damage / -3% Cooldown & Cost` per rank instead of `+18%`).
  - Added smooth diminishing returns past 25 allocated stat points, tapered high-floor item scaling so Floor 25+ gear stays strong without breaking the game, capped Blacksmith Varek's **Temper Weapon (`+6%`, max 5/5)** and **Reinforce Armor (max 5/5)**, and added clean combat caps (`60%` Crit Chance, `2.50x` Crit Multi, `4.2x` Damage Multi, `2.25x` Attack Speed).

### 4 Brand-New Story Acts (Acts XI–XIV · 14 Total Realms) & 7 Dungeon Layouts
- Expanded the Story Campaign from 10 → **14 Full Story Acts & 14 Seamless PBR Biomes** (updated across the **14-Realm Waypoint Map** & **14-Realm Story World Atlas**):
  - **Act XI — Obsidian Ash Wastes** (*Boss: Ignis-Vael, Ember Sovereign*)
  - **Act XII — Emerald Witchwood Bog** (*Boss: Morvanna, Mire Matriarch*)
  - **Act XIII — Clockwork Brass Bastion** (*Boss: Chronos-IX, Automaton Warden*)
  - **Act XIV — Eclipse Throne of Eternity** (*Boss: Nyxarion, the Eclipse God*)
- Expanded procedural dungeon generation from 4 → **7 Distinct Dungeon Layouts** (*Grand Labyrinth*, *Crossroads Fortress*, *Twin-Wing Cathedral*, *Catacomb Spiral*, *Colosseum Arena*, *Sunken Ruin Citadel*, *Obsidian Gauntlet*) + **8 Dynamic Dungeon Modifiers**!

### Colossal 3D World Boss Raids (`[W]` · Solo & 4-Player Co-Op!)
- Added **4 Rotating Colossal 3D World Boss Titans** inside a dedicated **World Boss Colosseum Arena** (launch anytime via HUD **`[W] World Boss`**, Waypoint Map, or Full Map `[M]` — fully synced in **4-Player Co-Op**!):
  - **Ashava, the Pestilent Titan** · **Valkorath, the Obsidian Colossal** · **Avarice, the Gold-Cursed Behemoth** · **Malakor, the Eclipse Devourer**.
- Defeating a World Boss grants the **World Slayer Buff (`+12% Damage, +25 Armor` for 3 min)**, drops a fair **Titan Raid Cache** (2 Rare/15%-Legendary gear rolls + 2–3 Arcane Crystals + Gold), increments persistent `world_boss_kills`, and rotates to the next Titan!

### Deep 3D FPS Optimization (High-Floor Smoothness!)
- Added **GPU Mesh & Material Caching** in `Rig3D` so 100+ 3D enemies share ~45 meshes and ~60 PBR materials instead of allocating thousands of duplicate GPU resources.
- Disabled dynamic shadow-map casting on normal non-boss/non-elite trash mobs (slashing shadow draw calls by ~85% while keeping crisp shadows on Heroes, Mounts, NPCs, Elites, Bosses & World Bosses).
- Added strict **distance culling** on distant enemies, destructible props, off-screen braziers (`visible = false`), O(k²) combat separation filtering, and a clean per-room mob growth cap on Floor 25–100!

---

## v2.0.0 — Solo Mode & Real 4-Player Co-Op Multiplayer (LAN & Online IP) (2026-12-05)
### Solo & 4-Player Co-Op Multiplayer Lobby (`[N]`)
- Added explicit **Solo Mode (Offline)** and **4-Player Co-Op Multiplayer (Host & Join via LAN or Online IP)** powered by Godot 4's native **`ENetMultiplayerPeer`** (`UDP Port 24565`):
  - **Title Screen & In-Game `[N] Solo / Co-Op` Lobby**: Choose **1. Solo Mode**, **2. Host Co-Op Server** (with live LAN IP display & 1-click **Copy IP:Port**), or **3. Join Co-Op Party** (enter Host IP & Port and bring any of your **10 Saved Heroes**!).
  - **100% Deterministic Shared 3D Realms**: Host and all joining friends generate the **exact same 3D Dungeon layout, rooms, shrines, hidden treasure vault, town gates, biome, and Story Difficulty** from a shared realm seed!
  - **Full 3D Remote Co-Op Teammates**: See every friend in real-time 3D with their exact **Class, Body, Muscle, Hair, Beard, Costume (Archangel wings, Frostborne, etc.), Rideable Mount, Weapons, Combat Animations, glowing emerald Party Ring, floating Name/Level/HP nameplate**, and **Minimap / Full Map ally markers**.
  - **Shared Co-Op Combat, Bosses & Scaling**: Authoritative Host combat & enemy sync (`+45%` HP per extra co-op player), shared Shrine activations, shared Skill VFX, shared Realm warps, and safe Host-disconnect fallback straight to Solo Mode without ever losing hero saves!
  - **Live Co-Op Party HUD & Built-In Party Chat**: Top-left live Party Frames with teammate portraits & HP bars, plus real-time **Co-Op Party Chat** inside the `[N]` Lobby.

---

## v1.9.0 — 12 Playable Hero Classes & 10-Slot Multi-Character Save Roster (2026-12-05)
### 4 Brand-New Playable Hero Classes (8 → 12 Total Heroes, 24 Meta Builds!)
- **#9 Monk (`S-TIER`)** — *Chi | Martial Mystic*: Bare-arm muscular Shaolin warrior with golden prayer beads, Dragon Quarterstaff & glowing chi fists. Builds: **Seven-Sided Strike `[S]`** & **Wave of Light `[A]`** (7 new skills).
- **#10 Demon Hunter (`S-TIER`)** — *Hatred | Crossbow Slayer*: Hooded obsidian slayer with scarlet scarf & twin hand-crossbows with glowing ember bolts. Builds: **Multishot Strafe `[S]`** & **Vengeance Rain `[A+]`** (7 new skills).
- **#11 Blood Knight (`A+ TIER`)** — *Sanguine | Crimson Lancer*: Gothic vampire-slayer in spiked scarlet-obsidian plate wielding a towering Crimson Blood Halberd. Builds: **Crimson Halberd `[A+]`** & **Swarm of Bats `[A]`** (7 new skills).
- **#12 Ronin (`A+ TIER`)** — *Focus | Shadow Blade*: Battle-hardened dark-fantasy samurai wearing lacquered lamellar armor, kabuto crest & gleaming azure-runed Odachi Katana. Builds: **Iaido Shadow Slash `[S]`** & **Tempest Katana `[A]`** (7 new skills).
- Added **4 custom painted dark-fantasy class portraits** (`monk.png`, `demon_hunter.png`, `blood_knight.png`, `ronin.png`) and upgraded the Title Screen to a clean **4×3 12-Hero Roster Grid** (`[1]`–`[9]`, `[0]`, `[-]`, `[=]`).

### Multi-Character Save Roster (Up to 10 Saved Characters!)
- Added a full **10-Slot Hero Character Roster (`[H] Heroes · N/10`)** right on the Title Screen:
  - Create and play **up to 10 independent saved characters** without EVER overwriting existing heroes!
  - Existing heroes (e.g., your legacy `savegame.json` hero) automatically migrate safely into **Slot #1** on first launch (`Save Schema v7`).
  - Creating a new hero automatically claims the next open slot (`#2..#10`), or you can pick any empty slot inside the Roster modal.
  - Switch seamlessly between any of your 10 saved characters (each preserving its own Class, Appearance, Costume, Level, Gold, Crystals, Mounts, Pets, Story Difficulty, Equipment, Bag & 10-Act Progress), or safely delete unwanted slots with 2-click confirmation.

---

## v1.8.0 — 5 Story Difficulties, Auto Random Skills, Completed Quest Hide & Boss DONE Badges, Hard Gold Economy (2026-12-05)
### 5 Story Difficulty Tiers Before Hero Selection (Mobs & Bosses Scale!)
- Added a **5-Tier Story Difficulty Selector** right on the **Title Screen BEFORE choosing your Hero**:
  - **Easy** (*0.65x Mob HP, 0.60x Dmg, -1 Mob/Room*)
  - **Normal** (*1.0x Mob HP, 1.0x Dmg — Classic Campaign*)
  - **Hard** (*1.55x Mob HP, 1.45x Dmg, +1 Mob/Room, +25% XP*)
  - **Hell** (*2.35x Mob HP, 2.05x Dmg, +2 Mobs/Room, 3-Affix Elites, Faster Bosses, +55% XP*)
  - **Nightmare** (*3.40x Mob HP, 2.85x Dmg, +3 Mobs/Room, Brutal Relentless Bosses, +90% XP*)
- Active difficulty badge displays across the **Title Screen**, **Build Picker**, **Hero Frame**, **Enemy/Boss Target Bar**, **Waypoint Map**, and **Pause Menu**, and saves additively in **Save Schema v6** without resetting existing heroes.

### Hide Completed Chapter Quests & Mark Boss Lair / Acts DONE ✓
- Once an Act's Boss is slain (e.g., Chapter 1 / Act I), the **HUD Quest Tracker automatically hides** for that completed chapter — and stays hidden even if you revisit Act I later! The right-side HUD toolbar glides cleanly up beneath the minimap with zero wasted space.
- Upgraded the **10-Realm Waypoint Map (`[E]`/`[H]`)** and **Full Story Atlas (`[M]`)** so both the **Boss Lair** row and every defeated **Act I–X** row display a bright emerald **`DONE ✓`** badge (*"Boss Defeated · Chapter Complete ✓"*) immediately once the boss is killed.

### Auto Add Random Skills in Skill Book (`[J]`)
- Added an **`Auto Random Skills`** button to the Skill Book footer that automatically distributes all available Skill Points randomly across your hero's class skill pool (up to Rank 5/5), with audio/visual feedback and instant auto-save.

### Harder Gold Economy (Low Gold Drops & Low Item Sell/Salvage Value)
- Lowered **Gold Drop Rate & Amounts** across monsters (`25%` chance, low coin piles), barrels (`18%`), chests, elites, bosses, shrines, Torin Slayer Bounties (`3g/kill`), and Mayor Civic Grants (`12g/shrine + 35g/boss`).
- Lowered **Item Salvage / Sell Values** significantly (e.g., Item Level 7 Rare gear salvages for **`21 gold`** instead of `153 gold`, Uncommon `4–9 gold`, Common `2–4 gold`, Legendary `26 + 3×ilvl`) so earning gold is genuinely rewarding and challenging.

---

## v1.7.0 — 10-Act Story & 10 Realms Expansion, Random Dungeon Layouts/Modifiers & Fixed Auto-Updater (2026-12-05)
### Fixed AshfallSetup.exe Update Download & UI
- Fixed **UPDATE — Download Latest Build** in `AshfallSetup.exe`:
  - Updated GitHub repository endpoints to canonical **`dcquijano/ashfall-3d`** (with automatic multi-mirror fallback across `codeload.github.com`, `github.com/archive`, and `ashfall-3d-story`, plus local-package fallback when offline).
  - Upgraded to live streaming `HttpWebRequest` download showing real MB transfer progress and automatic retries.
  - Added **self-updating executable rename-swap** (`AshfallSetup.exe` → `AshfallSetup.old.exe`) fixing the `UnauthorizedAccessException` error when running Update from an installed copy!
  - Disabled WinForms `&` mnemonic stripping (`UseMnemonic = false`) so every label (`SETUP & MAINTENANCE`, `Fresh Install & Shortcuts`, `Verify & Restore Files`, `Keep Hero Save Files & Settings on Uninstall`) renders cleanly.

### 4 Brand-New 3D Realms & Story Acts (10 Realms / 10 Acts Total!)
- **Act VII — Sunken Abyssal Reef** (*Tides of the Drowned Temple*): Bioluminescent turquoise coral spires, pearl temple columns, drowned reef mountains, Boss **Thalassor, the Tide Leviathan**.
- **Act VIII — Astral Void Spire** (*Shattered Constellation*): Cosmic obsidian star-monoliths, floating amethyst rings, nebula crags, Boss **Xal'korath, the Void Weaver**.
- **Act IX — Crimson Blood Citadel** (*Court of the Scarlet Moon*): Gothic crimson marble pillars, ruby chalices, scarlet banners, blood-moon peaks, Boss **Lord Valerius, Blood Sovereign**.
- **Act X — Golden Sky Sanctum** (*Throne of the Fallen Archon*): Sunlit white-and-gold marble colonnades, floating golden sun-rings, cloud-alpine peaks, Boss **Aurelion, the Fallen Archon**.
- Added **4 seamless 512x512 PBR diffuse + normal map floor textures** (`floor_reef`, `floor_void`, `floor_crimson`, `floor_celestial`) and upgraded both the **Waypoint Map (`[E]`/`[H]`)** and **Full Story Atlas (`[M]`)** to showcase all **10 Realms**.

### Enhanced Random Dungeons, Treasure Vaults & Dynamic Realm Modifiers
- Added **4 distinct procedural dungeon floor layouts** rolled automatically on every floor & random expedition (*Grand Labyrinth*, *Crossroads Fortress*, *Twin-Wing Cathedral*, *Catacomb Spiral*).
- Added a **Hidden Golden Treasure Vault Room** on every floor with 2 Golden Chests + 1 guaranteed **Arcane Crystal**, fast-travelable from the Full Map & Waypoint menu.
- Added **5 Dynamic Random Realm Modifiers** (*Blood Moon*, *Crystal Surge*, *Gilded Vaults*, *Warband Ambush*, *Arcane Tailwind*) boosting Gold, Crystals, Chests, or Monster density!

---

## v1.6.0 — Muscular 3D Humans & Mobs, Costume Fix, Realistic NPC Houses, Mounts & Pets, Crystals & 1% Legendary Loot Overhaul (2026-12-05)
### Costume Fix & Realistic Muscular 3D Humans (All 8 Heroes, NPCs & Mobs)
- Fixed the **Frostborne Warlord costume bug** (replaced oversized bright-white cone collar & dome with a snug weathered wolf-pelt mantle and open-face Nordic Viking frost helm, and fixed oversized white collar rings on Mayor Aldric & Royal Noble).
- Fixed **detached floating weapons** (including the Barbarian Waraxe head, Rogue daggers, Paladin flail, Spiritborn glaive & mob weapons) by anchoring every weapon cleanly along a local hand-gripped `_weapon_root`.
- Upgraded all **8 Heroes, 8 NPCs, Town Guards, and Humanoid Mobs** with sculpted 3D human musculature (dual pectoral curves, abdominal core, trapezius, deltoids, sculpted biceps/quads/calves, exposed muscular arms for Barbarian, Spiritborn, Blacksmith Varek & Blood Marauders).
- Added **3 new realistic 3D monster archetypes**: **Blood Marauder** (muscular dual-axe raider), **Dread Knight** (horned obsidian greathelm & burning greatsword), and **Blight Shaman** (antlered totem caster).

### Realistic 3D NPC Houses, Blacksmith Weapon Racks, Stables & Richer Map
- Upgraded every Sanctuary NPC's building into a detailed, PBR-textured half-timbered 3D house/workshop with X-bracing, mullioned glowing windows, stone steps, hanging wrought-iron lanterns, and randomized exterior props (barrels, crates, firewood).
- Added a **3D Forge Furnace, Quenching Barrel & Forged Weapon/Shield Display Rack** at Blacksmith Varek's smithy, **Royal Mount Stables with a live tethered 3D Warhorse** beside Quartermaster Torin, **orbiting Arcane Crystals** at Mystic Lyra's spire, **Elixir Shelves** at Alchemist Seraphina's cottage, and radial flagstone walkways + wrought-iron street lamps across Ashfall Town.

### Rideable 3D Mounts, 8 Companion 3D Pets & Arcane Crystal Random Stats
- Added **6 Rideable 3D Mounts with Stats** in Quartermaster Torin's Royal Mount Stables (*Ashfall Warhorse, Sunscorch Strider, Frostfang Direwolf, Emerald Stalker, Obsidian Nightmare, Celestial Winged Steed*) — press **`[R]`** or click the HUD Mount button to ride with galloping 3D mount animations!
- Added **8 Collectible 3D Companion Pets with Stats** (*Sanctuary Hound, Cinder Fox, Glacier Owl, Shadow Raven, Emerald Panther Cub, Pharaoh's Scarab, Abyssal Familiar, Ember Wyrmling*) that follow your Hero in 3D and boost combat stats & gold pickup range.
- Added **Arcane Crystals** (buyable with Gold in Shop or `[U] Custom Hero Stats`, and dropped by monsters/elites/bosses) to **roll permanent random bonus stats** (Uncommon/Rare/Epic/Legendary tiers) and **Crystal-Reforge** equipped Weapon/Ring/Amulet affixes!

### 1.0% Legendary Kill Drop Rate & Prominent Uncommon Loot Display
- Tuned monster kill drops to an exact **1.0% Legendary** drop rate (`+10% Rare, +27% Uncommon, +4% Arcane Crystal`), promoted Tier 1 to vibrant **Emerald Green Uncommon** with bright 3D light beams, crisp `[Uncommon]`, `[Rare]`, and `[LEGENDARY]` floating ground nameplates, and a live Drop Rates display across Shops and Satchel (`[I]`).
- Upgraded Save Schema to **v5** (100% additive — preserves existing saves, items, story, gold & stats while adding Mounts, Pets & Crystals).

---

## v1.5.1 — Full Story/Level/Gold/Stats Auto-Save & Window Focus Stability Fix (2026-12-05)
### Window Focus Stability (Clicking Chrome / Other Apps Outside Game)
- Added `NOTIFICATION_APPLICATION_FOCUS_OUT` / `NOTIFICATION_WM_WINDOW_FOCUS_OUT` & `NOTIFICATION_WM_CLOSE_REQUEST` handling in `main3d.gd`: clicking Google Chrome or any outside window now keeps Ashfall 3D cleanly open and stable, pauses Free-Mouse camera & movement cleanly, and auto-saves your Hero before switching focus or closing via `[X]`.
- Fixed `Settings.apply_to_engine()` re-applying Win32 window flags on floor transitions, detached `Ashfall.exe` cleanly via `UseShellExecute = true`, and disabled accidental single-press `[ESC]` exit on the Title Screen.

### Full Story, Level, Gold, Stats & Item Persistence (Zero Resets!)
- Upgraded save schema to **v4**: now saves and restores **Full Story Progress** (`completed_acts`, `highest_floor`, `shrines_done`, `boss_slain`, `story_seen_floors`, `mayor_grant_claimed`) alongside Level, XP, Gold, Potions, Custom Stats, Stat Points, Skill Ranks, Equipment, and Bag items.
- Added continuous debounced auto-save on picking up gold/items, kills, shrine activations, boss defeats, stat/skill spending, equipping/salvaging, and window focus-out/close.
- Isolated `--autotest` save/config paths so automated tests can never overwrite a player's real `savegame.json`.
- Fixed Quest Tracker header clipping on long expedition biome titles.

---

## v1.5.0 — Realistic PBR 3D Heroes, Curved Feathered Wings, Ornate Weapons & Visceral 3D Blood/Gore (2026-12-05)
### Realistic 3D PBR Characters, Armor, Wings & Weapons
- Generated procedural triplanar **PBR Albedo + Normal Map textures** for hammered steel armor, woven medieval cloth & leather, aged oak wood grain, and organic human skin — matching the detail level of the normal-mapped stone floors.
- Replaced flat wing primitives with **sculpted curved 2-tier feathered 3D Archangel wings** (`SurfaceTool` tapered flight feathers + gilded coverts + gentle live wing-beat animation) and a delicate twin-ring halo.
- Upgraded Hero & NPC silhouettes with **layered riveted medieval pauldrons**, chestplate center ridge & leather baldric cross-strap, fuller cranial hair with sideburns, and **ornate fantasy weapons** (banded oak staves with forged 3-prong faceted crystal crowns & rune rings, crossguarded tapered daggers).

### Visceral 3D Blood, Arterial Mist & Tumbling Gore Gibs
- Upgraded floor blood splatters to **clearcoat-glistening wet arterial puddles** (`roughness = 0.06`, `clearcoat = 1.0`) with coagulated deep centers and 8 directional arterial splatter droplets.
- Added **3D arterial blood mist clouds** on critical hits & kills and **3D tumbling gore & shattered bone gibs** that fly outward, bounce off stone flagstones with realistic physics, and smear trailing blood puddles.

---

## v1.4.0 — Mountains Horizon, Full Story Map, Jewelry/Weapon Shops & Black-Screen Fix (2026-12-05)
### Installed Copy Black-Screen Fix (100% Resolved!)
- **AshfallSetup.exe** now automatically initializes Godot's `.godot/global_script_class_cache.cfg` and imported asset cache (`--headless --import --quit`) during Install, Update, and Repair.
- **Ashfall.exe** also checks for `.godot/global_script_class_cache.cfg` on launch and auto-initializes it once if missing — ensuring installed or unzipped copies NEVER boot to a black screen.

### Realistic 3D Mountains, Biome Sky & Full Story World Map (`[M]`)
- Added a **360° sculpted procedural 3D mountain range horizon** surrounding every realm with biome elevation strata (alpine snow-dusted granite, misty jungle ridges, sun-baked desert canyon mesas, glacial snow peaks, volcanic magma cones) and dynamic **`ProceduralSkyMaterial`** skies.
- Added the full-screen **`[M]` Full Map & Story Atlas** (`WorldMapUI`):
  - **Tab 1 — Full Floor Map ("See All Map")**: Shows the entire current map layout, all NPCs, Shrines, Boss Lair, one-click **Reveal Full Minimap Fog**, and direct click-to-warp pins.
  - **Tab 2 — 6-Realm Story Atlas**: Illustrated continental map linking all 6 Story Realms across painted mountain ranges with one-click travel.

### Rings, Amulets & Weapons Merchants + Expanded Gear Pool
- **Mystic Lyra**: Dedicated **Purchase Enchanted Ring** and **Purchase Arcane Amulet** options alongside Mystery Relics.
- **Quartermaster Torin**: Dedicated **Purchase Garrison Weapon** and **Purchase Garrison Armor** alongside Bounties & Sellswords.
- **Blacksmith Varek**: Added **Forge Random Weapon** alongside Temper Weapon, Reinforce Armor, and Salvage.
- Expanded `Items` weapon, ring, and amulet tables with themed fantasy gear and offense/crit-biased jewelry affixes.

---

## v1.3.0 — Official Release (2026-12-05)
### Patch-Safe Additive Hero Saves (Zero Character Resets!)
- Upgraded Hero Save schema to **v3** (`user://savegame.json`) with **atomic temp-file writes**, automatic rolling backup recovery (`user://savegame.bak.json`), and versioned pre-patch backups (`savegame_backup_v<ver>.json`).
- Every future patch performs **additive merging** — existing characters, equipment, bag items, gold, level, XP, custom stats, stat points, skill ranks, skill points, costumes, and town progression are **never reset or wiped**. Newly added stats, skills, or appearance options are merged cleanly with defaults.
- **AshfallSetup.exe** automatically backs up `%APPDATA%\Godot\app_userdata\Ashfall 3D\savegame.json` before applying any Update or Repair.

### Free-Will Mouse Camera + User Choice of 3D or 2D View
- **Free 3D (Mouse)** (Default): Simply moving your mouse smoothly orbits and tilts the 3D camera with **zero clicking required** — HUD chrome areas automatically pause steering so menu clicks stay rock-steady.
- **3D Isometric**: Classic steady Diablo-style 3D camera (still supports optional `[Z]`/`[C]`, Arrow keys, and MMB orbit + scroll zoom).
- **2D Top-Down**: Crisp steep overhead top-down view (`25°` FOV) for players who prefer a classic 2D perspective.
- Switch view modes anytime with **`[TAB]`**, the HUD **`[TAB] View`** button, or **`[O] Settings`**.

### Versioning & Official Release Packaging
- Live version indicator (`v1.3.0 Release`) on Splash Screen, Title Screen, Credits Modal, Pause Menu, HUD Telemetry Bar, `Ashfall.exe`, and `AshfallSetup.exe`.
- Official annotated Git release tag `v1.3.0` and standalone Windows release archive (`Ashfall-3D-v1.3.0-Windows.zip`).

---

## v1.2.0 — World Biomes, Realistic 3D Humans & Setup Suite
- **6 Distinct PBR Biomes & 6-Act Story Campaign**: Sunken Crypt, **Emerald Ruin Jungle**, **Sunscorch Desert Oasis**, Bonewood Catacombs, **Frostpeak Citadel**, and Hellfire Depths — plus **Random Biome Expeditions** in the 2-column World Waypoint Map.
- **Realistic 3D Human Design**: Sculpted human anatomy (neck, jawline, nose, ears, eyebrows, realistic sclera/iris/pupil eyes, lips, athletic torso, sculpted hands & boots) across the Hero, all 8 Town NPCs, and Town Guards.
- **360° Camera Orbit, Scroll Zoom & Rotating Compass Minimap**.
- **Official Windows Installer, Updater, Repair & Uninstaller** (`AshfallSetup.exe`) with SHA-256 integrity checks, Desktop/Start Menu shortcuts, and Windows *Apps & Features* registration.

---

## v1.1.0 — Skill Points, Custom Stats, Fortified Town & Optimizations
- Added **6-Attribute Custom Stats** (`[U]`) and **Skill Points (Rank 1–5) + 16 Selectable Class Skills** (`[J]`).
- Built **Fortified Walled Sanctuary Town** with 8 Story NPCs + medieval houses, Mayor Aldric Town Hall rebuilds, 4 Watchtowers, Gates, **Roving & Standby Town Guards**, Waypoint Fast-Travel, and `[H]` Bi-Directional Town Portal.
- Removed `(DEBUG)` from the window caption, fixed shared fading VFX materials, piercing projectile skips, vertical blood `look_at()` errors, and optimized shadow/light budgets for smooth frame rates.

---

## v1.0.0 — Initial Dark-Fantasy 3D Edition
- 8 Season 16 Hero Classes & 16 Meta Builds, 3D Hero Creator & 8 Costumes Studio (`[K]`), official `DCQuijano Studios` & `Ashfall.exe` native launcher, and strict `1%` Legendary non-Normal loot system.
