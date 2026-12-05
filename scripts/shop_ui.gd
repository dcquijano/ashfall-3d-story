class_name ShopUI
extends Control
## Sanctuary Camp NPC Services & Story Modal:
## Blacksmith Varek, Mystic Lyra, Alchemist Seraphina, Quartermaster Torin, and Sister Isolde.

var game
var mode: String = "varek" # mayor | varek | lyra | seraphina | torin | isolde | garrick
var hover_btn: int = -1
var msg: String = ""
var msg_col: Color = Color(0.95, 0.86, 0.55)

const PANEL := Vector2(616, 502)
const IRON_DARK := Color(0.05, 0.044, 0.058, 0.98)
const GOLD_DIM := Color(0.48, 0.38, 0.22, 0.94)
const GOLD_HI := Color(0.88, 0.74, 0.44, 0.98)


func _ready() -> void:
	Art.ensure_loaded()
	size = PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open_for(npc_role: String) -> void:
	mode = npc_role
	msg = ""
	visible = true
	_center()
	if game.inv != null:
		game.inv.visible = false
	if game.settings_ui != null:
		game.settings_ui.visible = false
	game.sfx.play("click")


func close() -> void:
	visible = false
	game.sfx.play("click")


func _center() -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = ((vp - PANEL) * 0.5).floor()


func _btn_rect(i: int) -> Rect2:
	return Rect2(26, 114 + i * 56, PANEL.x - 52, 46)


func _opt_count() -> int:
	return (_meta_for_mode()["opts"] as Array).size()


func _process(_delta: float) -> void:
	if visible:
		_center()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var n_opts: int = _opt_count()
	if event is InputEventMouseMotion:
		hover_btn = -1
		for i in n_opts:
			if _btn_rect(i).has_point(event.position):
				hover_btn = i
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hover_btn = -1
		for i in n_opts:
			if _btn_rect(i).has_point(event.position):
				hover_btn = i
		if hover_btn >= 0:
			_action(hover_btn)
			accept_event()
		queue_redraw()


func _open_story_lore() -> void:
	var b_idx: int = game.dungeon.theme_idx if game.dungeon != null else -1
	var lore: Dictionary = Story.npc_lore(mode, game.floor_n, b_idx)
	visible = false
	if not lore.is_empty():
		game.open_dialogue(lore["speaker"], lore["title"], lore["text"], game.player.cls_id)


func _buy_slot_gear(p, slot_id: String, cost: int, label_prefix: String, boost: float = 1.15) -> void:
	if p.gold < cost:
		msg = "Need %d gold for %s." % [cost, label_prefix]
		msg_col = Color(1.0, 0.38, 0.35)
	elif p.bag.size() >= Player3D.BAG_SIZE:
		msg = "Satchel is full! Salvage items at Blacksmith Varek first."
		msg_col = Color(1.0, 0.4, 0.35)
	else:
		p.gold -= cost
		var it: Dictionary = Items.generate(game.area_level + 1, boost, -1, slot_id)
		p.add_item(it)
		game.sfx.play("legendary" if int(it["rarity"]) == 3 else "pickup")
		msg = "%s: %s! (Check [I] Satchel)" % [label_prefix, it["name"]]
		msg_col = Items.RARITY_COLORS[it["rarity"]]
		game.save_all(false)


func _action(i: int) -> void:
	var p = game.player
	if p == null:
		return
	var n_opts: int = _opt_count()
	if i == n_opts - 2:
		_open_story_lore()
		return
	if i == n_opts - 1:
		close()
		return
	match mode:
		"mayor":
			match i:
				0:
					if game.town_rank >= 5:
						msg = "Ashfall has reached Maximum Prosperity (Rank 5/5)!"
						msg_col = Color(1.0, 0.88, 0.42)
					else:
						var rcost: int = 80 * game.town_rank
						if p.gold < rcost:
							msg = "Need %d gold to rebuild Ashfall to Rank %d." % [rcost, game.town_rank + 1]
							msg_col = Color(1.0, 0.38, 0.35)
						else:
							p.gold -= rcost
							game.town_rank += 1
							p.recalc()
							p.hp = p.max_hp
							game.sfx.play("levelup", -3.0)
							game.vfx.ring(p.position, 0.5, 4.5, 0.55, Color(1.0, 0.82, 0.32))
							msg = "Ashfall Rebuilt to Rank %d/5! (+%d%% Permanent HP & Dmg)" % [game.town_rank, (game.town_rank - 1) * 5]
							msg_col = Color(0.45, 1.0, 0.58)
							game.save_all(false)
				1:
					if p.gold < 25:
						msg = "Need 25 gold to seal a Town Prosperity Decree."
						msg_col = Color(1.0, 0.38, 0.35)
					else:
						p.gold -= 25
						p.buffs["town_decree"] = 180.0
						game.sfx.play("buff")
						game.vfx.ring(p.position, 0.4, 3.6, 0.45, Color(1.0, 0.8, 0.3))
						msg = "Town Decree Sealed! (+15% Move Speed & +25% Gold Find, 180s)"
						msg_col = Color(1.0, 0.88, 0.42)
				2:
					var grant: int = game.shrines_done * 35 + (100 if game.boss_slain else 0)
					var due: int = maxi(0, grant - game.mayor_grant_claimed)
					if due <= 0:
						msg = "Shatter Shrines or slay the Act Boss to claim Civic Grants!"
						msg_col = Color(0.84, 0.82, 0.78)
					else:
						game.mayor_grant_claimed = grant
						p.gold += due
						p.add_xp(float(due) * 0.8)
						game.sfx.play("coin")
						msg = "Civic Grant Awarded: +%d Gold & Bonus XP!" % due
						msg_col = Color(1.0, 0.88, 0.38)
						game.save_all(false)
		"varek":
			match i:
				0:
					_buy_slot_gear(p, "weapon", 45 + game.area_level * 14, "Forged Weapon", 1.2)
				1:
					var cost: int = 35 + game.area_level * 15
					if p.gold < cost:
						msg = "Not enough gold! Need %d gold." % cost
						msg_col = Color(1.0, 0.38, 0.35)
					elif p.equipment["weapon"] == null:
						msg = "Equip a weapon first!"
						msg_col = Color(1.0, 0.55, 0.3)
					else:
						p.gold -= cost
						var w: Dictionary = p.equipment["weapon"]
						w["dmin"] = roundf(float(w["dmin"]) * 1.15 + 1.0)
						w["dmax"] = roundf(float(w["dmax"]) * 1.15 + 2.0)
						w["ilvl"] = int(w["ilvl"]) + 1
						p.recalc()
						game.sfx.play("levelup", -4.0)
						msg = "Tempered %s! (+15%% Weapon Damage)" % w["name"]
						msg_col = Color(0.45, 1.0, 0.55)
						game.save_all(false)
				2:
					var acost: int = 30 + game.area_level * 12
					var slot_pick: String = ""
					for s in ["chest", "helm", "boots"]:
						if p.equipment[s] != null:
							slot_pick = s
							break
					if slot_pick == "":
						msg = "Equip a Chest, Helm, or Boots piece first!"
						msg_col = Color(1.0, 0.58, 0.32)
					elif p.gold < acost:
						msg = "Need %d gold to reinforce armor." % acost
						msg_col = Color(1.0, 0.38, 0.35)
					else:
						p.gold -= acost
						var arm_it: Dictionary = p.equipment[slot_pick]
						arm_it["armor"] = float(arm_it.get("armor", 0.0)) + 12.0
						var affs: Array = arm_it.get("affixes", [])
						affs.append({"id": "life", "val": 18.0})
						arm_it["affixes"] = affs
						arm_it["ilvl"] = int(arm_it["ilvl"]) + 1
						p.recalc()
						game.sfx.play("levelup", -5.0)
						msg = "Reinforced %s! (+12 Armor, +18 Life)" % arm_it["name"]
						msg_col = Color(0.45, 1.0, 0.55)
						game.save_all(false)
				3:
					var salvaged: int = 0
					var earned: int = 0
					for bi in range(p.bag.size() - 1, -1, -1):
						if int(p.bag[bi]["rarity"]) <= 1:
							earned += Items.value(p.bag[bi])
							p.bag.remove_at(bi)
							salvaged += 1
					if salvaged > 0:
						p.gold += earned
						game.sfx.play("coin")
						msg = "Salvaged %d items for +%d gold!" % [salvaged, earned]
						msg_col = Color(1.0, 0.86, 0.35)
					else:
						msg = "No Common/Magic items in satchel to salvage."
						msg_col = Color(0.8, 0.8, 0.8)
		"lyra":
			match i:
				0:
					_buy_slot_gear(p, "ring", 42 + game.area_level * 14, "Enchanted Ring", 1.25)
				1:
					_buy_slot_gear(p, "amulet", 48 + game.area_level * 15, "Arcane Amulet", 1.25)
				2:
					_buy_slot_gear(p, "", 45 + game.area_level * 15, "Mystery Relic", 1.3)
				3:
					p.swap_build()
					msg = "Switched to %s [%s-TIER]!" % [p.build["name"], p.build["tier"]]
					msg_col = Data.TIER_COLORS.get(p.build["tier"], GOLD_HI)
		"seraphina":
			match i:
				0:
					var pcost: int = 20
					if p.potions >= 9:
						msg = "Potion belt is already full (9/9)!"
						msg_col = Color(0.9, 0.85, 0.65)
					elif p.gold < pcost:
						msg = "Need %d gold to refill a Crimson Flask." % pcost
						msg_col = Color(1.0, 0.38, 0.35)
					else:
						p.gold -= pcost
						p.potions = mini(9, p.potions + 1)
						game.sfx.play("potion")
						msg = "Restocked +1 Crimson Flask (%d/9)." % p.potions
						msg_col = Color(0.45, 1.0, 0.55)
				1:
					if p.gold < 30:
						msg = "Need 30 gold for Elixir of Ironblood."
						msg_col = Color(1.0, 0.38, 0.35)
					else:
						p.gold -= 30
						p.buffs["elixir_iron"] = 90.0
						game.sfx.play("buff")
						game.vfx.ring(p.position, 0.4, 3.2, 0.4, Color(0.32, 0.95, 0.64))
						msg = "Drank Elixir of Ironblood! (+55 Armor for 90s)"
						msg_col = Color(0.42, 0.96, 0.68)
				2:
					if p.gold < 35:
						msg = "Need 35 gold for Elixir of Savagery."
						msg_col = Color(1.0, 0.38, 0.35)
					else:
						p.gold -= 35
						p.buffs["elixir_fury"] = 90.0
						game.sfx.play("buff")
						game.vfx.ring(p.position, 0.4, 3.2, 0.4, Color(1.0, 0.5, 0.25))
						msg = "Drank Elixir of Savagery! (+25% Dmg & +20% ASPD, 90s)"
						msg_col = Color(1.0, 0.72, 0.35)
		"torin":
			match i:
				0:
					var unclaimed: int = maxi(0, game.kills - game.bounty_claimed_kills)
					if unclaimed <= 0:
						msg = "No unclaimed kills yet — slay foes in the crypt first!"
						msg_col = Color(0.84, 0.82, 0.78)
					else:
						var payout: int = unclaimed * 12
						game.bounty_claimed_kills = game.kills
						p.gold += payout
						game.sfx.play("coin")
						msg = "Claimed Slayer Bounty: +%d Gold for %d kills!" % [payout, unclaimed]
						msg_col = Color(1.0, 0.86, 0.35)
						game.save_all(false)
				1:
					var cur_guards: int = game.count_player_minions("guard")
					if cur_guards >= 2:
						msg = "Max Sanctuary Sellswords active (2/2)!"
						msg_col = Color(0.88, 0.85, 0.7)
					elif p.gold < 50:
						msg = "Need 50 gold to hire a Sanctuary Sellsword."
						msg_col = Color(1.0, 0.38, 0.35)
					else:
						p.gold -= 50
						var a: float = randf() * TAU
						var sp: Vector3 = game.dungeon.ray_clip(p.position, p.position + Vector3(cos(a) * 2.0, 0.0, sin(a) * 2.0), 0.6)
						game.spawn_minion("guard", sp)
						game.sfx.play("buff")
						msg = "Sanctuary Sellsword joined your party! (%d/2)" % (cur_guards + 1)
						msg_col = Color(0.55, 0.86, 1.0)
				2:
					_buy_slot_gear(p, "weapon", 42 + game.area_level * 13, "Garrison Weapon", 1.1)
				3:
					var slots_a: Array = ["chest", "helm", "boots"]
					_buy_slot_gear(p, slots_a[randi() % slots_a.size()], 40 + game.area_level * 12, "Garrison Armor", 1.0)
		"garrick":
			match i:
				0:
					visible = false
					game.waypoint_ui.open()
				1:
					if p.gold < 25:
						msg = "Need 25 gold to sound the Watchtower Horn."
						msg_col = Color(1.0, 0.38, 0.35)
					else:
						p.gold -= 25
						p.buffs["town_watch"] = 120.0
						game.sfx.play("roar", -6.0, 1.25)
						game.vfx.ring(p.position, 0.5, 4.2, 0.5, Color(0.38, 0.86, 1.0))
						msg = "Watchtower Horn Sounded! (+40 Armor & +20% Speed, 120s)"
						msg_col = Color(0.48, 0.9, 1.0)
				2:
					if p.gold < 35:
						msg = "Need 35 gold to rally the Watchtower Garrison."
						msg_col = Color(1.0, 0.38, 0.35)
					else:
						p.gold -= 35
						for m in game.minions:
							if is_instance_valid(m) and not m.dead:
								m.heal_full()
						if game.count_player_minions("guard") < 2:
							var a: float = randf() * TAU
							var sp: Vector3 = game.dungeon.ray_clip(p.position, p.position + Vector3(cos(a) * 2.0, 0.0, sin(a) * 2.0), 0.6)
							game.spawn_minion("guard", sp)
						game.sfx.play("buff")
						msg = "Garrison Rallied! All companions healed & Watchman deployed."
						msg_col = Color(0.55, 0.88, 1.0)
		"isolde":
			match i:
				0:
					p.hp = p.max_hp
					p.res = p.max_res
					game.sfx.play("levelup", -6.0)
					game.vfx.ring(p.position, 0.4, 3.8, 0.5, Color(1.0, 0.94, 0.62))
					game.vfx.burst(p.position, Color(1.0, 0.92, 0.55), 14, 5.5, 0.8, 0.55)
					msg = "The Light restores your Life & Resource to 100%!"
					msg_col = Color(1.0, 0.94, 0.65)
				1:
					if p.gold < 25:
						msg = "Need 25 gold offering for Blessing of the Light."
						msg_col = Color(1.0, 0.38, 0.35)
					else:
						p.gold -= 25
						p.buffs["blessing_light"] = 120.0
						game.sfx.play("buff")
						game.vfx.ring(p.position, 0.4, 3.8, 0.5, Color(1.0, 0.92, 0.58))
						msg = "Anointed! +35% XP Gain & rapid Life Regen (120s)"
						msg_col = Color(1.0, 0.92, 0.55)
				2:
					if game.save_all(true):
						msg = "Sanctified & saved hero progress (%s)!" % game.last_saved_time
						msg_col = Color(0.45, 1.0, 0.55)


func _t(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, bold: bool = false, title: bool = false) -> void:
	var f: Font = Art.font_title if title else (Art.font_bold if bold else Art.font_ui)
	if f == null:
		f = ThemeDB.fallback_font
	draw_string_outline(f, pos, s, align, w, sz, 3, Color(0, 0, 0, 0.92))
	draw_string(f, pos, s, align, w, sz, col)


func _meta_for_mode() -> Dictionary:
	var p = game.player
	var al: int = game.area_level
	var unclaimed: int = maxi(0, game.kills - game.bounty_claimed_kills)
	match mode:
		"mayor":
			var due_g: int = maxi(0, (game.shrines_done * 35 + (100 if game.boss_slain else 0)) - game.mayor_grant_claimed)
			var rk_lbl: String = "Max Rank (5/5)" if game.town_rank >= 5 else "%d Gold" % (80 * game.town_rank)
			return {
				"title": "MAYOR ALDRIC · TOWN HALL",
				"sub": "Lord Mayor of Ashfall  ·  Town Rank %d/5 (+%d%% Permanent HP & Dmg)" % [game.town_rank, (game.town_rank - 1) * 5],
				"accent": Color(1.0, 0.78, 0.3),
				"opts": [
					["Fund Ashfall Town Rebuild (Rank %d → %d)" % [game.town_rank, mini(5, game.town_rank + 1)], rk_lbl],
					["Seal Town Prosperity Decree (+15% Speed & +25% Gold, 180s)", "25 Gold"],
					["Claim Act Milestone Civic Grant", "+%d Gold" % due_g],
					["Read Mayor Aldric's Charter & Future Story", "Story"],
					["Leave Town Hall", "[ESC]"],
				],
			}
		"varek":
			return {
				"title": "BLACKSMITH VAREK",
				"sub": "Master Weaponsmith & Armorer  ·  Forge Weapons, Temper & Salvage",
				"accent": Color(1.0, 0.56, 0.24),
				"opts": [
					["Forge Random Weapon (Magic/Rare · 1% Legendary)", "%d Gold" % (45 + al * 14)],
					["Temper Equipped Weapon (+15% Damage)", "%d Gold" % (35 + al * 15)],
					["Reinforce Equipped Armor (+12 Armor, +18 Life)", "%d Gold" % (30 + al * 12)],
					["Salvage All Common & Magic Bag Gear", "Earn Gold"],
					["Ask Varek about this Act's Forge Lore", "Story"],
					["Leave Forge", "[ESC]"],
				],
			}
		"lyra":
			return {
				"title": "MYSTIC LYRA · RINGS & AMULETS",
				"sub": "Occultist & Jeweler  ·  Enchanted Rings, Arcane Amulets & Relics",
				"accent": Color(0.8, 0.5, 1.0),
				"opts": [
					["Purchase Enchanted Ring (Magic/Rare · 1% Legendary)", "%d Gold" % (42 + al * 14)],
					["Purchase Arcane Amulet (Magic/Rare · 1% Legendary)", "%d Gold" % (48 + al * 15)],
					["Gamble Mystery Relic (Any Slot · 1% Legendary)", "%d Gold" % (45 + al * 15)],
					["Swap Season 16 Meta Build", "Free"],
					["Ask Lyra about this Act's Visions", "Story"],
					["Leave Arcane Lectern", "[ESC]"],
				],
			}
		"seraphina":
			return {
				"title": "ALCHEMIST SERAPHINA",
				"sub": "Apothecary & Elixirs  ·  Crimson flasks & 90s combat tonics",
				"accent": Color(0.32, 0.95, 0.64),
				"opts": [
					["Refill Crimson Healing Flask (%d/9)" % p.potions, "20 Gold"],
					["Brew Elixir of Ironblood (+55 Armor, 90s)", "30 Gold"],
					["Brew Elixir of Savagery (+25% Dmg & +20% ASPD, 90s)", "35 Gold"],
					["Ask Seraphina about the Plague & Act Story", "Story"],
					["Leave Apothecary Cauldron", "[ESC]"],
				],
			}
		"torin":
			return {
				"title": "QUARTERMASTER TORIN · ARMORY",
				"sub": "Weapons, Armor, Bounties & Sanctuary Sellswords",
				"accent": Color(0.5, 0.82, 1.0),
				"opts": [
					["Claim Slayer Bounty (%d unclaimed kills)" % unclaimed, "+%d Gold" % (unclaimed * 12)],
					["Hire Sanctuary Sellsword (%d/2 Active)" % game.count_player_minions("guard"), "50 Gold"],
					["Purchase Garrison Weapon (Magic/Rare · 1% Legendary)", "%d Gold" % (42 + al * 13)],
					["Purchase Garrison Armor (Magic/Rare · 1% Legendary)", "%d Gold" % (40 + al * 12)],
					["Ask Torin about the Fallen Garrison", "Story"],
					["Leave War Chest", "[ESC]"],
				],
			}
		"garrick":
			return {
				"title": "CAPTAIN GARRICK · WATCHTOWER",
				"sub": "Gate & Tower Commander  ·  Town Walls, Waypoints & Garrison",
				"accent": Color(0.38, 0.86, 1.0),
				"opts": [
					["Open Waypoint Teleportation Map (Fast-Travel)", "Free"],
					["Sound Watchtower Horn (+40 Armor & +20% Speed, 120s)", "25 Gold"],
					["Rally Watchtower Guard & Heal All Minions", "35 Gold"],
					["Ask Captain Garrick about the Town Walls & Towers", "Story"],
					["Leave Watchtower Post", "[ESC]"],
				],
			}
		_:
			return {
				"title": "SISTER ISOLDE",
				"sub": "Cathedral Healer  ·  Free full restore & Blessing of the Light",
				"accent": Color(1.0, 0.94, 0.68),
				"opts": [
					["Restore Full Life & Resource at Font", "Free"],
					["Anoint Blessing of the Light (+35% XP & Regen, 120s)", "25 Gold"],
					["Sanctify & Save Hero Progress", "Free"],
					["Ask Isolde about the Cathedral & Reliquaries", "Story"],
					["Leave Blessing Font", "[ESC]"],
				],
			}


func _draw() -> void:
	var p = game.player
	if p == null:
		return
	var meta: Dictionary = _meta_for_mode()
	var acc: Color = meta["accent"]
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 100), Color(0.085, 0.07, 0.092, 0.94))
	draw_rect(Rect2(0, 0, PANEL.x, 3), Color(acc.r, acc.g, acc.b, 0.75))
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(acc.r, acc.g, acc.b, 0.25), false, 1.0)
	draw_line(Vector2(18, 100), Vector2(PANEL.x - 18, 100), GOLD_DIM, 1.5)

	_t(Vector2(0, 38), meta["title"], 25, acc.lightened(0.18), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 62), meta["sub"], 12, Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)
	_t(Vector2(0, 86), "Gold: %d   ·   Potions: %d/9   ·   Kills: %d   ·   %s" % [p.gold, p.potions, game.kills, game.cur_act.get("act", "ACT I")], 13, Color(1.0, 0.86, 0.44), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)

	var opts: Array = meta["opts"]
	for i in opts.size():
		var r: Rect2 = _btn_rect(i)
		var hov: bool = hover_btn == i
		var is_story: bool = (i == opts.size() - 2)
		var bcol: Color = acc if hov else (Color(0.55, 0.48, 0.34, 0.9) if is_story else GOLD_DIM)
		draw_rect(r, Color(0.17, 0.14, 0.2, 0.96) if hov else (Color(0.09, 0.075, 0.11, 0.92) if is_story else Color(0.075, 0.066, 0.088, 0.92)))
		draw_rect(Rect2(r.position, Vector2(4.0, r.size.y)), acc if (hov or is_story) else GOLD_DIM)
		draw_rect(r, bcol, false, 1.8 if hov else 1.4)
		_t(r.position + Vector2(18, 29), opts[i][0], 14, Color(0.98, 0.96, 0.9) if not is_story else Color(0.98, 0.89, 0.66), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		_t(r.position + Vector2(0, 29), opts[i][1], 13, acc.lightened(0.2) if is_story else Color(1.0, 0.86, 0.42), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, true)

	if msg != "":
		_t(Vector2(0, PANEL.y - 16), msg, 13, msg_col, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)
