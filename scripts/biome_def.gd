class_name BiomeDef
extends Resource
## Reusable data-driven Biome definition resource for Ashfall 3D.
## Supports both the 14 canonical Story Realms and the 8 expanded explorable Regions,
## with optional external GLB/glTF scene overrides and full PBR/weather/loot profiles.

@export var id: String = ""
@export var name: String = ""
@export var subtitle: String = ""
@export var region_group: String = "campaign" # campaign | expanded
@export var theme_idx: int = 0
@export var is_expanded: bool = false

# Progression & discovery requirements
@export var min_level: int = 1
@export var story_req_act: int = 0 # 0 = always unlocked; N = requires Act N cleared or campaign_skipped
@export var discovery_req: String = ""

# 3D environment & PBR assets (optional GLB/glTF terrain/prop overrides + PBR textures)
@export var terrain_asset_path: String = "" # Optional res://assets/models/biomes/<id>.glb
@export var prop_asset_paths: PackedStringArray = PackedStringArray()
@export var floor_tex_path: String = ""
@export var normal_tex_path: String = ""
@export var env_kit: String = "crypt" # Selects procedural 3D terrain/architecture kit

# Lighting, atmosphere, weather & environmental seasons
@export var lighting_profile: Dictionary = {}
@export var weather_probs: Dictionary = {} # weather_id -> weight
@export var supports_env_seasons: bool = true
@export var env_season_tints: Dictionary = {} # spring/summer/autumn/winter -> Color

# Encounters, dungeons, crafting & rewards
@export var spawn_table: Array = [] # [[kind, weight], ...]
@export var elite_variants: Array = [] # Regional elite titles/affix biases
@export var regional_boss: Dictionary = {} # {id, name, title, hp_mult, dmg_mult, col, eye, aura, desc}
@export var preferred_layouts: Array = [] # Indices into Dungeon3D layouts
@export var resources: Array = [] # Regional crafting material IDs
@export var loot_tags: Array = []
@export var waypoint_name: String = ""
@export var settlement_name: String = "Sanctuary Outpost"
@export var hazards: Array = [] # Environmental hazard IDs
@export var exploration_rewards: Dictionary = {} # {xp, gold, material, title}
@export var ambient_profile: String = "crypt"
@export var seasonal_compatible: bool = true

# World map & Story Codex metadata
@export var map_pos: Vector2 = Vector2(0.5, 0.5)
@export var map_color: Color = Color(0.75, 0.72, 0.65)
@export var description: String = ""
@export var lore: String = ""
@export var landmarks: Array = [] # Discoverable POIs within the biome
