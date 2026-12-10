class_name SeasonDef
extends Resource
## Data-driven Season definition resource.
## Allows adding or archiving seasons via data without rewriting core gameplay scripts.

@export var season_id: String = ""
@export var season_number: int = 1
@export var title: String = ""
@export var subtitle: String = ""
@export var description: String = ""
@export var start_utc: String = "2026-12-01T00:00:00Z"
@export var end_utc: String = "2027-03-01T00:00:00Z"
@export var duration_days: int = 90
@export var status: String = "upcoming" # active | upcoming | ended | archived
@export var playable: bool = false
@export var content_version: String = "3.0.0"

@export var mechanics: Array = [] # Strings describing seasonal mechanics
@export var featured_biomes: Array = [] # Biome IDs
@export var boss_def: Dictionary = {} # Seasonal pinnacle boss metadata
@export var relics: Array = [] # Temporary seasonal power definitions
@export var quests: Array = [] # Seasonal quest IDs
@export var cosmetics: Array = [] # Exclusive cosmetic/title reward defs
@export var ranking_rules: Dictionary = {}
@export var accent_color: Color = Color(1.0, 0.44, 0.16)
