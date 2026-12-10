class_name Player3D
extends Node3D
## 3D articulated player hero with real procedural casting, melee, spin, leap, charge,
## and dodge-roll animations, 8 Season 16 classes / 16 meta builds, 3D runic auras, and loot.

const BAG_SIZE: int = 24
const S: float = 1.0 / 24.0

var game
var cls_id: String = "sorcerer"
var hero_id: String = ""
var hero_name: String = "Hero"
var duel_wins: int = 0
var duel_losses: int = 0
var duel_streak: int = 0
var duel_best_streak: int = 0
var elo_rating: int = 1000
var appearance: Dictionary = {}
var cls: Dictionary = {}
var build_idx: int = 0
var build: Dictionary = {}
var skill_ids: Array = []
var radius: float = 0.55

var level: int = 1
var xp: float = 0.0
var xp_next: float = 60.0
var hp: float = 100.0
var res: float = 0.0
var gold: int = 0
var crystals: int = 1
var crystal_bonuses: Dictionary = {}
var crystal_rolls: int = 0
var owned_mounts: Array = []
var equipped_mount: String = ""
var mounted: bool = false
var owned_pets: Array = []
var equipped_pet: String = ""
var potions: int = 3
var potion_cd: float = 0.0
var dodge_cd: float = 0.0
var equipment: Dictionary = {}
var bag: Array = []
var stats: Dictionary = {}
var custom_stats: Dictionary = {}
var stat_points: int = HeroCustom.STARTING_STAT_POINTS
var skill_points: int = 3
var skill_ranks: Dictionary = {}
var _cast_rank_mult: float = 1.0
var max_hp: float = 100.0
var max_res: float = 100.0

var cds: Array = [0.0, 0.0, 0.0, 0.0]
var cd_max: Array = [1.0, 1.0, 1.0, 1.0]
var buffs: Dictionary = {}
var aura_tick: float = 0.0
var aura_meta: Dictionary = {}

var facing: Vector3 = Vector3.FORWARD
var path: Array = []
var path_idx: int = 0
var path_timer: float = 0.0
var dest: Vector3 = Vector3.ZERO
var target = null
var lmb: bool = false
var act_t: float = 0.0
var act_total: float = 0.3
var act_mode: String = "melee"
var dodge_t: float = 0.0
var dodge_dir: Vector3 = Vector3.FORWARD
var leap_t: float = 0.0
var leap_total: float = 0.38
var leap_from: Vector3 = Vector3.ZERO
var leap_to: Vector3 = Vector3.ZERO
var leap_skill: Dictionary = {}
var charge_t: float = 0.0
var charge_total: float = 0.28
var charge_from: Vector3 = Vector3.ZERO
var charge_to: Vector3 = Vector3.ZERO
var charge_skill: Dictionary = {}
var charge_hits: Array = []
var charge_step_t: float = 0.0
var invuln: float = 0.0
var flash: float = 0.0
var moving: bool = false
var dead: bool = false
var stuck_t: float = 0.0
var msg_cd: float = 0.0
var step_dist: float = 0.0
var _thorns_guard: bool = false
var _last_reveal_tile: Vector2i = Vector2i(-999, -999)

var rig: Rig3D
var light: OmniLight3D
var base_aura: Vfx3D.Aura3D
var buff_aura: Vfx3D.Aura3D
var _buff_aura_key: String = ""


func setup(g, id: String, b_idx: int = 0, app_override: Dictionary = {}, stats_override: Dictionary = {}) -> void:
	game = g
	cls_id = id
	cls = Data.CLASSES[id]
	appearance = HeroCustom.sanitize(app_override, id)
	hero_name = appearance["hero_name"]
	hero_id = Settings.generate_hero_id(id, hero_name)
	duel_wins = 0
	duel_losses = 0
	duel_streak = 0
	duel_best_streak = 0
	elo_rating = 1000
	custom_stats = HeroCustom.sanitize_stats(stats_override)
	stat_points = maxi(0, HeroCustom.STARTING_STAT_POINTS - HeroCustom.total_spent(custom_stats))
	skill_points = 3
	skill_ranks = {}
	for sid_p in Data.CLASS_SKILL_POOLS.get(id, []):
		skill_ranks[sid_p] = 1
	level = 1
	xp = 0.0
	xp_next = 60.0
	gold = 0
	crystals = 1
	crystal_bonuses = {}
	crystal_rolls = 0
	owned_mounts = []
	equipped_mount = ""
	mounted = false
	owned_pets = []
	equipped_pet = ""
	potions = 3
	equipment = {}
	bag = []
	for s in Items.SLOTS:
		equipment[s] = null
	var w: Dictionary = Items.generate(1, 0.0, 0, "weapon")
	var starter_names: Dictionary = {
		"barbarian": "Worn Greataxe", "sorcerer": "Gnarled Staff", "rogue": "Hunting Bow",
		"druid": "Totem Staff", "warlock": "Abyssal Focus", "paladin": "Crusader Flail",
		"spiritborn": "Jungle Glaive", "necromancer": "Bone Scythe",
		"monk": "Ironwood Bo Staff", "demon_hunter": "Twin Shadow Crossbows",
		"blood_knight": "Sanguine Halberd", "ronin": "Forged Katana",
	}
	w["name"] = starter_names.get(id, "Worn Blade")
	equipment["weapon"] = w
	apply_build(b_idx, false)
	hp = max_hp
	res = 0.0 if id == "barbarian" else max_res * 0.6

	rig = Rig3D.new()
	rig.build_hero(id, appearance)
	add_child(rig)

	base_aura = Vfx3D.Aura3D.new()
	base_aura.setup(0.95, cls["res_color"], 0.85, 0.28)
	add_child(base_aura)

	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.9, 0.78)
	light.light_energy = 3.2
	light.omni_range = 16.0
	light.omni_attenuation = 1.25
	light.shadow_enabled = true
	light.position = Vector3(0, 3.2, 0)
	add_child(light)


func apply_build(idx: int, notify: bool = true) -> void:
	var builds: Array = cls["builds"]
	build_idx = posmod(idx, builds.size())
	build = builds[build_idx]
	skill_ids = (build["skills"] as Array).duplicate()
	for i in 4:
		cds[i] = 0.0
	buffs.clear()
	recalc()
	if notify and game != null:
		game.hud.show_banner("%s [%s-TIER]" % [build["name"], build["tier"]], build["passive"])
		game.vfx.ring(position, 0.5, 4.2, 0.45, cls["res_color"])
		game.sfx.play("buff")


func swap_build() -> void:
	apply_build(build_idx + 1, true)


func apply_appearance(new_app: Dictionary) -> void:
	appearance = HeroCustom.sanitize(new_app, cls_id)
	hero_name = appearance["hero_name"]
	if rig != null:
		rig.build_hero(cls_id, appearance)
		if mounted and equipped_mount != "":
			rig.set_mount(equipped_mount)
	if base_aura != null:
		var cost: Dictionary = HeroCustom.COSTUMES[int(appearance["costume"])]
		var acol: Color = cls["res_color"] if (cost["glow"] as Color).a < 0.05 else cost["glow"]
		base_aura.queue_free()
		base_aura = Vfx3D.Aura3D.new()
		base_aura.setup(0.95, acol, 0.85, 0.28)
		add_child(base_aura)


func _b(key: String) -> float:
	var b: Dictionary = build.get("bonus", {})
	return float(b.get(key, 0.0))


func _soft_stat(pts: float) -> float:
	## Smooth diminishing returns past 25 allocated stat points so Lv 50-100 endgame stays fair & tactical!
	if pts <= 25.0:
		return pts
	return 25.0 + sqrt(pts - 25.0) * 5.0


func _cs(key: String) -> float:
	return _soft_stat(float(custom_stats.get(key, 0)))


func _extra_stat(key: String) -> float:
	## Sums real stat bonuses from Equipped Mount + Equipped 3D Pet + Permanent Crystal Random Rolls!
	var v: float = float(crystal_bonuses.get(key, 0.0))
	if equipped_mount != "" and Data.MOUNTS.has(equipped_mount):
		var mst: Dictionary = Data.MOUNTS[equipped_mount]["stats"]
		if key == "mspd":
			# Full speed boost while riding, 35% bond speed bonus while on foot!
			v += float(mst.get("mspd", 0.0)) * (1.0 if mounted else 0.35)
		else:
			v += float(mst.get(key, 0.0))
	if equipped_pet != "" and Data.PETS.has(equipped_pet):
		var pst: Dictionary = Data.PETS[equipped_pet]["stats"]
		v += float(pst.get(key, 0.0))
	if game != null and game.season_mgr != null:
		v += game.season_mgr.active_relic_stat_bonus(key)
	if buffs.has("ashen_ward"):
		if key == "dmg":
			v += 15.0
		elif key == "armor":
			v += 20.0
	return v


func equip_mount(mid: String, auto_ride: bool = true) -> void:
	if mid != "" and not Data.MOUNTS.has(mid):
		return
	if mid != "" and not owned_mounts.has(mid):
		owned_mounts.append(mid)
	equipped_mount = mid
	mounted = (mid != "" and auto_ride)
	if rig != null:
		rig.set_mount(equipped_mount if mounted else "")
	recalc()
	if game != null:
		game.request_autosave()


func toggle_mount() -> void:
	if equipped_mount == "":
		if not owned_mounts.is_empty():
			equipped_mount = String(owned_mounts[0])
		else:
			if game != null and game.hud != null:
				game.hud.log_msg("No Mount owned yet! Visit Quartermaster Torin's Stables.", Color(1.0, 0.82, 0.42))
			return
	mounted = not mounted
	if rig != null:
		rig.set_mount(equipped_mount if mounted else "")
	recalc()
	if game != null:
		game.sfx.play("buff", -5.0, 1.15 if mounted else 0.85)
		var md: Dictionary = Data.MOUNTS.get(equipped_mount, {})
		var mc: Color = md.get("glow", Color(1.0, 0.84, 0.36))
		game.vfx.ring(position, 0.4, 3.2, 0.35, mc)
		game.hud.log_msg(("Mounted %s! (+%d%% Speed)" % [md.get("name", "Mount"), int(md.get("stats", {}).get("mspd", 24))]) if mounted else "Dismounted %s" % md.get("name", "Mount"), mc)
		game.request_autosave()


func equip_pet(pid: String) -> void:
	if pid != "" and not Data.PETS.has(pid):
		return
	if pid != "" and not owned_pets.has(pid):
		owned_pets.append(pid)
	equipped_pet = pid
	recalc()
	if game != null:
		game.sync_pet_companion()
		game.request_autosave()


func roll_crystal_stat() -> Dictionary:
	## Spends 1 Arcane Crystal to permanently roll a randomized bonus stat (Uncommon / Rare / Epic / Legendary)!
	if crystals <= 0:
		return {}
	crystals -= 1
	crystal_rolls += 1
	var r: float = randf()
	var tier_idx: int = 1
	var tier_name: String = "Uncommon"
	var mult: float = 1.0
	var col: Color = Items.RARITY_COLORS[1]
	if r < 0.02:
		tier_idx = 3; tier_name = "Legendary"; mult = 2.4; col = Items.RARITY_COLORS[3]
	elif r < 0.12:
		tier_idx = 2; tier_name = "Epic"; mult = 1.75; col = Color(0.84, 0.46, 1.0)
	elif r < 0.40:
		tier_idx = 2; tier_name = "Rare"; mult = 1.35; col = Items.RARITY_COLORS[2]
	var pick: Dictionary = Data.CRYSTAL_STAT_POOL[randi() % Data.CRYSTAL_STAT_POOL.size()]
	var sid: String = String(pick["id"])
	var val: float = randf_range(float(pick["lo"]), float(pick["hi"])) * mult
	val = snappedf(val, 0.1) if bool(pick["dec"]) else roundf(val)
	crystal_bonuses[sid] = float(crystal_bonuses.get(sid, 0.0)) + val
	recalc()
	var vs: String = ("%.1f" % val) if bool(pick["dec"]) else ("%d" % int(roundf(val)))
	var text_s: String = String(pick["fmt"]).replace("{v}", vs)
	if game != null:
		game.sfx.play("legendary" if tier_idx == 3 else "levelup", -4.0)
		game.vfx.ring(position, 0.4, 4.2, 0.45, col)
		game.hud.log_msg("Crystal Roll [%s]: %s!" % [tier_name, text_s], col)
		game.save_all(false)
	return {"tier": tier_name, "tier_idx": tier_idx, "text": text_s, "color": col, "id": sid, "val": val}


func spend_stat(key: String, amt: int = 1) -> bool:
	if not HeroCustom.STAT_DEFS.has(key) or stat_points <= 0:
		return false
	var take: int = mini(amt, stat_points)
	custom_stats[key] = int(custom_stats.get(key, 0)) + take
	stat_points -= take
	recalc()
	if game != null:
		game.request_autosave()
	return true


func refund_stat(key: String, amt: int = 1) -> bool:
	var cur: int = int(custom_stats.get(key, 0))
	if cur <= 0:
		return false
	var back: int = mini(amt, cur)
	custom_stats[key] = cur - back
	stat_points += back
	recalc()
	if game != null:
		game.request_autosave()
	return true


func respec_stats() -> void:
	stat_points += HeroCustom.total_spent(custom_stats)
	custom_stats = HeroCustom.default_stats()
	recalc()
	if game != null:
		game.request_autosave()


func apply_stat_preset(idx: int) -> void:
	var total_budget: int = stat_points + HeroCustom.total_spent(custom_stats)
	custom_stats = HeroCustom.preset_stats(idx, total_budget)
	stat_points = maxi(0, total_budget - HeroCustom.total_spent(custom_stats))
	recalc()
	if game != null:
		game.request_autosave()


func gold_xp_mult() -> float:
	return 1.0 + _cs("fort") * 0.02 + _extra_stat("goldfind") / 100.0


func skill_rank(sid: String) -> int:
	return clampi(int(skill_ranks.get(sid, 1)), 1, 5)


func skill_dmg_mult(sid: String) -> float:
	return 1.0 + float(skill_rank(sid) - 1) * 0.10


func skill_cd_mult(sid: String) -> float:
	return 1.0 - float(skill_rank(sid) - 1) * 0.03


func skill_cost_mult(sid: String) -> float:
	return 1.0 - float(skill_rank(sid) - 1) * 0.03


func upgrade_skill(sid: String) -> bool:
	if skill_points <= 0 or not Data.SKILLS.has(sid):
		return false
	var r: int = skill_rank(sid)
	if r >= 5:
		return false
	skill_ranks[sid] = r + 1
	skill_points -= 1
	if game != null:
		game.request_autosave()
	return true


func downgrade_skill(sid: String) -> bool:
	var r: int = skill_rank(sid)
	if r <= 1:
		return false
	skill_ranks[sid] = r - 1
	skill_points += 1
	if game != null:
		game.request_autosave()
	return true


func respec_skills() -> void:
	for k in skill_ranks.keys():
		var r: int = clampi(int(skill_ranks[k]), 1, 5)
		if r > 1:
			skill_points += (r - 1)
			skill_ranks[k] = 1
	if game != null:
		game.request_autosave()


func auto_spend_random_skills() -> Dictionary:
	## Randomly distributes all available skill_points across eligible class skills (< Rank 5).
	var spent: int = 0
	var upgraded: Dictionary = {}
	var pool: Array = Data.CLASS_SKILL_POOLS.get(cls_id, skill_ids)
	while skill_points > 0:
		var eligible: Array = []
		for sid in pool:
			if Data.SKILLS.has(sid) and skill_rank(sid) < 5:
				eligible.append(sid)
		if eligible.is_empty():
			break
		var pick: String = String(eligible[randi() % eligible.size()])
		if upgrade_skill(pick):
			spent += 1
			upgraded[pick] = int(upgraded.get(pick, 0)) + 1
		else:
			break
	if spent > 0 and game != null:
		game.save_all(false)
	return {"spent": spent, "upgraded": upgraded}


func assign_skill(slot_idx: int, sid: String) -> bool:
	if slot_idx < 0 or slot_idx >= 4 or not Data.SKILLS.has(sid):
		return false
	var existing: int = skill_ids.find(sid)
	if existing == slot_idx:
		return true
	if existing >= 0:
		skill_ids[existing] = skill_ids[slot_idx]
		cds[existing] = 0.0
	skill_ids[slot_idx] = sid
	cds[slot_idx] = 0.0
	if game != null:
		game.request_autosave()
	return true


func life_on_kill_total() -> float:
	return float(stats["lifekill"]) + _b("lifekill") + _cs("vit") * 0.6 + _extra_stat("lifekill")


func recalc() -> void:
	stats = Items.totals(equipment)
	var ratio: float = hp / max_hp if max_hp > 0.0 else 1.0
	var town_hp: float = 1.0 + float(maxi(0, game.town_rank - 1)) * 0.05 if game != null else 1.0
	max_hp = (float(cls["hp"]) + (level - 1) * 16.0 + float(stats["life"]) + _b("life") + _cs("vit") * 18.0 + _extra_stat("life")) * town_hp
	max_res = float(cls["res"]) + float(stats["res"]) + _cs("int") * 3.0
	if hp > 0.0:
		hp = minf(max_hp, maxf(1.0, max_hp * ratio))
	res = minf(res, max_res)


func has_aspect(id: String) -> bool:
	return (stats["aspects"] as Array).has(id)


func avg_damage() -> float:
	var wmin: float = float(stats["wmin"]) if float(stats["wmin"]) > 0.0 else float(cls["dmin"])
	var wmax: float = float(stats["wmax"]) if float(stats["wmax"]) > 0.0 else float(cls["dmax"])
	return ((wmin + wmax) * 0.5 + minf(float(level), 25.0) * 0.85 + sqrt(maxf(0.0, float(level - 25))) * 2.4) * dmg_mult()


func dmg_mult() -> float:
	var raw_pct: float = float(stats["dmg"]) + _b("dmg") + _cs("str") * 1.8 + _cs("int") * 1.5 + _extra_stat("dmg")
	var m: float = 1.0 + minf(raw_pct, 220.0) / 100.0
	if has_aspect("gravitational"):
		m *= 1.12
	if buffs.has("warcry"):
		m *= 1.22
	if buffs.has("bulwark"):
		m *= 1.14
	if buffs.has("elixir_fury"):
		m *= 1.16
	if buffs.has("world_slayer"):
		m *= 1.12
	if game != null and game.town_rank > 1:
		m *= 1.0 + float(game.town_rank - 1) * 0.035
	return minf(m, 4.2)


func minion_dmg_mult() -> float:
	var m: float = 1.0 + minf(float(stats["minion"]) + _b("minion") + _cs("int") * 2.0 + _extra_stat("minion"), 180.0) / 100.0
	if has_aspect("mortacrux"):
		m *= 1.28
	return m


func max_minion_bonus() -> int:
	return int(_b("max_minions"))


func crit_chance() -> float:
	return minf(60.0, 5.0 + float(stats["crit"]) + _b("crit") + _cs("dex") * 0.75 + _extra_stat("crit"))


func crit_mult() -> float:
	var cm: float = 1.45 + (float(stats["critdmg"]) + _b("critdmg") + _cs("will") * 2.2 + _extra_stat("critdmg")) / 100.0
	if has_aspect("trampled"):
		cm += 0.2
	return minf(cm, 2.50)


func armor() -> float:
	var a: float = float(stats["armor"]) + _b("armor") + level * 1.5 + _cs("str") * 2.5 + _cs("fort") * 5.0 + _extra_stat("armor")
	if buffs.has("warcry"):
		a += 30.0
	if buffs.has("bulwark"):
		a += 42.0
	if buffs.has("retribution"):
		a += 45.0
	if buffs.has("gorilla"):
		a += 50.0
	if buffs.has("elixir_iron"):
		a += 40.0
	if buffs.has("town_watch"):
		a += 30.0
	if buffs.has("world_slayer"):
		a += 25.0
	return a


func thorns() -> float:
	var t: float = float(stats["thorns"]) + _b("thorns") + level * 1.5 + _cs("fort") * 7.0
	if has_aspect("retribution"):
		t += 75.0
	if buffs.has("retribution"):
		t += 90.0 + level * 6.0
	if buffs.has("gorilla"):
		t += 80.0 + level * 5.0
	return t


func cd_mult() -> float:
	var base: float = 0.88 if has_aspect("gravitational") else 1.0
	return maxf(0.55, base * (1.0 - _cs("will") * 0.008))


func aspd_mult() -> float:
	var m: float = 1.0 + minf(float(stats["aspd"]) + _b("aspd") + _cs("dex") * 1.1 + _extra_stat("aspd"), 85.0) / 100.0
	if buffs.has("haste"):
		m *= 1.25
	if buffs.has("elixir_fury"):
		m *= 1.14
	return minf(m, 2.25)


func move_speed() -> float:
	var m: float = float(cls["speed"]) * S * 1.08 * (1.0 + minf(float(stats["mspd"]) + _b("mspd") + _cs("dex") * 0.7 + _extra_stat("mspd"), 65.0) / 100.0)
	if has_aspect("trampled"):
		m *= 1.12
	if buffs.has("haste"):
		m *= 1.22
	if buffs.has("dance_knives"):
		m *= 1.22
	if buffs.has("blood_mist"):
		m *= 1.18
	if buffs.has("town_decree"):
		m *= 1.12
	if buffs.has("town_watch"):
		m *= 1.14
	return minf(m, 21.5)


func is_untouchable() -> bool:
	return dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0 or invuln > 0.0 or buffs.has("blood_mist")


func roll(mult: float) -> Array:
	var wmin: float = float(stats["wmin"]) if float(stats["wmin"]) > 0.0 else float(cls["dmin"])
	var wmax: float = float(stats["wmax"]) if float(stats["wmax"]) > 0.0 else float(cls["dmax"])
	var base: float = randf_range(wmin, wmax) + minf(float(level), 25.0) * 0.85 + sqrt(maxf(0.0, float(level - 25))) * 2.4
	var d: float = base * mult * dmg_mult() * _cast_rank_mult
	var is_crit: bool = randf() * 100.0 < crit_chance()
	if is_crit:
		d *= crit_mult()
	return [d, is_crit]


# ---------------------------------------------------------------- input
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		lmb = false


func _unhandled_input(event: InputEvent) -> void:
	if dead or game.state != "playing" or game.dialogue_active() or game.modal_open() or game.is_chat_typing():
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if game.handle_hud_click(event.position):
				return
			lmb = true
			if not game.ui_hover():
				var mp: Vector3 = game.mouse_ground_pos()
				if game.waypoint != null and is_instance_valid(game.waypoint) and Vector2(game.waypoint.position.x - mp.x, game.waypoint.position.z - mp.z).length() < 1.85:
					game.waypoint_ui.open()
					lmb = false
					return
				for tp in [game.town_portal, game.dungeon_portal]:
					if tp != null and is_instance_valid(tp) and Vector2(tp.position.x - mp.x, tp.position.z - mp.z).length() < 1.65:
						game.toggle_town_portal()
						lmb = false
						return
				var npc = game.npc_near(mp, 1.8)
				if npc != null:
					game.interact_npc(npc)
					lmb = false
					return
				var gd = game.guard_near(mp, 1.55)
				if gd != null:
					gd.toggle_stance()
					lmb = false
					return
				if game.enemy_near(mp, 1.55) == null and not Input.is_key_pressed(KEY_SHIFT):
					game.vfx.move_ping(mp)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_use(1, game.mouse_ground_pos())
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_use(2, game.mouse_ground_pos())
			KEY_2:
				_use(3, game.mouse_ground_pos())
			KEY_SPACE:
				_dodge()
			KEY_Q:
				drink_potion()
			KEY_T:
				swap_build()
			KEY_E:
				var inter: Dictionary = game.nearest_interactable()
				if not inter.is_empty():
					match inter["kind"]:
						"waypoint":
							game.waypoint_ui.open()
						"town_portal":
							game.toggle_town_portal()
						"npc":
							game.interact_npc(inter["obj"])
						"guard":
							inter["obj"].toggle_stance()
						"shrine":
							inter["obj"].activate()
						"portal":
							game.next_floor()


# ---------------------------------------------------------------- update
func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func reset_reveal_cache() -> void:
	_last_reveal_tile = Vector2i(-999, -999)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if dead or game.state != "playing":
		if rig != null:
			rig.animate(delta, "idle")
		return
	_tick(delta)
	if not game.dialogue_active() and not game.modal_open() and not game.is_chat_typing():
		_orders(delta)
		_move(delta)
	else:
		lmb = false
		moving = false
	_sync_buff_aura()
	_animate_rig(delta)
	var cur_tile: Vector2i = game.dungeon.world_to_cell(position)
	if cur_tile != _last_reveal_tile:
		_last_reveal_tile = cur_tile
		game.dungeon.reveal(position, 6)


func _sync_buff_aura() -> void:
	var want: String = ""
	var col := Color.WHITE
	var rad: float = 1.8
	if buffs.has("retribution"):
		want = "retribution"; col = Color(1.0, 0.88, 0.34); rad = 2.4
	elif buffs.has("dance_knives"):
		want = "dance_knives"; col = Color(0.42, 1.0, 0.72); rad = 2.1
	elif buffs.has("whirlwind"):
		want = "whirlwind"; col = Color(1.0, 0.48, 0.22); rad = 2.4
	elif buffs.has("blood_mist"):
		want = "blood_mist"; col = Color(0.95, 0.14, 0.18); rad = 2.0
	elif buffs.has("warcry"):
		want = "warcry"; col = Color(1.0, 0.62, 0.2); rad = 1.9
	elif buffs.has("bulwark") or buffs.has("gorilla"):
		want = "bulwark"; col = Color(0.92, 0.74, 0.38); rad = 1.85
	elif buffs.has("haste"):
		want = "haste"; col = Color(0.45, 1.0, 0.62); rad = 1.75
	if want != _buff_aura_key:
		_buff_aura_key = want
		if buff_aura != null:
			buff_aura.queue_free()
			buff_aura = null
		if want != "":
			buff_aura = Vfx3D.Aura3D.new()
			buff_aura.setup(rad, col)
			add_child(buff_aura)


func _animate_rig(delta: float) -> void:
	rig.set_flash(flash > 0.0)
	rig.visible = not buffs.has("blood_mist")
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(facing.x, facing.z), minf(1.0, delta * 18.0))
	if dodge_t > 0.0:
		rig.animate(delta, "dodge", 1.0 - dodge_t / 0.24)
	elif leap_t > 0.0:
		rig.animate(delta, "leap", 1.0 - leap_t / maxf(leap_total, 0.01))
	elif charge_t > 0.0:
		rig.animate(delta, "charge", 0.0, 1.8)
	elif buffs.has("whirlwind") or buffs.has("dance_knives"):
		rig.animate(delta, "spin")
	elif act_t > 0.0:
		var prog: float = 1.0 - clampf(act_t / maxf(act_total, 0.01), 0.0, 1.0)
		rig.animate(delta, act_mode, prog)
	elif moving:
		rig.animate(delta, "run", 0.0, move_speed() / 9.5)
	else:
		rig.animate(delta, "idle")


func _tick(delta: float) -> void:
	for i in 4:
		cds[i] = maxf(0.0, cds[i] - delta)
	potion_cd = maxf(0.0, potion_cd - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	act_t = maxf(0.0, act_t - delta)
	invuln = maxf(0.0, invuln - delta)
	flash = maxf(0.0, flash - delta)
	msg_cd = maxf(0.0, msg_cd - delta)
	for k in buffs.keys():
		buffs[k] -= delta
		if buffs[k] <= 0.0:
			buffs.erase(k)
	_tick_auras(delta)
	res = minf(max_res, res + (float(cls["regen"]) + float(stats["rregen"]) + _b("rregen") + _cs("int") * 0.35 + _extra_stat("rregen")) * delta)
	if hp < max_hp:
		var hreg: float = 0.022 if buffs.has("blessing_light") else 0.004
		hp = minf(max_hp, hp + max_hp * hreg * delta)
	if leap_t > 0.0:
		leap_t -= delta
		var k: float = 1.0 - clampf(leap_t / leap_total, 0.0, 1.0)
		position = leap_from.lerp(leap_to, k)
		if leap_t <= 0.0:
			position = leap_to
			_leap_land()
	if charge_t > 0.0:
		_tick_charge(delta)
	if dodge_t > 0.0:
		dodge_t -= delta
		position = game.dungeon.move_entity(position, dodge_dir * 26.0 * delta, radius)
		game.vfx.dust(position, 1)


func _tick_charge(delta: float) -> void:
	charge_t -= delta
	var k: float = 1.0 - clampf(charge_t / maxf(charge_total, 0.01), 0.0, 1.0)
	var np: Vector3 = charge_from.lerp(charge_to, k)
	if game.dungeon.can_stand(np, radius):
		position = np
	var w: float = float(charge_skill.get("width", 76.0)) * S
	var col: Color = charge_skill["color"]
	for e in game.enemies_in_radius(position, w):
		if charge_hits.has(e.get_instance_id()):
			continue
		charge_hits.append(e.get_instance_id())
		var r: Array = roll(float(charge_skill["mult"]))
		game.hit_enemy(e, r[0], r[1], position, 9.5)
	var duel_c = game.duel_opponent_if_hit(position, w)
	if duel_c != null and not charge_hits.has(duel_c.get_instance_id()):
		charge_hits.append(duel_c.get_instance_id())
		var rc_d: Array = roll(float(charge_skill["mult"]))
		game.hit_duel_opponent(duel_c, rc_d[0], rc_d[1], position, 9.5)
	charge_step_t -= delta
	if charge_step_t <= 0.0:
		charge_step_t = 0.065
		game.vfx.dust(position, 2)
		game.vfx.burst(position, col, 4, 4.5, 0.75, 0.3)
		if bool(charge_skill.get("landslide", false)):
			game.vfx.ring(position, 0.4, 3.4, 0.3, col)
			game.shake(0.22)
		if bool(charge_skill.get("feathers", false)):
			for i in 4:
				var a: float = Time.get_ticks_msec() * 0.006 + TAU * i / 4.0
				var d := Vector3(sin(a), 0.0, cos(a))
				var r2: Array = roll(0.7)
				game.spawn_proj({
					"pos": position + Vector3(0, 1.1, 0) + d * 0.5, "dir": d, "speed": 26.0, "dmg": r2[0], "crit": r2[1],
					"friendly": true, "radius": 0.28, "color": col, "kind": "feather", "pierce": 1, "life": 0.7,
				})
	if charge_t <= 0.0:
		if bool(charge_skill.get("landslide", false)):
			game.vfx.ring(position, 0.6, 5.2, 0.4, col)
			game.vfx.add_scorch(position, 3.8, col)
			game.sfx.play("boom", -3.0, 1.1)
			game.shake(0.38)
			for e in game.enemies_in_radius(position, 5.2):
				var r3: Array = roll(1.1)
				game.hit_enemy(e, r3[0], r3[1], position, 8.5)
			var r3_d: Array = roll(1.1)
			game.hit_duel_opponent_if_in_radius(position, 5.2, r3_d[0], r3_d[1], 8.5)
		act_t = 0.08


func _tick_auras(delta: float) -> void:
	var has_active: bool = buffs.has("dance_knives") or buffs.has("whirlwind") or buffs.has("retribution") or buffs.has("blood_mist")
	if not has_active:
		return
	aura_tick -= delta
	if aura_tick > 0.0:
		return
	if buffs.has("dance_knives"):
		aura_tick = 0.14
		var rng: float = float(aura_meta.get("dance_knives_range", 240.0)) * S
		var mult: float = float(aura_meta.get("dance_knives_mult", 0.85))
		var col := Color(0.45, 1.0, 0.72)
		var cands: Array = game.enemies_in_radius(position, rng)
		var dir := Vector3(sin(Time.get_ticks_msec() * 0.015), 0.0, cos(Time.get_ticks_msec() * 0.015))
		for o in cands:
			if not o.is_prop and not o.dead:
				dir = Vector3(o.position.x - position.x, 0.0, o.position.z - position.z).normalized()
				break
		var ba: float = atan2(dir.x, dir.z)
		for s in [-0.22, 0.22]:
			var d := Vector3(sin(ba + s), 0.0, cos(ba + s))
			var r: Array = roll(mult)
			game.spawn_proj({
				"pos": position + Vector3(0, 1.1, 0) + d * 0.5, "dir": d, "speed": 26.0, "dmg": r[0], "crit": r[1],
				"friendly": true, "radius": 0.28, "color": col, "kind": "dagger", "pierce": 1, "life": 0.45,
			})
		game.sfx.play("swing", -12.0, 1.6)
	elif buffs.has("whirlwind"):
		aura_tick = 0.2
		var rng2: float = float(aura_meta.get("whirlwind_range", 104.0)) * S
		var mult2: float = float(aura_meta.get("whirlwind_mult", 0.75))
		game.vfx.slash(position, Time.get_ticks_msec() * 0.018, 5.2, rng2, 0.2, Color(1.0, 0.55, 0.3))
		game.sfx.play("swing", -10.0, 1.2)
		for e in game.enemies_in_radius(position, rng2):
			var r2: Array = roll(mult2)
			game.hit_enemy(e, r2[0], r2[1], position, 3.5)
		var r2_d: Array = roll(mult2)
		game.hit_duel_opponent_if_in_radius(position, rng2, r2_d[0], r2_d[1], 3.5)
	elif buffs.has("retribution"):
		aura_tick = 0.55
		var rng3: float = float(aura_meta.get("retribution_range", 135.0)) * S
		var mult3: float = float(aura_meta.get("retribution_mult", 0.9))
		game.vfx.ring(position, 0.8, rng3, 0.35, Color(1.0, 0.88, 0.35))
		for e in game.enemies_in_radius(position, rng3):
			var r3: Array = roll(mult3)
			game.hit_enemy(e, r3[0] + thorns() * 0.25, r3[1], position, 4.0)
		var r3_p: Array = roll(mult3)
		game.hit_duel_opponent_if_in_radius(position, rng3, r3_p[0] + thorns() * 0.25, r3_p[1], 4.0)
	elif buffs.has("blood_mist"):
		aura_tick = 0.28
		game.vfx.ring(position, 0.5, 3.4, 0.25, Color(0.95, 0.14, 0.18))
		game.add_corpse(position)
		for e in game.enemies_in_radius(position, 3.4):
			if not e.is_prop:
				var r4: Array = roll(0.7)
				game.hit_enemy(e, r4[0], r4[1], position, 2.5)
				hp = minf(max_hp, hp + max_hp * 0.015)
		var r4_d: Array = roll(0.7)
		game.hit_duel_opponent_if_in_radius(position, 3.4, r4_d[0], r4_d[1], 2.5)


func _orders(delta: float) -> void:
	path_timer -= delta
	if act_t > 0.0 or dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0:
		return
	var mp: Vector3 = game.mouse_ground_pos()
	var basic: Dictionary = Data.SKILLS[skill_ids[0]]
	if lmb and not game.ui_hover():
		var tgt = game.duel_opponent_near(mp, 1.65)
		if tgt == null:
			tgt = game.enemy_near(mp, 1.55)
		if tgt != null:
			target = tgt
			path.clear()
		elif Input.is_key_pressed(KEY_SHIFT):
			target = null
			_use(0, mp)
			return
		else:
			target = null
			_set_dest(mp)
	if target != null:
		if not is_instance_valid(target) or target.dead:
			target = null
		else:
			var rng: float = _skill_range(basic) + target.radius
			var d: float = _dist(position, target.position)
			var visible_t: bool = basic["type"] == "melee" or game.dungeon.has_los(position, target.position, 0.22)
			if d <= rng and visible_t:
				path.clear()
				_use(0, target.position)
			elif path_timer <= 0.0:
				path_timer = 0.2
				_path_to(target.position)


func _skill_range(sk: Dictionary) -> float:
	if sk["type"] == "melee":
		return float(sk["range"]) * S - 0.15
	return 14.5


func _set_dest(p: Vector3) -> void:
	if path_idx < path.size() and _dist(dest, p) < 0.35:
		return
	if path_timer > 0.0 and path.size() > 0:
		return
	path_timer = 0.1
	dest = p
	_path_to(p)


func _path_to(p: Vector3) -> void:
	if game.dungeon.has_los(position, p, radius * 0.85):
		path = [Vector3(p.x, 0.0, p.z)]
	else:
		path = game.dungeon.find_path(position, p, radius)
	path_idx = 0


func _move(delta: float) -> void:
	moving = false
	if act_t > 0.0 or dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0:
		return
	if path_idx < path.size():
		var to := Vector3(path[path_idx].x - position.x, 0.0, path[path_idx].z - position.z)
		var dist: float = to.length()
		var step: float = move_speed() * delta
		if dist <= maxf(step, 0.22):
			path_idx += 1
			stuck_t = 0.0
		else:
			facing = to / dist
			var before: Vector3 = position
			position = game.dungeon.move_entity(position, facing * step, radius)
			moving = true
			var moved: float = _dist(before, position)
			step_dist += moved
			if step_dist >= 1.35:
				step_dist = 0.0
				game.vfx.dust(position, 1)
			if moved < step * 0.15:
				stuck_t += delta
				if stuck_t > 0.25:
					path.clear()
					stuck_t = 0.0
			else:
				stuck_t = 0.0


# ---------------------------------------------------------------- skills
func _use(slot: int, aim: Vector3) -> bool:
	if act_t > 0.0 or dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0 or dead:
		return false
	var id: String = skill_ids[slot]
	var sk: Dictionary = Data.SKILLS[id]
	if cds[slot] > 0.0:
		return false
	var cost: float = float(sk.get("cost", 0.0)) * skill_cost_mult(id)
	if res < cost:
		if msg_cd <= 0.0:
			msg_cd = 1.0
			game.hud.log_msg("Not enough %s" % cls["res_name"], Color(0.6, 0.7, 1.0))
		return false
	var dir := Vector3(aim.x - position.x, 0.0, aim.z - position.z)
	dir = dir.normalized() if dir.length_squared() > 0.01 else facing
	facing = dir
	if sk["type"] != "aura":
		path.clear()
	res -= cost
	var cd: float = float(sk["cd"]) * cd_mult() * skill_cd_mult(id)
	cds[slot] = cd
	cd_max[slot] = maxf(cd, 0.01)
	act_total = float(sk["time"]) / aspd_mult()
	act_t = act_total
	_cast_rank_mult = skill_dmg_mult(id)
	match sk["type"]:
		"melee":
			act_mode = "melee"
			_do_melee(sk, dir)
		"proj":
			act_mode = "cast_proj"
			_do_proj(sk, dir)
		"nova":
			act_mode = "cast_nova"
			_do_nova(sk)
		"leap":
			act_mode = "leap"
			_do_leap(sk, aim)
		"teleport":
			act_mode = "cast_nova"
			_do_teleport(sk, aim)
		"buff":
			act_mode = "cast_nova"
			_do_buff(sk)
		"orbit":
			act_mode = "cast_nova"
			_do_orbit(sk)
		"charge":
			act_mode = "charge"
			_do_charge(sk, aim)
		"aura":
			act_mode = "cast_nova"
			_do_aura(sk)
		"storm":
			act_mode = "cast_nova"
			_do_storm(sk, aim)
		"summon":
			act_mode = "cast_nova"
			_do_summon(sk)
		"corpse_boom":
			act_mode = "cast_nova"
			_do_corpse_boom(sk, aim)
	if game != null and game.net != null and game.net.is_multiplayer():
		var st_vfx: String = "slash" if sk["type"] == "melee" else ("bolt" if sk["type"] == "proj" else "ring")
		game.net.broadcast_skill_vfx(position, aim, sk["color"], st_vfx)
	_cast_rank_mult = 1.0
	return true


func _do_melee(sk: Dictionary, dir: Vector3) -> void:
	var rng: float = float(sk["range"]) * S
	var arc: float = float(sk["arc"])
	var col: Color = sk["color"]
	var yaw: float = atan2(dir.x, dir.z)
	game.vfx.slash(position, yaw, minf(arc, TAU), rng, 0.25, col)
	game.sfx.play("swing", -4.0)
	var hit_any: bool = false
	var first_pos: Vector3 = position + dir * 1.8
	for e in game.enemies_in_radius(position, rng + 1.4):
		var to := Vector3(e.position.x - position.x, 0.0, e.position.z - position.z)
		var d: float = to.length()
		if d > rng + e.radius:
			continue
		if arc < TAU - 0.1:
			var half: float = arc * 0.5 + atan2(e.radius, maxf(d, 0.1))
			if absf(angle_difference(yaw, atan2(to.x, to.z))) > half:
				continue
		if not hit_any:
			first_pos = e.position
		var r: Array = roll(float(sk["mult"]))
		game.hit_enemy(e, r[0], r[1], position, 6.5)
		if not e.is_prop:
			hit_any = true
	var duel_m = game.duel_opponent_if_hit(position, rng)
	if duel_m != null:
		var to_d := Vector3(duel_m.position.x - position.x, 0.0, duel_m.position.z - position.z)
		var dd_m: float = to_d.length()
		var ok_arc: bool = (arc >= TAU - 0.1) or (absf(angle_difference(yaw, atan2(to_d.x, to_d.z))) <= arc * 0.5 + atan2(duel_m.radius, maxf(dd_m, 0.1)))
		if ok_arc:
			var rm_d: Array = roll(float(sk["mult"]))
			game.hit_duel_opponent(duel_m, rm_d[0], rm_d[1], position, 6.5)
			hit_any = true
	if hit_any:
		res = minf(max_res, res + float(sk.get("gain", 0.0)))
		game.shake(0.16 + (0.14 if float(sk["mult"]) > 1.5 else 0.0))
		if bool(sk.get("spawn_corpse", false)):
			game.add_corpse(first_pos)
	position = game.dungeon.move_entity(position, dir * 0.25, radius)


func _do_proj(sk: Dictionary, dir: Vector3) -> void:
	var n: int = int(sk.get("count", 1))
	var spread: float = float(sk.get("spread", 0.0))
	var ring: bool = bool(sk.get("ring", false))
	var col: Color = sk["color"]
	var base_a: float = atan2(dir.x, dir.z)
	var tip: Vector3 = rig.get_weapon_tip_pos()
	tip.y = clampf(tip.y, 0.85, 1.45)
	game.vfx.burst(tip - Vector3(0, 0.8, 0), col, 5, 4.5, 0.65, 0.25)
	for i in n:
		var a: float = TAU * i / n + randf() * 0.05 if ring else base_a + (i - (n - 1) * 0.5) * spread
		var d := Vector3(sin(a), 0.0, cos(a))
		var r: Array = roll(float(sk["mult"]))
		game.spawn_proj({
			"pos": tip + d * 0.35, "dir": d, "speed": float(sk["speed"]) * S, "dmg": r[0], "crit": r[1],
			"friendly": true, "radius": float(sk.get("radius", 7.0)) * S, "color": col,
			"pierce": int(sk.get("pierce", 0)), "explode": float(sk.get("explode", 0.0)) * S,
			"burn_dps": float(sk.get("burn_dps", 0.0)) * dmg_mult(),
			"poison_dps": float(sk.get("poison_dps", 0.0)) * dmg_mult(),
			"lifesteal": float(sk.get("lifesteal", 0.0)),
			"shatter": bool(sk.get("shatter", false)),
			"kb": float(sk.get("kb", 130.0)) * S,
			"kind": sk["kind"], "life": 1.45,
		})
	res = minf(max_res, res + float(sk.get("gain", 0.0)))
	game.sfx.play("fire" if sk["kind"] in ["fire", "boulder"] else "shoot", -4.0)


func _do_orbit(sk: Dictionary) -> void:
	var n: int = int(sk.get("count", 2))
	var col: Color = sk["color"]
	var kname: String = sk["kind"]
	var existing: Array = []
	for c in game.entities.get_children():
		if c is Proj3D and c.orbit and c.kind == kname:
			existing.append(c)
	while existing.size() + n > 6 and existing.size() > 0:
		existing.pop_front().queue_free()
	var base_a: float = Time.get_ticks_msec() * 0.003
	for i in n:
		game.spawn_proj({
			"pos": position + Vector3(0, 1.15, 0), "dir": Vector3.FORWARD, "dmg": float(sk["mult"]),
			"friendly": true, "radius": 0.45, "color": col, "kind": kname, "life": float(sk.get("dur", 6.5)),
			"orbit": true, "orbit_angle": base_a + TAU * i / n,
			"orbit_r": float(sk.get("orbit_r", 96.0)) * S * 0.9, "orbit_spd": float(sk.get("orbit_spd", 4.5)),
			"poison_dps": float(sk.get("poison_dps", 0.0)),
		})
	game.vfx.ring(position, 0.5, float(sk.get("orbit_r", 96.0)) * S, 0.35, col)
	game.sfx.play("nova", -5.0, 1.3)


func _do_charge(sk: Dictionary, aim: Vector3) -> void:
	var off := Vector3(aim.x - position.x, 0.0, aim.z - position.z)
	var max_r: float = float(sk["range"]) * S
	if off.length() > max_r:
		off = off.normalized() * max_r
	charge_to = game.dungeon.ray_clip(position, position + off, radius)
	charge_from = position
	charge_skill = sk
	charge_total = float(sk["time"])
	charge_t = charge_total
	charge_hits.clear()
	charge_step_t = 0.0
	act_t = 0.0
	game.sfx.play("roar" if bool(sk.get("landslide", false)) else "dodge", -4.0, 1.3)


func _do_aura(sk: Dictionary) -> void:
	var aname: String = sk["aura"]
	buffs[aname] = float(sk["dur"])
	aura_meta[aname + "_range"] = float(sk.get("range", 120.0))
	aura_meta[aname + "_mult"] = float(sk.get("mult", 0.8))
	aura_tick = 0.0
	game.vfx.ring(position, 0.4, float(sk.get("range", 120.0)) * S, 0.4, sk["color"])
	game.vfx.burst(position, sk["color"], 14, 7.0, 0.9, 0.5)
	game.sfx.play("buff", -3.0, 1.1)


func _do_storm(sk: Dictionary, aim: Vector3) -> void:
	var rad: float = float(sk["radius"]) * S
	var strikes: int = int(sk["strikes"])
	var col: Color = sk["color"]
	var off := Vector3(aim.x - position.x, 0.0, aim.z - position.z)
	if off.length() > 14.0:
		off = off.normalized() * 14.0
	var center: Vector3 = position + off
	var cands: Array = game.enemies_in_radius(center, rad)
	game.vfx.ring(center, 0.6, rad, 0.4, col)
	game.sfx.play("nova", -2.0, 1.4)
	game.shake(0.26)
	for i in strikes:
		var a: float = randf() * TAU
		var pt: Vector3 = center + Vector3(cos(a), 0.0, sin(a)) * randf_range(0.0, rad * 0.7)
		if cands.size() > 0:
			var en = cands[i % cands.size()]
			if is_instance_valid(en) and not en.dead:
				pt = en.position
		game.vfx.bolt(pt + Vector3(randf_range(-0.6, 0.6), 9.0, randf_range(-0.6, 0.6)), pt + Vector3(0, 0.4, 0), col, 0.26)
		game.vfx.ring(pt, 0.3, 2.4, 0.25, col)
		for e in game.enemies_in_radius(pt, 2.4):
			var r: Array = roll(float(sk["mult"]))
			game.hit_enemy(e, r[0], r[1], pt, 4.0)
			if float(sk.get("burn_dps", 0.0)) > 0.0:
				e.apply_dot("burn", float(sk["burn_dps"]) * dmg_mult() * _cast_rank_mult, 4.0)
			if float(sk.get("poison_dps", 0.0)) > 0.0:
				e.apply_dot("poison", float(sk["poison_dps"]) * dmg_mult() * _cast_rank_mult, 4.0)
		var rs_d: Array = roll(float(sk["mult"]))
		game.hit_duel_opponent_if_in_radius(pt, 2.4, rs_d[0], rs_d[1], 4.0)


func _do_summon(sk: Dictionary) -> void:
	var mkind: String = sk["minion"]
	var count: int = int(sk.get("count", 1))
	var cap: int = int(sk.get("cap", 3)) + max_minion_bonus()
	var col: Color = sk["color"]
	var spawned: int = 0
	var cur: int = game.count_player_minions(mkind)
	for _i in count:
		if cur + spawned >= cap:
			break
		var a: float = randf() * TAU
		var pos: Vector3 = game.dungeon.ray_clip(position, position + Vector3(cos(a) * 2.4, 0.0, sin(a) * 2.4), 0.6)
		game.spawn_minion(mkind, pos)
		spawned += 1
	if bool(sk.get("golem", false)) and game.count_player_minions("golem") == 0:
		var gp: Vector3 = game.dungeon.ray_clip(position, position + facing * 2.4, 0.8)
		game.spawn_minion("golem", gp)
		spawned += 1
	if sk.has("also"):
		var ak: String = sk["also"]
		var acap: int = 2 + max_minion_bonus()
		if game.count_player_minions(ak) < acap:
			var a2: float = randf() * TAU
			var ap: Vector3 = game.dungeon.ray_clip(position, position + Vector3(cos(a2) * 2.4, 0.0, sin(a2) * 2.4), 0.5)
			game.spawn_minion(ak, ap)
			spawned += 1
	if spawned == 0:
		for m in game.minions:
			if is_instance_valid(m) and not m.dead:
				m.heal_full()
		game.float_text(position + Vector3(0, 2.2, 0), "Minions Empowered!", col, 17)
	game.vfx.ring(position, 0.5, 3.6, 0.4, col)
	game.sfx.play("buff", -3.0, 0.8)


func _do_corpse_boom(sk: Dictionary, aim: Vector3) -> void:
	var rad: float = float(sk["radius"]) * S
	var col: Color = sk["color"]
	var pts: Array = game.vfx.consume_corpses_near(aim, 12.0, 3)
	if pts.size() == 0:
		pts = game.vfx.consume_corpses_near(position, 13.0, 3)
	var fallback: bool = false
	if pts.size() == 0:
		fallback = true
		var off := Vector3(aim.x - position.x, 0.0, aim.z - position.z)
		if off.length() > 10.0:
			off = off.normalized() * 10.0
		pts = [position + off]
	for cp in pts:
		var p: Vector3 = cp
		game.vfx.ring(p, 0.4, rad, 0.42, col)
		game.vfx.blood_spray(p, Vector3.ZERO, 18, 8.5, Color(0.55, 0.02, 0.04, 0.95), 0.45)
		game.vfx.add_blood_pool(p, Vector3.FORWARD, 1.5, Color(0.32, 0.015, 0.02, 0.9))
		game.vfx.add_scorch(p, rad * 0.7, col)
		game.vfx.burst(p, col, 16, 8.0, 1.1, 0.55)
		for e in game.enemies_in_radius(p, rad):
			var r: Array = roll(float(sk["mult"]) * (0.65 if fallback else 1.0))
			game.hit_enemy(e, r[0], r[1], p, 8.0)
		var rc_b: Array = roll(float(sk["mult"]) * (0.65 if fallback else 1.0))
		game.hit_duel_opponent_if_in_radius(p, rad, rc_b[0], rc_b[1], 8.0)
	game.sfx.play("boom", -2.0, 1.0)
	game.shake(0.38)


func _do_nova(sk: Dictionary) -> void:
	var rad: float = float(sk["radius"]) * S
	var col: Color = sk["color"]
	game.vfx.ring(position, 0.6, rad, 0.45, col)
	game.vfx.burst(position, col, 22, 9.5, 1.1, 0.55)
	game.sfx.play("nova")
	game.shake(0.28)
	if float(sk.get("heal_pct", 0.0)) > 0.0:
		heal(max_hp * float(sk["heal_pct"]))
	var bonus_thorns: float = thorns() * 0.5 if sk["name"] == "Payback" else 0.0
	for e in game.enemies_in_radius(position, rad):
		var r: Array = roll(float(sk["mult"]))
		game.hit_enemy(e, r[0] + bonus_thorns, r[1], position, 8.5)
		if not e.is_prop:
			if float(sk.get("slow", 0.0)) > 0.0:
				e.apply_slow(float(sk["slow"]), float(sk.get("slow_dur", 3.0)))
			if float(sk.get("burn_dps", 0.0)) > 0.0:
				e.apply_dot("burn", float(sk["burn_dps"]) * dmg_mult(), 3.5)
	var rn_d: Array = roll(float(sk["mult"]))
	game.hit_duel_opponent_if_in_radius(position, rad, rn_d[0] + bonus_thorns, rn_d[1], 8.5)


func _do_leap(sk: Dictionary, aim: Vector3) -> void:
	var off := Vector3(aim.x - position.x, 0.0, aim.z - position.z)
	var max_r: float = float(sk["range"]) * S
	if off.length() > max_r:
		off = off.normalized() * max_r
	leap_to = game.dungeon.ray_clip(position, position + off, radius)
	leap_from = position
	leap_skill = sk
	leap_total = 0.38
	leap_t = leap_total
	act_t = 0.0
	game.sfx.play("swing", -2.0, 0.7)


func _leap_land() -> void:
	var rad: float = float(leap_skill["radius"]) * S
	game.vfx.ring(position, 0.6, rad, 0.42, leap_skill["color"])
	game.vfx.burst(position, Color(0.85, 0.65, 0.4), 20, 9.0, 1.1, 0.6)
	game.vfx.add_scorch(position, rad * 0.8, Color(1.0, 0.45, 0.12))
	game.sfx.play("boom", -3.0, 1.1)
	game.shake(0.42)
	for e in game.enemies_in_radius(position, rad):
		var r: Array = roll(float(leap_skill["mult"]))
		game.hit_enemy(e, r[0], r[1], position, 9.5)
	var rl_d: Array = roll(float(leap_skill["mult"]))
	game.hit_duel_opponent_if_in_radius(position, rad, rl_d[0], rl_d[1], 9.5)
	if bool(leap_skill.get("quake", false)):
		game.vfx.ring(position, 0.4, rad * 1.35, 0.62, Color(1.0, 0.45, 0.12))
		for e in game.enemies_in_radius(position, rad * 1.35):
			if not e.is_prop:
				e.apply_dot("burn", 9.0 * dmg_mult(), 3.0)
	act_t = 0.12


func _do_teleport(sk: Dictionary, aim: Vector3) -> void:
	var off := Vector3(aim.x - position.x, 0.0, aim.z - position.z)
	var max_r: float = float(sk["range"]) * S
	if off.length() > max_r:
		off = off.normalized() * max_r
	var dst: Vector3 = game.dungeon.ray_clip(position, position + off, radius)
	var col: Color = sk["color"]
	game.vfx.ring(position, 0.2, 2.4, 0.3, col)
	game.vfx.burst(position, col, 14, 7.0, 0.9, 0.45)
	position = dst
	game.vfx.ring(position, 2.4, 0.2, 0.3, col)
	game.vfx.burst(position, col, 14, 7.0, 0.9, 0.45)
	game.sfx.play("teleport")
	invuln = 0.25


func _do_buff(sk: Dictionary) -> void:
	buffs[sk["buff"]] = float(sk["dur"])
	var col: Color = sk["color"]
	if float(sk.get("heal_pct", 0.0)) > 0.0:
		heal(max_hp * float(sk["heal_pct"]))
	game.vfx.ring(position, 0.4, 3.6, 0.5, col)
	game.vfx.burst(position, col, 18, 7.5, 0.95, 0.6)
	game.sfx.play("buff")
	game.float_text(position + Vector3(0, 2.4, 0), sk["name"] + "!", col, 20)


func _dodge() -> void:
	if dodge_cd > 0.0 or dodge_t > 0.0 or leap_t > 0.0 or charge_t > 0.0:
		return
	var mp: Vector3 = game.mouse_ground_pos()
	var dir := Vector3(mp.x - position.x, 0.0, mp.z - position.z)
	dodge_dir = dir.normalized() if dir.length_squared() > 0.04 else facing
	facing = dodge_dir
	dodge_t = 0.24
	dodge_cd = 2.5 * cd_mult()
	act_t = 0.0
	path.clear()
	target = null
	game.sfx.play("dodge")


func drink_potion() -> void:
	if potions <= 0 or potion_cd > 0.0 or hp >= max_hp or dead:
		return
	potions -= 1
	potion_cd = 8.0
	heal(max_hp * 0.45)
	game.sfx.play("potion")
	game.vfx.ring(position, 0.3, 2.2, 0.4, Color(1.0, 0.25, 0.25))


func heal(amount: float) -> void:
	var before: float = hp
	hp = minf(max_hp, hp + amount)
	var got: int = int(hp - before)
	if got > 0:
		game.float_text(position + Vector3(0, 2.2, 0), "+%d" % got, Color(0.4, 1.0, 0.45), 16)


func take_damage(amount: float, from: Vector3, attacker = null) -> void:
	if dead or is_untouchable():
		return
	var arm: float = armor()
	var red: float = arm / (arm + 60.0 + level * 12.0)
	var d: float = amount * (1.0 - red)
	if has_aspect("bulwark"):
		d *= 0.85
	d = maxf(1.0, d)
	hp -= d
	flash = 0.15
	rig.trigger_recoil()
	var away := Vector3(position.x - from.x, 0.0, position.z - from.z)
	away = away.normalized() if away.length_squared() > 0.001 else Vector3.BACK
	game.float_text(position + Vector3(0, 2.3, 0), str(int(d)), Color(1.0, 0.25, 0.2), 20)
	game.vfx.blood_spray(position, away, 8, 5.5, Color(0.48, 0.018, 0.022, 0.95), 0.35)
	game.vfx.add_blood_pool(position + away * 0.4, away, 0.7)
	game.sfx.play("hurt", -2.0)
	game.shake(0.28)
	game.hud.hurt = 0.5
	var th: float = thorns()
	if th > 0.0 and not _thorns_guard:
		_thorns_guard = true
		if attacker != null and is_instance_valid(attacker) and attacker is Enemy3D and not attacker.dead:
			game.hit_enemy(attacker, th * 0.65, false, position, 3.0)
			game.vfx.bolt(position + Vector3(0, 1.2, 0), attacker.position + Vector3(0, 1.1, 0), Color(1.0, 0.9, 0.4), 0.16)
		if buffs.has("retribution") or has_aspect("retribution"):
			game.vfx.ring(position, 0.5, 5.2, 0.3, Color(1.0, 0.88, 0.35))
			for e in game.enemies_in_radius(position, 5.2):
				if not e.is_prop:
					game.hit_enemy(e, th * 0.5, false, position, 4.5)
		_thorns_guard = false
	if hp <= 0.0:
		if game != null and game.net != null and game.net.is_duel_fighting():
			hp = 1.0
			lmb = false
			target = null
			game.vfx.blood_spray(position, Vector3.ZERO, 20, 7.0)
			game.sfx.play("die")
			game.net.report_local_duel_ko()
		else:
			hp = 0.0
			die()


func die() -> void:
	dead = true
	lmb = false
	target = null
	game.vfx.blood_spray(position, Vector3.ZERO, 26, 8.0)
	game.sfx.play("die")
	game.on_player_died()


func revive(pos: Vector3) -> void:
	dead = false
	hp = max_hp
	res = 0.0 if cls_id == "barbarian" else max_res * 0.6
	position = pos
	path.clear()
	invuln = 2.0
	buffs.clear()
	potions = maxi(potions, 2)


func add_xp(amount: float) -> void:
	var xp_mult: float = (1.35 if buffs.has("blessing_light") else 1.0) * gold_xp_mult()
	xp += amount * xp_mult
	while xp >= xp_next:
		xp -= xp_next
		level += 1
		stat_points += HeroCustom.LEVEL_STAT_POINTS
		skill_points += 1
		xp_next = 60.0 * pow(level, 1.4)
		recalc()
		hp = max_hp
		res = max_res
		game.sfx.play("levelup")
		game.vfx.ring(position, 0.4, 6.2, 0.8, Color(1.0, 0.88, 0.35))
		game.vfx.burst(position, Color(1.0, 0.9, 0.4), 24, 9.0, 1.1, 0.85)
		game.float_text(position + Vector3(0, 2.8, 0), "LEVEL %d!" % level, Color(1.0, 0.9, 0.4), 30)
		game.hud.show_banner("Level %d" % level, "+%d Stat Pts [U]  ·  +1 Skill Pt [J]" % HeroCustom.LEVEL_STAT_POINTS)
		game.save_all(false)


func add_item(item: Dictionary) -> bool:
	if bag.size() >= BAG_SIZE:
		return false
	bag.append(item)
	if int(item["rarity"]) == 3:
		game.sfx.play("legendary")
		game.hud.show_banner("Legendary!", item["name"])
	return true


func equip_from_bag(i: int) -> void:
	if i < 0 or i >= bag.size():
		return
	var it: Dictionary = bag[i]
	var slot: String = it["slot"]
	var old = equipment[slot]
	equipment[slot] = it
	if old != null:
		bag[i] = old
	else:
		bag.remove_at(i)
	recalc()
	if rig != null and rig.has_method("apply_equipment_visuals"):
		rig.apply_equipment_visuals(equipment)
	game.sfx.play("click")
	game.request_autosave()


func unequip(slot: String) -> void:
	var it = equipment[slot]
	if it == null or bag.size() >= BAG_SIZE:
		return
	equipment[slot] = null
	bag.append(it)
	recalc()
	if rig != null and rig.has_method("apply_equipment_visuals"):
		rig.apply_equipment_visuals(equipment)
	game.sfx.play("click")
	game.request_autosave()


func salvage(i: int) -> void:
	if i < 0 or i >= bag.size():
		return
	var it: Dictionary = bag[i]
	gold += Items.value(it)
	bag.remove_at(i)
	if game != null and game.materials is Dictionary:
		game.materials["iron_ore"] = int(game.materials.get("iron_ore", 0)) + 1
	game.sfx.play("coin")
	game.request_autosave()
