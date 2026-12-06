# ASHFALL — 3D Dark-Fantasy Story ARPG (Godot 4)

A Diablo 4-inspired **3D Action RPG** built in **Godot 4.7+**, featuring **Solo (Offline)** & **4-Player Co-Op Multiplayer (LAN / Online IP)**, articulated 3D combat animations, a **14-Act / 14-Realm Story Campaign**, **4 Colossal Rotating 3D World Boss Titans (`[W]`)**, **7 Procedural Dungeon Layouts**, **5 Story Difficulties** (*Easy, Normal, Hard, Hell, Nightmare*), an **8-NPC Walled Sanctuary Town** with realistic medieval houses, **12 Playable Hero Classes / 24 Meta Builds**, a **10-Slot Multi-Character Save Roster**, fair balanced progression, rideable 3D Mounts, 3D Companion Pets, Arcane Crystals, strict 1.0% Legendary loot, and GPU-optimized 3D rendering for NVIDIA RTX, GTX, and Dell/Intel laptops.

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
- **Full 3D PBR World & Articulated Rigs**: Normal-mapped stone floors/walls, dynamic lighting/shadows, procedural flame shader, 3D arcing blood spray & wet splatters, 3D slashes, lightning bolts, and ground auras.
- **3-Act Story Campaign + Nightmare Tiers**: *Act I: Ashes of the Abbey*, *Act II: The Blighted Choir*, *Act III: Heart of the Ashfall*, plus Endless Nightmare floors.
- **Randomized Loot System**: Zero Normal/Common drops — every drop rolls randomized Magic/Rare gear with a strict **1% Legendary** chance and 8 build-defining Legendary Aspects.
- **Hardware-Adaptive Optimization**: Automatic GPU detection and presets for **NVIDIA RTX (Ultra)**, **NVIDIA GTX (High)**, **Dell / Laptop (Balanced)**, and **Low / Power Saver**, with persistent Save & Exit + **Portable Cross-PC Save Backup Export/Import (`.ashfall.json`, SHA-256 verified)**.
- **Multiplayer Deathmatch Duels, Live Chat & Safe Item Trading**: Challenge party heroes to Best-of-3 PvP Deathmatch Duels (auto Elo & streak rankings), chat live in-game (`[Enter]`), and trade items/gold/crystals with two-phase anti-scam Lock & Confirm.

<!-- RANKINGS:START -->
## Live Auto-Rankings & Deathmatch Leaderboard (Real-Time)

*Auto-updated via GitHub Actions (`2026-12-06T02:17:20Z`) · [Full Top-100 Leaderboard](RANKINGS.md)*

### Top 10 Overall Heroes

| Rank | Hero | Class | Tier | Level | Highest Floor | Acts | World Bosses | PvP W-L | Power Score |
|---:|---|---|---|---:|---:|---:|---:|:---:|---:|
| #1 | iKYOJIN | Blood Knight | Ashfall Legend | 102 | 15 | 2/14 | 8 | 0W-0L | **30,717** |

### Top 10 Deathmatch Duelists (PvP Elo)

| Rank | Duelist | Class | Tier | Elo Rating | Wins | Losses | Win Rate | Best Streak |
|---:|---|---|---|---:|---:|---:|---:|---:|
| #1 | iKYOJIN | Blood Knight | Ashfall Legend | **1000** | 0 | 0 | -- | 0 |
<!-- RANKINGS:END -->
