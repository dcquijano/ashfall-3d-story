# ASHFALL — 3D Dark-Fantasy Story ARPG (Godot 4)

A Diablo 4-inspired **3D Action RPG** built in **Godot 4.7+**, featuring **Solo (Offline)** & **4-Player Co-Op Multiplayer (LAN / Online IP)**, **Eternal & Seasonal Realms**, **Season 1 — The Ashen Curse** (with 3-phase pinnacle boss **Vaelkor, the Ashen Sovereign**, 7-Chapter Journey & 100-Tier Free Cosmetic Track), **22 Seamless PBR Biomes** (14 Canonical Story Realms + 8 Expanded Explorable Regions), **Dynamic Weather, Day/Night Cycle & 4 Environmental Seasons**, **12 Dynamic World Event Types**, a **Centralized Quest Journal**, **Adventure Mode & Endgame Activities**, **Real-Time 3D Cinematics & Story Codex**, an **AAA Dark-Fantasy Game Hub (`[G]`)**, **4 Colossal Rotating World Boss Titans (`[W]`)**, **12 Playable Hero Classes / 24 Meta Builds**, **5 Story Difficulties**, a **10-Slot Multi-Character Save Roster** (backward compatible with v2.1.0 saves), strict 1.0% Legendary loot, and GPU-optimized 3D rendering for NVIDIA RTX, GTX, AMD, and Intel laptops.

## Quick Start
Double-click **`Ashfall.exe`** (native Windows launcher with official Ashfall 3D Shield Logo — no `.bat` console window), or open this folder in **Godot 4.4+** and press `F5`.

**Created by DCQuijano Studios** (`github.com/dcquijano/ashfall-3d-story`)

## Controls
| Input | Action |
|---|---|
| `Left Click` (hold) | Move / Attack enemy under cursor / Click Sanctuary NPCs |
| `Right Click`, `1`, `2` | Core Skill, Skill 1, Skill 2 (hover bottom bar for tooltips) |
| `Space` | Evade Dash (i-frames) |
| `Q` | Crimson Healing Flask |
| `E` | Interact with nearby Sanctuary NPC, Relic Shrine, or Descent Portal |
| `T` | Swap between your class's 2 Season 16 Meta Builds on the fly |
| `I` / `B` | Inventory & Equipment (left click equip, right click salvage) |
| `G` | **AAA Ashfall Game Hub** (RPG, Adventures, Main Quest, 14-Act Story, Codex & Season 1 Dashboard) |
| `F2` / `F3` / `F4` | Direct shortcuts: Season 1 Dashboard (`F2`), Quest Journal (`F3`), Cycle Dynamic Weather (`F4`) |
| `F5` | Quick Save Hero & Settings (`user://savegame.json` & `user://settings.cfg`) |
| `O` | Hardware & Graphics Settings + **Character Save Export/Import & GitHub Sync** |
| `N` | **Solo & Co-Op Multiplayer Lobby** (4-Player Co-Op, **Deathmatch PvP Duels**, **Item Trading** & Live Chat) |
| `L` | **Live Auto-Rankings & Deathmatch Leaderboard** (Syncs real-time with GitHub!) |
| `Enter` | **In-Game Multiplayer Live Chat** (`/duel`, `/trade` slash commands supported) |
| `W` | **Colossal 3D World Boss Raid Arena** (Solo & 4-Player Co-Op Titan Battles) |
| `H` | Title Screen: **10-Slot Character Roster** · In-Game: Town Portal / Waypoint |
| `Esc` / `P` | Sanctuary Game Menu (Resume, Save, Settings, Save & Title, Save & Exit) |
| `Shift` | Stand still and attack toward cursor · `M` Mute · `F11` Fullscreen |

## Sanctuary Town & 7 Story-Linked NPCs
Each Act opens in a 3D Sanctuary Town Square framed by 7 custom 3D medieval buildings:
1. **Mayor Aldric** (*Town Hall Manor*) — Fund Ashfall Town Rebuild (Rank 1–5 permanent HP & Damage), Town Prosperity Decree, Civic Grants & Ashfall Charter Story.
2. **Elder Rowan** (*Chronicler's Study*) — 3-Act Story Campaign briefings, Shrine objectives & Boss lore.
3. **Blacksmith Varek** (*Smithy Forge*) — Temper Weapon (`+15%` Damage), Reinforce Armor (`+12 Armor, +18 Life`), Salvage & Forge Lore.
4. **Mystic Lyra** (*Arcane Tower*) — Gamble Mystery Relics (random Magic/Rare · `1%` Legendary), Swap Builds & Arcane Visions.
5. **Alchemist Seraphina** (*Apothecary Cottage*) — Refill Crimson Flasks, brew Elixirs of Ironblood & Savagery & Plague Lore.
6. **Quartermaster Torin** (*Fortified Guardhouse*) — Claim Slayer Kill Bounties, hire 3D Sanctuary Sellsword Companions, Garrison Armor & War Logs.
7. **Sister Isolde** (*Abbey Chapel*) — Free 100% Life & Resource Restore, Blessing of the Light (`+35%` XP & Regen) & Cathedral Lore.

## 12 Playable Hero Classes & 24 Meta Builds (Up to 10 Saved Characters!)
- **1. Sorcerer `[S-TIER]`** (Mana): *Ball Lightning `[S]`* | *Inferno Fireball `[A]`*
- **2. Rogue `[S-TIER]`** (Energy): *Dance of Knives `[S]`* | *Heartseeker Volley `[A]`*
- **3. Druid `[S-TIER]`** (Spirit): *Trample Earth `[S]`* | *Lightning Storm `[A]`*
- **4. Warlock `[A+ TIER]`** (Wrath): *Dread Claws `[S]`* | *Abyssal Colossus `[A]`*
- **5. Paladin `[A-TIER]`** (Faith): *Shield of Retribution `[A]`* | *Divine Lance Zealot `[A]`*
- **6. Spiritborn `[A-TIER]`** (Vigor): *Quill Volley `[A]`* | *Pestilent Payback `[B+]`*
- **7. Necromancer `[B+ TIER]`** (Essence): *Corpse Zoo `[A]`* | *Bone Spear `[B+]`*
- **8. Barbarian `[B+ TIER]`** (Fury): *Leapquake `[A]`* | *Whirlwind `[B+]`*
- **9. Monk `[S-TIER]`** (Chi): *Seven-Sided Strike `[S]`* | *Wave of Light `[A]`*
- **10. Demon Hunter `[S-TIER]`** (Hatred): *Multishot Strafe `[S]`* | *Vengeance Rain `[A+]`*
- **11. Blood Knight `[A+ TIER]`** (Sanguine): *Crimson Halberd `[A+]`* | *Swarm of Bats `[A]`*
- **12. Ronin `[A+ TIER]`** (Focus): *Iaido Shadow Slash `[S]`* | *Tempest Katana `[A]`*

## Key Features
- **22 Seamless PBR 3D Biomes**: Preserves all **14 Canonical Story Realms** and adds **8 Expanded Regions** (*Forsaken Forest, Frozen Highlands, Forgotten Sands, Ashen Badlands, Rotting Marshlands, Crimson Kingdom, Shattered Void, Drowned Coast*) with custom 512×512 PBR diffuse/normal textures, 3D scenery kits, optional `.glb`/`.gltf` scene drop-in support, LOD distance culling, regional crafting materials, and 8 unique Regional Bosses.
- **Dynamic World Weather, Day/Night Cycle & Environmental Seasons**: Independent of seasonal campaigns, supporting 9 weather conditions (*Sunny, Cloudy, Thunderstorm, Blizzard, Sandstorm, Ashfall Storm, Heavy Fog, Blood Moon, Cosmic Storm*), configurable day/night lighting, Spring/Summer/Autumn/Winter variants, pooled 3D MultiMesh weather particles, procedural weather ambient audio, readable fog caps, and multiplayer Host sync.
- **Eternal & Seasonal Realms + Season 1: The Ashen Curse**: Automatic non-destructive migration of v2.1.0 saves into the **Eternal Realm** (`Save Schema v10`). Play **Season 1 — The Ashen Curse** with fresh Level-1 progression, optional Campaign Skip (unlocked after clearing all 14 Acts), Ashen Corruption Zones, Cursed enemies, 5 temporary upgradable Ashen Relics, **Vaelkor, the Ashen Sovereign** (3-phase boss & 3D cinematic intro), a **7-Chapter Seasonal Journey**, Daily/Weekly/Seasonal Objectives, a **100-Tier Free Cosmetic Reward Track** (zero pay-to-win), configurable Seasons 2–10 upcoming roadmap, and idempotent End-of-Season Rollover + Safe Hero Archive Vault.
- **AAA Game Hub (`[G]`), Adventure Mode, Quest Journal & 3D Cinematics**: Unified RPG hub (with live 3D rotating hero & visible equipment glow), 12 Dynamic World Events with Featured Adventure (*Ashen Invasion*) and idempotent reward protection, Adventure Mode & Endgame (*Nightmare Dungeons, Corrupted Dungeons, Endless Abyss, Ascension Trials, Bounties, Elite Hunts*), centralized Quest System, 14-Act Timeline with replayable 3D Cinematics, and Story Codex.
- **Randomized Loot System**: Zero Normal/Common drops — every drop rolls randomized Magic/Rare gear with a strict **1.0% Legendary** chance and 8 build-defining Legendary Aspects.
- **Seasonal Multiplayer & Rankings Isolation**: Enforces Eternal vs. Seasonal compatibility in Co-Op sessions and Item Trading, synchronizes weather/events/quests from Host, and separates Eternal, Season 1, and PvP Elo leaderboards across the client, Cloudflare Worker relay, and GitHub Actions workflow.

<!-- RANKINGS:START -->
## Live Auto-Rankings & Deathmatch Leaderboard (Real-Time)

*Auto-updated via GitHub Actions (`2026-12-06T02:25:29Z`) · [Full Top-100 Leaderboard](RANKINGS.md)*

### Top 10 Overall Heroes

| Rank | Hero | Class | Tier | Level | Highest Floor | Acts | World Bosses | PvP W-L | Power Score |
|---:|---|---|---|---:|---:|---:|---:|:---:|---:|
| #1 | iKYOJIN | Blood Knight | Ashfall Legend | 102 | 15 | 2/14 | 8 | 0W-0L | **30,789** |

### Top 10 Deathmatch Duelists (PvP Elo)

| Rank | Duelist | Class | Tier | Elo Rating | Wins | Losses | Win Rate | Best Streak |
|---:|---|---|---|---:|---:|---:|---:|---:|
| #1 | iKYOJIN | Blood Knight | Ashfall Legend | **1000** | 0 | 0 | -- | 0 |
<!-- RANKINGS:END -->
