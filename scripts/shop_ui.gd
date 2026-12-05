class_name ShopUI
extends Control
## Sanctuary Camp NPC Services & Story Modal:
## Blacksmith Varek, Mystic Lyra, Alchemist Seraphina, Quartermaster Torin, and Sister Isolde.

var game
var mode: String = "varek" # mayor | varek | lyra | seraphina | torin | isolde | garrick | mounts | pets | crystals
var return_mode: String = "torin"
var hover_btn: int = -1
var msg: String = ""
var msg_col: Color = Color(0.95, 0.86, 0.55)

const PANEL := Vector2(688, 566)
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
	if mode == "mounts":
		# 2-column grid of 6 Rideable Mounts + Back/Close row at bottom
		if i < Data.MOUNT_ORDER.size():
			var col_i: int = i % 2
			var row_i: int = i / 2
			return Rect2(22.0 + col_i * 326.0, 112.0 + row_i * 112.0, 316.0, 102.0)
		return Rect2(22.0 + (i - Data.MOUNT_ORDER.size()) * 326.0, PANEL.y - 84.0, 316.0, 42.0)
	if mode == "pets":
		# 2-column grid of 8 Companion Pets + Back/Close row at bottom
		if i < Data.PET_ORDER.size():
			var col_i: int = i % 2
			var row_i: int = i / 2
			return Rect2(22.0 + col_i * 326.0, 110.0 + row_i * 88.0, 316.0, 80.0)
		return Rect2(22.0 + (i - Data.PET_ORDER.size()) * 326.0, PANEL.y - 84.0, 316.0, 42.0)
	var n_opts: int = _opt_count()
	var step_y: float = 52.0 if n_opts >= 7 else 56.0
	var btn_h: float = 44.0 if n_opts >= 7 else 46.0
	return Rect2(26, 112 + i * step_y, PANEL.x - 52, btn_h)


func _opt_count() -> int:
	if mode == "mounts":
		return Data.MOUNT_ORDER.size() + 2
	if mode == "pets":
		return Data.PET_ORDER.size() + 2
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
	if mode == "mounts":
		if i == Data.MOUNT_ORDER.size():
			mode = return_mode; msg = ""; game.sfx.play("click"); return
		if i == Data.MOUNT_ORDER.size() + 1:
			close(); return
		var mid: String = Data.MOUNT_ORDER[i]
		var md: Dictionary = Data.MOUNTS[mid]
		if p.owned_mounts.has(mid):
			if p.equipped_mount == mid:
				p.toggle_mount()
				msg = ("%s Mounted! Press [R] anytime to ride/dismount." if p.mounted else "Dismounted %s.") % md["name"]
			else:
				p.equip_mount(mid, true)
				game.sfx.play("buff")
				msg = "Equipped & Mounted %s! (%s)" % [md["name"], md["desc"]]
			msg_col = Items.RARITY_COLORS[int(md["rarity"])]
		else:
			var g_cost: int = int(md["gold"])
			var c_cost: int = int(md["crystals"])
			if c_cost > 0 and p.crystals >= c_cost and p.gold < g_cost:
				p.crystals -= c_cost
				p.equip_mount(mid, true)
				game.sfx.play("legendary")
				msg = "Unlocked %s with %d Crystals! Press [R] to Ride!" % [md["name"], c_cost]
				msg_col = Items.RARITY_COLORS[int(md["rarity"])]
				game.save_all(false)
			elif p.gold < g_cost:
				msg = ("Need %d Gold (or %d Crystals) for %s." % [g_cost, c_cost, md["name"]]) if c_cost > 0 else ("Need %d Gold for %s." % [g_cost, md["name"]])
				msg_col = Color(1.0, 0.38, 0.35)
			else:
				p.gold -= g_cost
				p.equip_mount(mid, true)
				game.sfx.play("legendary" if int(md["rarity"]) == 3 else "levelup", -3.0)
				game.vfx.ring(p.position, 0.5, 4.2, 0.5, md["glow"])
				msg = "Purchased & Mounted %s! (%s)" % [md["name"], md["desc"]]
				msg_col = Items.RARITY_COLORS[int(md["rarity"])]
				game.save_all(false)
		return
	if mode == "pets":
		if i == Data.PET_ORDER.size():
			mode = return_mode; msg = ""; game.sfx.play("click"); return
		if i == Data.PET_ORDER.size() + 1:
			close(); return
		var pid: String = Data.PET_ORDER[i]
		var pd: Dictionary = Data.PETS[pid]
		if p.owned_pets.has(pid):
			p.equip_pet(pid)
			game.sfx.play("buff")
			msg = "Active 3D Pet: %s (%s)" % [pd["name"], pd["desc"]]
			msg_col = Items.RARITY_COLORS[int(pd["rarity"])]
		else:
			var g_cost: int = int(pd["gold"])
			var c_cost: int = int(pd["crystals"])
			if c_cost > 0 and p.crystals >= c_cost and p.gold < g_cost:
				p.crystals -= c_cost
				p.equip_pet(pid)
				game.sfx.play("legendary")
				msg = "Adopted %s with %d Crystals! (%s)" % [pd["name"], c_cost, pd["desc"]]
				msg_col = Items.RARITY_COLORS[int(pd["rarity"])]
				game.save_all(false)
			elif p.gold < g_cost:
				msg = ("Need %d Gold (or %d Crystals) for %s." % [g_cost, c_cost, pd["name"]]) if c_cost > 0 else ("Need %d Gold for %s." % [g_cost, pd["name"]])
				msg_col = Color(1.0, 0.38, 0.35)
			else:
				p.gold -= g_cost
				p.equip_pet(pid)
				game.sfx.play("legendary" if int(pd["rarity"]) == 3 else "levelup", -3.0)
				game.vfx.ring(p.position, 0.4, 3.6, 0.45, pd["glow"])
				msg = "Adopted %s! Follows you in 3D (%s)" % [pd["name"], pd["desc"]]
				msg_col = Items.RARITY_COLORS[int(pd["rarity"])]
				game.save_all(false)
		return
	if mode == "crystals":
		match i:
			0:
				if p.gold < Data.CRYSTAL_PRICE_SINGLE:
					msg = "Need %d Gold for 1 Arcane Crystal." % Data.CRYSTAL_PRICE_SINGLE
					msg_col = Color(1.0, 0.38, 0.35)
				else:
					p.gold -= Data.CRYSTAL_PRICE_SINGLE
					p.crystals += 1
					game.sfx.play("pickup")
					msg = "Bought +1 Arcane Crystal! (Now: %d)" % p.crystals
					msg_col = Color(0.52, 0.92, 1.0)
					game.save_all(false)
			1:
				if p.gold < Data.CRYSTAL_PRICE_PACK5:
					msg = "Need %d Gold for 5 Arcane Crystals." % Data.CRYSTAL_PRICE_PACK5
					msg_col = Color(1.0, 0.38, 0.35)
				else:
					p.gold -= Data.CRYSTAL_PRICE_PACK5
					p.crystals += 5
					game.sfx.play("levelup", -4.0)
					msg = "Bought +5 Arcane Crystals Bundle! (Now: %d)" % p.crystals
					msg_col = Color(0.52, 0.92, 1.0)
					game.save_all(false)
			2:
				if p.crystals <= 0:
					msg = "No Arcane Crystals! Buy one above or loot from monsters/bosses."
					msg_col = Color(1.0, 0.38, 0.35)
				else:
					var res: Dictionary = p.roll_crystal_stat()
					if not res.is_empty():
						msg = "Crystal Infusion [%s]: Permanent %s!" % [res["tier"], res["text"]]
						msg_col = res["color"]
			3:
				if p.crystals <= 0:
					msg = "Need 1 Arcane Crystal to reforge Weapon affixes."
					msg_col = Color(1.0, 0.38, 0.35)
				elif p.equipment["weapon"] == null:
					msg = "Equip a Weapon first!"
					msg_col = Color(1.0, 0.55, 0.3)
				else:
					p.crystals -= 1
					Items.reroll_affixes(p.equipment["weapon"])
					p.recalc()
					game.sfx.play("levelup", -4.0)
					msg = "Crystal-Reforged %s with boosted random stats!" % p.equipment["weapon"]["name"]
					msg_col = Color(0.55, 0.95, 1.0)
					game.save_all(false)
			4:
				var jslot: String = "ring" if p.equipment.get("ring") != null else ("amulet" if p.equipment.get("amulet") != null else "")
				if p.crystals <= 0:
					msg = "Need 1 Arcane Crystal to reforge Ring/Amulet."
					msg_col = Color(1.0, 0.38, 0.35)
				elif jslot == "":
					msg = "Equip a Ring or Amulet first!"
					msg_col = Color(1.0, 0.55, 0.3)
				else:
					p.crystals -= 1
					Items.reroll_affixes(p.equipment[jslot])
					p.recalc()
					game.sfx.play("levelup", -4.0)
					msg = "Crystal-Reforged %s with boosted random stats!" % p.equipment[jslot]["name"]
					msg_col = Color(0.55, 0.95, 1.0)
					game.save_all(false)
			5:
				mode = return_mode; msg = ""; game.sfx.play("click")
			_:
				close()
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
					var grant: int = game.shrines_done * 12 + (35 if game.boss_slain else 0)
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
						var w: Dictionary = p.equipment["weapon"]
						var tmps: int = int(w.get("tempers", 0))
						if tmps >= 5:
							msg = "%s is already Master-Tempered (5/5 Max)!" % w["name"]
							msg_col = Color(1.0, 0.82, 0.35)
						else:
							p.gold -= cost
							w["tempers"] = tmps + 1
							w["dmin"] = roundf(float(w["dmin"]) * 1.06 + 1.0)
							w["dmax"] = roundf(float(w["dmax"]) * 1.06 + 1.0)
							w["ilvl"] = int(w["ilvl"]) + 1
							p.recalc()
							game.sfx.play("levelup", -4.0)
							msg = "Tempered %s (+6%% Dmg · %d/5)!" % [w["name"], tmps + 1]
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
						var arm_it: Dictionary = p.equipment[slot_pick]
						var rfs: int = int(arm_it.get("reinforces", 0))
						if rfs >= 5:
							msg = "%s is already Max Reinforced (5/5)!" % arm_it["name"]
							msg_col = Color(1.0, 0.82, 0.35)
						else:
							p.gold -= acost
							arm_it["reinforces"] = rfs + 1
							arm_it["armor"] = float(arm_it.get("armor", 0.0)) + 8.0
							var affs: Array = arm_it.get("affixes", [])
							affs.append({"id": "life", "val": 10.0})
							arm_it["affixes"] = affs
							arm_it["ilvl"] = int(arm_it["ilvl"]) + 1
							p.recalc()
							game.sfx.play("levelup", -5.0)
							msg = "Reinforced %s (+8 Armor, +10 Life · %d/5)!" % [arm_it["name"], rfs + 1]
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
						msg = "No Common/Uncommon items in satchel to salvage."
						msg_col = Color(0.8, 0.8, 0.8)
				4:
					return_mode = "varek"; mode = "crystals"; msg = ""; game.sfx.play("click")
		"lyra":
			match i:
				0:
					_buy_slot_gear(p, "ring", 42 + game.area_level * 14, "Enchanted Ring", 1.25)
				1:
					_buy_slot_gear(p, "amulet", 48 + game.area_level * 15, "Arcane Amulet", 1.25)
				2:
					return_mode = "lyra"; mode = "crystals"; msg = ""; game.sfx.play("click")
				3:
					return_mode = "lyra"; mode = "pets"; msg = ""; game.sfx.play("click")
				4:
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
						msg = "Drank Elixir of Ironblood! (+40 Armor for 90s)"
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
						msg = "Drank Elixir of Savagery! (+16% Dmg & +14% ASPD, 90s)"
						msg_col = Color(1.0, 0.72, 0.35)
				3:
					return_mode = "seraphina"; mode = "pets"; msg = ""; game.sfx.play("click")
		"torin":
			match i:
				0:
					return_mode = "torin"; mode = "mounts"; msg = ""; game.sfx.play("click")
				1:
					return_mode = "torin"; mode = "pets"; msg = ""; game.sfx.play("click")
				2:
					var unclaimed: int = maxi(0, game.kills - game.bounty_claimed_kills)
					if unclaimed <= 0:
						msg = "No unclaimed kills yet — slay foes in the crypt first!"
						msg_col = Color(0.84, 0.82, 0.78)
					else:
						var payout: int = unclaimed * 3
						game.bounty_claimed_kills = game.kills
						p.gold += payout
						game.sfx.play("coin")
						msg = "Claimed Slayer Bounty: +%d Gold for %d kills!" % [payout, unclaimed]
						msg_col = Color(1.0, 0.86, 0.35)
						game.save_all(false)
				3:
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
				4:
					_buy_slot_gear(p, "weapon", 42 + game.area_level * 13, "Garrison Weapon", 1.1)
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
						msg = "Watchtower Horn Sounded! (+30 Armor & +14% Speed, 120s)"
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
			var due_g: int = maxi(0, (game.shrines_done * 12 + (35 if game.boss_slain else 0)) - game.mayor_grant_claimed)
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
				"title": "BLACKSMITH VAREK · FORGE",
				"sub": "Weaponsmith, Armorer & Crystal Reforging  ·  Uncommon/Rare · 1.0% Legendary",
				"accent": Color(1.0, 0.56, 0.24),
				"opts": [
					["Forge Random Weapon (Uncommon/Rare · 1.0% Legendary)", "%d Gold" % (45 + al * 14)],
					["Temper Equipped Weapon (+6% Weapon Damage · Max 5x)", "%d Gold" % (35 + al * 15)],
					["Reinforce Equipped Armor (+8 Armor, +10 Life · Max 5x)", "%d Gold" % (30 + al * 12)],
					["Salvage All Common & Uncommon Bag Gear", "Earn Gold"],
					["Arcane Crystal Shop & Random Stat Reforging", "%d Crystals" % p.crystals],
					["Ask Varek about this Act's Forge Lore", "Story"],
					["Leave Forge", "[ESC]"],
				],
			}
		"lyra":
			return {
				"title": "MYSTIC LYRA · CRYSTALS & RELICS",
				"sub": "Arcane Crystals, Random Stats, Rings, Amulets & Companion Pets",
				"accent": Color(0.8, 0.5, 1.0),
				"opts": [
					["Purchase Enchanted Ring (Uncommon/Rare · 1.0% Legendary)", "%d Gold" % (42 + al * 14)],
					["Purchase Arcane Amulet (Uncommon/Rare · 1.0% Legendary)", "%d Gold" % (48 + al * 15)],
					["Arcane Crystal Shop & Roll Permanent Random Stats", "%d Crystals" % p.crystals],
					["Browse Companion Pet Menagerie (8 3D Pets w/ Stats)", "%d/8 Owned" % p.owned_pets.size()],
					["Swap Season 16 Meta Build", "Free"],
					["Ask Lyra about this Act's Visions", "Story"],
					["Leave Arcane Spire", "[ESC]"],
				],
			}
		"seraphina":
			return {
				"title": "ALCHEMIST SERAPHINA · APOTHECARY",
				"sub": "Crimson Flasks, 90s Combat Elixirs & Familiar Pet Menagerie",
				"accent": Color(0.32, 0.95, 0.64),
				"opts": [
					["Refill Crimson Healing Flask (%d/9)" % p.potions, "20 Gold"],
					["Brew Elixir of Ironblood (+40 Armor, 90s)", "30 Gold"],
					["Brew Elixir of Savagery (+16% Dmg & +14% ASPD, 90s)", "35 Gold"],
					["Browse Companion Pet Menagerie (8 3D Pets w/ Stats)", "%d/8 Owned" % p.owned_pets.size()],
					["Ask Seraphina about the Plague & Act Story", "Story"],
					["Leave Apothecary Cottage", "[ESC]"],
				],
			}
		"torin":
			return {
				"title": "QUARTERMASTER TORIN · STABLES & ARMORY",
				"sub": "Royal Mount Stables, 3D Companion Pets, Bounties & Garrison Weapons",
				"accent": Color(0.5, 0.82, 1.0),
				"opts": [
					["Royal Mount Stables (6 Rideable 3D Mounts w/ Stats · [R])", "%d/6 Owned" % p.owned_mounts.size()],
					["Companion Pet Menagerie (8 3D Pets w/ Stats)", "%d/8 Owned" % p.owned_pets.size()],
					["Claim Slayer Bounty (%d unclaimed kills)" % unclaimed, "+%d Gold" % (unclaimed * 3)],
					["Hire Sanctuary Sellsword (%d/2 Active)" % game.count_player_minions("guard"), "50 Gold"],
					["Purchase Garrison Weapon (Uncommon/Rare · 1.0% Legendary)", "%d Gold" % (42 + al * 13)],
					["Ask Torin about Stables & the Garrison", "Story"],
					["Leave Armory & Stables", "[ESC]"],
				],
			}
		"crystals":
			return {
				"title": "ARCANE CRYSTAL & RANDOM STAT SANCTUM",
				"sub": "Buy Crystals with Gold · Roll Permanent Random Stats · Reforge Gear",
				"accent": Color(0.45, 0.88, 1.0),
				"opts": [
					["Buy 1 Arcane Crystal", "%d Gold" % Data.CRYSTAL_PRICE_SINGLE],
					["Buy 5 Arcane Crystals Bundle (Save 250 Gold!)", "%d Gold" % Data.CRYSTAL_PRICE_PACK5],
					["Roll Permanent Random Crystal Stat (Uncommon → Legendary!)", "1 Crystal"],
					["Crystal-Reforge Equipped Weapon Random Affixes (+12% Roll)", "1 Crystal"],
					["Crystal-Reforge Equipped Ring / Amulet Affixes (+12% Roll)", "1 Crystal"],
					["← Back to Merchant", "Back"],
					["Close Sanctum", "[ESC]"],
				],
			}
		"garrick":
			return {
				"title": "CAPTAIN GARRICK · WATCHTOWER",
				"sub": "Gate & Tower Commander  ·  Town Walls, Waypoints & Garrison",
				"accent": Color(0.38, 0.86, 1.0),
				"opts": [
					["Open Waypoint Teleportation Map (Fast-Travel)", "Free"],
					["Sound Watchtower Horn (+30 Armor & +14% Speed, 120s)", "25 Gold"],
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
	var title_s: String = ""
	var sub_s: String = ""
	var acc: Color = GOLD_HI
	if mode == "mounts":
		title_s = "ROYAL MOUNT STABLES · 3D MOUNTS"
		sub_s = "Buy & Equip Rideable 3D Mounts with Combat & Speed Stats · Press [R] to Ride!"
		acc = Color(1.0, 0.78, 0.32)
	elif mode == "pets":
		title_s = "COMPANION PET MENAGERIE · 3D PETS"
		sub_s = "Adopt Loyal 3D Pets that Follow You in Combat & Boost Your Stats!"
		acc = Color(0.38, 0.96, 0.62)
	else:
		var meta: Dictionary = _meta_for_mode()
		title_s = meta["title"]
		sub_s = meta["sub"]
		acc = meta["accent"]
	draw_rect(Rect2(Vector2.ZERO, PANEL), IRON_DARK)
	draw_rect(Rect2(0, 0, PANEL.x, 100), Color(0.085, 0.07, 0.092, 0.94))
	draw_rect(Rect2(0, 0, PANEL.x, 3), Color(acc.r, acc.g, acc.b, 0.75))
	draw_rect(Rect2(Vector2.ZERO, PANEL), GOLD_HI, false, 2.5)
	draw_rect(Rect2(6, 6, PANEL.x - 12, PANEL.y - 12), Color(acc.r, acc.g, acc.b, 0.25), false, 1.0)
	draw_line(Vector2(18, 100), Vector2(PANEL.x - 18, 100), GOLD_DIM, 1.5)

	_t(Vector2(0, 36), title_s, 23, acc.lightened(0.18), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, false, true)
	_t(Vector2(0, 59), sub_s, 11, Color(0.84, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x)
	_t(Vector2(0, 84), "Gold: %d   ·   Crystals: %d   ·   Potions: %d/9   ·   %s" % [p.gold, p.crystals, p.potions, Items.drop_rates_summary()], 11, Color(1.0, 0.86, 0.44), HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)

	if mode == "mounts" or mode == "pets":
		var is_m: bool = (mode == "mounts")
		var order: Array = Data.MOUNT_ORDER if is_m else Data.PET_ORDER
		var dict: Dictionary = Data.MOUNTS if is_m else Data.PETS
		for i in order.size():
			var id_k: String = order[i]
			var d: Dictionary = dict[id_k]
			var r: Rect2 = _btn_rect(i)
			var hov: bool = (hover_btn == i)
			var owned: bool = p.owned_mounts.has(id_k) if is_m else p.owned_pets.has(id_k)
			var active: bool = (p.equipped_mount == id_k) if is_m else (p.equipped_pet == id_k)
			var rcol: Color = Items.RARITY_COLORS[int(d["rarity"])]
			var rname: String = Items.RARITY_NAMES[int(d["rarity"])]
			draw_rect(r, Color(0.14, 0.12, 0.19, 0.96) if (hov or active) else Color(0.072, 0.064, 0.09, 0.94))
			draw_rect(Rect2(r.position, Vector2(5.0, r.size.y)), rcol)
			draw_rect(r, GOLD_HI if active else (rcol if hov else Color(rcol.r, rcol.g, rcol.b, 0.55)), false, 2.0 if (active or hov) else 1.3)
			# Color swatch emblem representing the 3D Mount / Pet
			var sw_c: Color = d.get("coat", d.get("col", rcol))
			draw_circle(r.position + Vector2(26, r.size.y * 0.5), 14.0, sw_c)
			draw_arc(r.position + Vector2(26, r.size.y * 0.5), 14.0, 0, TAU, 18, d.get("glow", rcol), 2.2)
			_t(r.position + Vector2(48, 22), "%s  [%s]" % [d["name"], rname], 12, rcol.lightened(0.15), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 56, true)
			var desc_f: Font = Art.font_ui if Art.font_ui != null else ThemeDB.fallback_font
			draw_multiline_string(desc_f, r.position + Vector2(48, 39), String(d["desc"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 56, 10, 2, Color(0.88, 0.88, 0.86))
			var price_s: String = ""
			var pcol: Color = Color(1.0, 0.86, 0.42)
			if active:
				price_s = ("ACTIVE · RIDING [R]" if (is_m and p.mounted) else ("ACTIVE · CLICK TO RIDE [R]" if is_m else "ACTIVE 3D PET ✓"))
				pcol = Color(0.42, 1.0, 0.58)
			elif owned:
				price_s = "OWNED · CLICK TO EQUIP"
				pcol = Color(0.55, 0.90, 1.0)
			else:
				var gc: int = int(d["gold"])
				var cc: int = int(d["crystals"])
				var cry_word: String = "Crystal" if cc == 1 else "Crystals"
				price_s = ("BUY: %d Gold  or  %d %s" % [gc, cc, cry_word]) if cc > 0 else ("BUY: %d Gold" % gc)
				pcol = Color(1.0, 0.86, 0.38) if (p.gold >= gc or (cc > 0 and p.crystals >= cc)) else Color(0.86, 0.44, 0.40)
			_t(r.position + Vector2(48, r.size.y - 12), price_s, 11, pcol, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 56, true)
		var foot: Array = [["← Back to Merchant", GOLD_DIM], ["Close [ESC]", GOLD_HI]]
		for fi in 2:
			var idx_f: int = order.size() + fi
			var rf: Rect2 = _btn_rect(idx_f)
			var fh: bool = (hover_btn == idx_f)
			draw_rect(rf, Color(0.18, 0.14, 0.22, 0.96) if fh else Color(0.08, 0.07, 0.10, 0.92))
			draw_rect(rf, GOLD_HI if fh else foot[fi][1], false, 1.6)
			_t(rf.position + Vector2(0, 26), foot[fi][0], 13, GOLD_HI if fh else Color(0.92, 0.9, 0.86), HORIZONTAL_ALIGNMENT_CENTER, rf.size.x, true)
	else:
		var opts: Array = _meta_for_mode()["opts"]
		for i in opts.size():
			var r: Rect2 = _btn_rect(i)
			var hov: bool = hover_btn == i
			var is_story: bool = (mode != "crystals" and i == opts.size() - 2)
			var bcol: Color = acc if hov else (Color(0.55, 0.48, 0.34, 0.9) if is_story else GOLD_DIM)
			draw_rect(r, Color(0.17, 0.14, 0.2, 0.96) if hov else (Color(0.09, 0.075, 0.11, 0.92) if is_story else Color(0.075, 0.066, 0.088, 0.92)))
			draw_rect(Rect2(r.position, Vector2(4.0, r.size.y)), acc if (hov or is_story) else GOLD_DIM)
			draw_rect(r, bcol, false, 1.8 if hov else 1.4)
			_t(r.position + Vector2(16, 28), opts[i][0], 13, Color(0.98, 0.96, 0.9) if not is_story else Color(0.98, 0.89, 0.66), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
			_t(r.position + Vector2(0, 28), opts[i][1], 12, acc.lightened(0.2) if is_story else Color(1.0, 0.86, 0.42), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 14, true)

	if msg != "":
		_t(Vector2(0, PANEL.y - 16), msg, 12, msg_col, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, true)
