extends Node

const MUTANTS_DATA_PATH: String = "res://Data/mutants.json"
const GAME_DATA_PATH: String = "res://Data/game_data.json"
const WARRIOR_SHEET_PATH: String = "res://warrior_sheet.png"
const UIManagerScript = preload("res://UIManager.gd")

var turn_manager: TurnManager
var visual_controller: CombatVisualController

var mutants_pool: Array = []
var game_data: Dictionary = {}

var player_animators: Array[CombatSpriteAnimator] = []
var enemy_animators: Array[CombatSpriteAnimator] = []

var hud_cards: Dictionary = {}

var round_banner_label: Label
var log_label: Label
var attack_button: Button
var retreat_button: Button
var _is_animating_turn: bool = false

func configure_3v3_arena(shared_mutants: Array, shared_game_data: Dictionary = {}) -> void:
	if not shared_mutants.is_empty():
		mutants_pool = shared_mutants
	if not shared_game_data.is_empty():
		game_data = shared_game_data

func _ready() -> void:
	randomize()
	_ensure_data_loaded()

	# 1. Draft Player Squad from owned mutants (prioritizing spliced Tier 2 hybrids!) & Enemy Squad from 100-mutant pool
	var p_dicts: Array[Dictionary] = _pick_player_squad_mutants(3)
	var e_dicts: Array[Dictionary] = _pick_random_mutants(3)

	var p_team: Array[CharacterStats] = []
	var e_team: Array[CharacterStats] = []

	for i in range(3):
		var p_stat: CharacterStats = _build_stats_from_mutant_dict(p_dicts[i])
		p_stat.formation_slot = _slot_from_index(i)
		p_team.append(p_stat)

		var e_stat: CharacterStats = _build_stats_from_mutant_dict(e_dicts[i])
		e_stat.formation_slot = _slot_from_index(i)
		e_team.append(e_stat)

	# 2. Arrange 3v3 sprites in Vanguard (front), Center (middle), and Flank (back) formations
	_setup_team_sprites(p_team, e_team)

	# 3. Configure TurnManager
	turn_manager = get_node_or_null("TurnManager") as TurnManager
	if not turn_manager:
		turn_manager = TurnManager.new()
		turn_manager.name = "TurnManager"
		add_child(turn_manager)

	turn_manager.player_team = p_team
	turn_manager.enemy_team = e_team

	# 4. Bind CombatVisualController to all 6 sprite animators & tint by element
	visual_controller = get_node_or_null("VisualController") as CombatVisualController
	if not visual_controller:
		visual_controller = CombatVisualController.new()
		visual_controller.name = "VisualController"
		add_child(visual_controller)

	visual_controller.bind_teams(turn_manager, player_animators, enemy_animators)
	_tint_team_sprites(p_team, player_animators)
	_tint_team_sprites(e_team, enemy_animators)

	# 5. Build 3v3 Combat HUD (6 Health Bars with Formation & Trait badges)
	_setup_combat_ui(p_team, e_team)

	# 6. Connect TurnManager signals & start battle (which applies trait modifiers & sorts by Speed)
	turn_manager.round_started.connect(_on_round_started)
	turn_manager.turn_ready.connect(_on_turn_ready)
	turn_manager.attack_performed.connect(_on_attack_performed)
	turn_manager.combatant_defeated.connect(_on_combatant_defeated)
	turn_manager.combat_ended.connect(_on_combat_ended)

	_append_log("=== 3v3 TACTICAL ARENA (FORMATIONS & TRAITS ACTIVE) ===")
	turn_manager.start_combat()
	_refresh_all_health_bars()

func _slot_from_index(idx: int) -> CharacterStats.FormationSlot:
	if idx == 0:
		return CharacterStats.FormationSlot.VANGUARD
	elif idx == 1:
		return CharacterStats.FormationSlot.CENTER
	return CharacterStats.FormationSlot.FLANK

# --- DATA LOADING & DRAFTING ---

func _ensure_data_loaded() -> void:
	if game_data.is_empty():
		var main_node: Node = get_node_or_null("/root/Main")
		if main_node and main_node.has_method("get_game_data"):
			game_data = main_node.get_game_data()
		elif not GameManager.game_data.is_empty():
			game_data = GameManager.game_data
		elif FileAccess.file_exists(GAME_DATA_PATH):
			var g_file := FileAccess.open(GAME_DATA_PATH, FileAccess.READ)
			if g_file:
				var g_json := JSON.new()
				if g_json.parse(g_file.get_as_text()) == OK and g_json.data is Dictionary:
					game_data = g_json.data
				g_file.close()

	if mutants_pool.is_empty():
		var main_node: Node = get_node_or_null("/root/Main")
		if main_node and main_node.has_method("get_mutants_pool"):
			mutants_pool = main_node.get_mutants_pool()

	if mutants_pool.is_empty() and FileAccess.file_exists(MUTANTS_DATA_PATH):
		var m_file := FileAccess.open(MUTANTS_DATA_PATH, FileAccess.READ)
		if m_file:
			var m_json := JSON.new()
			if m_json.parse(m_file.get_as_text()) == OK:
				if m_json.data is Dictionary and m_json.data.has("mutants"):
					mutants_pool = m_json.data["mutants"]
				elif m_json.data is Array:
					mutants_pool = m_json.data
			m_file.close()

	if mutants_pool.is_empty() and game_data.has("mutants") and game_data["mutants"] is Array:
		mutants_pool = game_data["mutants"]

func _pick_player_squad_mutants(count: int) -> Array[Dictionary]:
	var owned_dicts: Array[Dictionary] = GameManager.get_all_owned_mutant_dicts()
	if owned_dicts.size() < count:
		return _pick_random_mutants(count)

	# Sort owned mutants so Tier 2+ hybrids take priority, shuffling within the same tier
	owned_dicts.shuffle()
	owned_dicts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("tier", 1)) > int(b.get("tier", 1))
	)

	var picked: Array[Dictionary] = []
	for i in range(count):
		picked.append(owned_dicts[i])
	return picked

func _pick_random_mutants(count: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var pool_copy: Array = mutants_pool.duplicate()
	pool_copy.shuffle()

	for i in range(count):
		if i < pool_copy.size() and pool_copy[i] is Dictionary:
			result.append(pool_copy[i])
		else:
			result.append({
				"id": "fallback_%d" % i,
				"name": "Magma Golem #%d" % (i + 1),
				"family": "Pyroclast",
				"tier": 1,
				"hp": 250,
				"attack": 40,
				"defense": 15,
				"speed": 30 + i * 10,
				"element": "Pyro",
				"trait": "Stoic"
			})
	return result

func _build_stats_from_mutant_dict(data: Dictionary) -> CharacterStats:
	var m_id: String = str(data.get("id", "mutant_000"))
	var m_name: String = str(data.get("name", "Unknown Mutant"))
	var m_family: String = str(data.get("family", "Pyroclast"))
	var m_tier: int = int(data.get("tier", 1))
	var hp: int = int(data.get("hp", 200))
	var atk: int = int(data.get("attack", 30))
	var def_val: int = int(data.get("defense", 10))
	var spd: int = int(data.get("speed", 50))
	var m_trait: String = str(data.get("trait", "Stoic"))
	var elem_enum: CharacterStats.Element = _parse_element(str(data.get("element", "Neutral")))

	return CharacterStats.new(m_name, hp, atk, def_val, spd, elem_enum, m_id, m_family, m_trait, m_tier)

func _parse_element(elem_name: String) -> CharacterStats.Element:
	match elem_name.to_lower():
		"pyro", "fire", "pyroclast":
			return CharacterStats.Element.FIRE
		"aqua", "water", "tideborn":
			return CharacterStats.Element.WATER
		"terra", "earth", "sylvan":
			return CharacterStats.Element.EARTH
		"aether", "air", "light", "aetherian":
			return CharacterStats.Element.AETHER
		"umbra", "shadow", "void", "umbral":
			return CharacterStats.Element.UMBRA
		"mecha", "tech", "steel", "mechatron":
			return CharacterStats.Element.MECHA
		"prism", "crystal", "prismatic":
			return CharacterStats.Element.PRISM
		_:
			return CharacterStats.Element.NEUTRAL

func _element_to_short_tag(elem: CharacterStats.Element) -> String:
	match elem:
		CharacterStats.Element.FIRE: return "Pyro"
		CharacterStats.Element.WATER: return "Aqua"
		CharacterStats.Element.EARTH: return "Terra"
		CharacterStats.Element.AETHER: return "Aether"
		CharacterStats.Element.UMBRA: return "Umbra"
		CharacterStats.Element.MECHA: return "Mecha"
		CharacterStats.Element.PRISM: return "Prism"
		_: return "Neutral"

func _get_element_color(elem: CharacterStats.Element) -> Color:
	var key: String = _element_to_short_tag(elem)
	var elements: Dictionary = game_data.get("elements", {})
	if elements.has(key) and elements[key] is Dictionary:
		var hex: String = str(elements[key].get("color", ""))
		if not hex.is_empty():
			return Color.from_string(hex, Color.WHITE)

	match elem:
		CharacterStats.Element.FIRE: return Color("ff5522")
		CharacterStats.Element.WATER: return Color("1e90ff")
		CharacterStats.Element.EARTH: return Color("55b848")
		CharacterStats.Element.AETHER: return Color("ffd86b")
		CharacterStats.Element.UMBRA: return Color("9b4dff")
		CharacterStats.Element.MECHA: return Color("5cc8d7")
		CharacterStats.Element.PRISM: return Color("ff66c4")
		_: return Color.WHITE

# --- FORMATION SPRITE SETUP ---

func _setup_team_sprites(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	player_animators.clear()
	enemy_animators.clear()

	var sheet: Texture2D = load(WARRIOR_SHEET_PATH) as Texture2D

	var p_container: Node2D = get_node_or_null("PlayerTeamSprites") as Node2D
	if not p_container:
		p_container = Node2D.new()
		p_container.name = "PlayerTeamSprites"
		add_child(p_container)

	var e_container: Node2D = get_node_or_null("EnemyTeamSprites") as Node2D
	if not e_container:
		e_container = Node2D.new()
		e_container.name = "EnemyTeamSprites"
		add_child(e_container)

	# Formation coordinates:
	# Slot 0 = Vanguard (Front, closest to center battle line)
	# Slot 1 = Center (Middle)
	# Slot 2 = Flank (Back, furthest from center battle line)
	var player_positions: Array[Vector2] = [
		Vector2(445, 285), # Vanguard (Front)
		Vector2(365, 380), # Center (Middle)
		Vector2(285, 475)  # Flank (Back)
	]
	var enemy_positions: Array[Vector2] = [
		Vector2(705, 285), # Vanguard (Front)
		Vector2(785, 380), # Center (Middle)
		Vector2(865, 475)  # Flank (Back)
	]
	var slot_titles: Array[String] = ["VANGUARD (-10% Dmg Taken)", "CENTER", "FLANK (+10% Dmg Dealt)"]

	for i in range(3):
		var p_node_name: String = "PlayerSprite%d" % (i + 1)
		var p_anim: CombatSpriteAnimator = p_container.get_node_or_null(p_node_name) as CombatSpriteAnimator
		if not p_anim:
			p_anim = CombatSpriteAnimator.new()
			p_anim.name = p_node_name
			p_anim.texture_sheet = sheet
			p_container.add_child(p_anim)
		var p_scale: float = 0.45 if p_team[i].tier >= 2 else 0.39
		p_anim.scale = Vector2(p_scale, p_scale)
		p_anim.position = player_positions[i]
		_attach_formation_pedestal_label(p_anim, slot_titles[i], Color("7fd4ff"))
		player_animators.append(p_anim)

		var e_node_name: String = "EnemySprite%d" % (i + 1)
		var e_anim: CombatSpriteAnimator = e_container.get_node_or_null(e_node_name) as CombatSpriteAnimator
		if not e_anim:
			e_anim = CombatSpriteAnimator.new()
			e_anim.name = e_node_name
			e_anim.texture_sheet = sheet
			e_anim.flip_h = true
			e_container.add_child(e_anim)
		e_anim.scale = Vector2(0.39, 0.39)
		e_anim.position = enemy_positions[i]
		_attach_formation_pedestal_label(e_anim, slot_titles[i], Color("ff9eb5"))
		enemy_animators.append(e_anim)

func _attach_formation_pedestal_label(sprite_node: Node2D, slot_text: String, col: Color) -> void:
	var existing: Label = sprite_node.get_node_or_null("FormationTag") as Label
	if not existing:
		existing = Label.new()
		existing.name = "FormationTag"
		existing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		existing.position = Vector2(-150, 95)
		existing.custom_minimum_size = Vector2(300, 26)
		existing.add_theme_font_size_override("font_size", 24)
		existing.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		existing.add_theme_constant_override("shadow_offset_x", 1)
		existing.add_theme_constant_override("shadow_offset_y", 2)
		sprite_node.add_child(existing)
	existing.text = slot_text
	existing.add_theme_color_override("font_color", col)

func _tint_team_sprites(team: Array[CharacterStats], animators: Array[CombatSpriteAnimator]) -> void:
	for i in range(mini(team.size(), animators.size())):
		var elem_col: Color = _get_element_color(team[i].element)
		animators[i].modulate = Color.WHITE.lerp(elem_col, 0.35)
		animators[i].self_modulate = Color.WHITE

# --- 3v3 HUD & HEALTH BARS ---

func _setup_combat_ui(p_team: Array[CharacterStats], e_team: Array[CharacterStats]) -> void:
	hud_cards.clear()
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()

	var bg_layer := CanvasLayer.new()
	bg_layer.name = "ArenaBackground"
	bg_layer.layer = -50
	add_child(bg_layer)

	var bg_rect := ColorRect.new()
	bg_rect.color = Color("081224")
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(bg_rect)

	var ui_layer := CanvasLayer.new()
	ui_layer.name = "CombatUI"
	add_child(ui_layer)

	# Top Turn-Order & Round Banner
	var banner_panel := PanelContainer.new()
	banner_panel.theme = ui_theme
	banner_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner_panel.offset_left = 290.0
	banner_panel.offset_right = -290.0
	banner_panel.offset_top = 10.0
	banner_panel.offset_bottom = 64.0
	ui_layer.add_child(banner_panel)

	round_banner_label = Label.new()
	round_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	round_banner_label.add_theme_color_override("font_color", Color("ffd86b"))
	round_banner_label.add_theme_font_size_override("font_size", 15)
	banner_panel.add_child(round_banner_label)

	# Left Column: 3 Player Mutant Health Bar Cards
	var left_col := VBoxContainer.new()
	left_col.name = "PlayerTeamHUD"
	left_col.theme = ui_theme
	left_col.offset_left = 14.0
	left_col.offset_right = 294.0
	left_col.offset_top = 70.0
	left_col.offset_bottom = 452.0
	left_col.add_theme_constant_override("separation", 8)
	ui_layer.add_child(left_col)

	for fighter in p_team:
		left_col.add_child(_create_fighter_hud_card(fighter, true))

	# Right Column: 3 Enemy Mutant Health Bar Cards
	var right_col := VBoxContainer.new()
	right_col.name = "EnemyTeamHUD"
	right_col.theme = ui_theme
	right_col.anchor_left = 1.0
	right_col.anchor_right = 1.0
	right_col.offset_left = -294.0
	right_col.offset_right = -14.0
	right_col.offset_top = 70.0
	right_col.offset_bottom = 452.0
	right_col.add_theme_constant_override("separation", 8)
	ui_layer.add_child(right_col)

	for fighter in e_team:
		right_col.add_child(_create_fighter_hud_card(fighter, false))

	# Bottom Panel: Scrolling Combat Log + Attack / Retreat Controls
	var bottom_panel := PanelContainer.new()
	bottom_panel.theme = ui_theme
	bottom_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 18.0
	bottom_panel.offset_right = -18.0
	bottom_panel.offset_top = -182.0
	bottom_panel.offset_bottom = -12.0
	ui_layer.add_child(bottom_panel)

	var bottom_hbox := HBoxContainer.new()
	bottom_hbox.add_theme_constant_override("separation", 20)
	bottom_panel.add_child(bottom_hbox)

	var scroll := ScrollContainer.new()
	scroll.name = "LogScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_hbox.add_child(scroll)

	log_label = Label.new()
	log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 14)
	scroll.add_child(log_label)

	var action_vbox := VBoxContainer.new()
	action_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	action_vbox.add_theme_constant_override("separation", 10)
	action_vbox.custom_minimum_size = Vector2(215, 0)
	bottom_hbox.add_child(action_vbox)

	attack_button = Button.new()
	attack_button.text = "Attack! (Next Turn)"
	attack_button.custom_minimum_size = Vector2(205, 54)
	attack_button.pressed.connect(_on_attack_button_pressed)
	action_vbox.add_child(attack_button)

	retreat_button = Button.new()
	retreat_button.text = "Retreat to Base"
	retreat_button.custom_minimum_size = Vector2(205, 42)
	retreat_button.pressed.connect(_on_retreat_pressed)
	action_vbox.add_child(retreat_button)

func _create_fighter_hud_card(fighter: CharacterStats, is_player: bool) -> PanelContainer:
	var card := PanelContainer.new()
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color("0d203d") if is_player else Color("24122b")
	card_sb.bg_color.a = 0.94
	card_sb.border_color = Color("3d6ea8") if is_player else Color("8f3b5b")
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(10)
	card_sb.content_margin_left = 10.0
	card_sb.content_margin_right = 10.0
	card_sb.content_margin_top = 7.0
	card_sb.content_margin_bottom = 7.0
	card.add_theme_stylebox_override("panel", card_sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	card.add_child(vbox)

	var tier_prefix: String = "[T%d] " % fighter.tier if fighter.tier > 1 else ""
	var name_lbl := Label.new()
	name_lbl.text = "%s%s [%s]" % [tier_prefix, fighter.character_name, _element_to_short_tag(fighter.element)]
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", _get_element_color(fighter.element).lightened(0.25))
	name_lbl.clip_text = true
	vbox.add_child(name_lbl)

	var role_lbl := Label.new()
	role_lbl.text = "%s  |  Trait: %s" % [fighter.get_formation_name(), fighter.character_trait]
	role_lbl.add_theme_font_size_override("font_size", 11)
	role_lbl.add_theme_color_override("font_color", Color("ffd86b"))
	role_lbl.clip_text = true
	vbox.add_child(role_lbl)

	var stats_lbl := Label.new()
	stats_lbl.text = "SPD %d  |  ATK %d  |  DEF %d" % [fighter.speed, fighter.attack, fighter.defense]
	stats_lbl.add_theme_font_size_override("font_size", 11)
	stats_lbl.add_theme_color_override("font_color", Color("bfd2f2"))
	vbox.add_child(stats_lbl)

	var hp_bar := ProgressBar.new()
	hp_bar.min_value = 0.0
	hp_bar.max_value = float(fighter.max_health)
	hp_bar.value = float(fighter.current_health)
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(0, 17)

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("08111f")
	bar_bg.set_corner_radius_all(6)

	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("2ecc71") if is_player else Color("e74c3c")
	bar_fill.set_corner_radius_all(6)

	hp_bar.add_theme_stylebox_override("background", bar_bg)
	hp_bar.add_theme_stylebox_override("fill", bar_fill)
	vbox.add_child(hp_bar)

	var hp_text := Label.new()
	hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_text.add_theme_font_size_override("font_size", 11)
	hp_text.text = "%d / %d HP" % [fighter.current_health, fighter.max_health]
	hp_bar.add_child(hp_text)

	hud_cards[fighter] = {
		"panel": card,
		"stylebox": card_sb,
		"is_player": is_player,
		"name_lbl": name_lbl,
		"role_lbl": role_lbl,
		"stats_lbl": stats_lbl,
		"hp_bar": hp_bar,
		"hp_text": hp_text
	}
	return card

func _refresh_all_health_bars() -> void:
	var active_actor: CharacterStats = turn_manager.get_current_actor() if turn_manager else null

	for fighter in hud_cards.keys():
		var c: CharacterStats = fighter as CharacterStats
		var ui: Dictionary = hud_cards[fighter]
		var bar: ProgressBar = ui["hp_bar"] as ProgressBar
		var txt: Label = ui["hp_text"] as Label
		var stats_lbl: Label = ui["stats_lbl"] as Label
		var role_lbl: Label = ui["role_lbl"] as Label
		var sb: StyleBoxFlat = ui["stylebox"] as StyleBoxFlat
		var panel: PanelContainer = ui["panel"] as PanelContainer
		var is_player: bool = bool(ui["is_player"])

		stats_lbl.text = "SPD %d  |  ATK %d  |  DEF %d" % [c.speed, c.attack, c.defense]
		role_lbl.text = "%s  |  Trait: %s" % [c.get_formation_name(), c.character_trait]

		bar.max_value = float(c.max_health)
		bar.value = float(c.current_health)
		txt.text = "%d / %d HP" % [c.current_health, c.max_health] if c.is_alive() else "DEFEATED"

		if not c.is_alive():
			panel.modulate = Color(0.55, 0.55, 0.6, 0.72)
			sb.border_color = Color("3a404d")
			sb.set_border_width_all(1)
		elif c == active_actor:
			panel.modulate = Color.WHITE
			sb.border_color = Color("ffd86b")
			sb.set_border_width_all(3)
		else:
			panel.modulate = Color.WHITE
			sb.border_color = Color("3d6ea8") if is_player else Color("8f3b5b")
			sb.set_border_width_all(2)

# --- TURN & COMBAT SIGNALS ---

func _on_attack_button_pressed() -> void:
	if not turn_manager or not turn_manager.combat_active or _is_animating_turn:
		return

	_is_animating_turn = true
	attack_button.disabled = true
	turn_manager.execute_turn()

func _on_round_started(round_number: int, turn_order: Array[CharacterStats]) -> void:
	var order_names: PackedStringArray = PackedStringArray()
	for f in turn_order:
		order_names.append("%s(%d)" % [f.character_name, f.speed])
	_append_log("\n--- Round %d | Speed Order: %s ---" % [round_number, " -> ".join(order_names)])

func _on_turn_ready(active_combatant: CharacterStats, is_player_team: bool) -> void:
	var team_tag: String = "ALLY" if is_player_team else "ENEMY"
	if round_banner_label and turn_manager:
		round_banner_label.text = "Round %d  |  Next: [%s | %s] %s (SPD %d, %s)" % [
			turn_manager.current_round,
			team_tag,
			active_combatant.get_formation_short_tag(),
			active_combatant.character_name,
			active_combatant.speed,
			active_combatant.character_trait
		]
	if attack_button and not _is_animating_turn:
		attack_button.text = "Attack! (%s)" % active_combatant.character_name
	_refresh_all_health_bars()

func _on_attack_performed(attacker: CharacterStats, defender: CharacterStats, damage: int) -> void:
	var side_tag: String = "[Ally %s]" % attacker.get_formation_short_tag() if turn_manager.is_player_combatant(attacker) else "[Enemy %s]" % attacker.get_formation_short_tag()
	_append_log("%s %s strikes %s (%s) for %d dmg! (%d/%d HP)" % [
		side_tag,
		attacker.character_name,
		defender.character_name,
		defender.get_formation_short_tag(),
		damage,
		defender.current_health,
		defender.max_health
	])
	_refresh_all_health_bars()

	await get_tree().create_timer(0.55).timeout
	if visual_controller and turn_manager and turn_manager.combat_active:
		visual_controller.reset_living_to_idle()

	_is_animating_turn = false
	if turn_manager and turn_manager.combat_active and attack_button:
		var next_actor: CharacterStats = turn_manager.get_current_actor()
		if next_actor:
			attack_button.text = "Attack! (%s)" % next_actor.character_name
		attack_button.disabled = false

func _on_combatant_defeated(combatant: CharacterStats, was_player_team: bool) -> void:
	var fallen_side: String = "Ally" if was_player_team else "Enemy"
	_append_log("  >> %s %s (%s) has fallen!" % [fallen_side, combatant.character_name, combatant.get_formation_short_tag()])
	_refresh_all_health_bars()

func _on_combat_ended(player_won: bool) -> void:
	_is_animating_turn = false
	if attack_button:
		attack_button.disabled = true
		attack_button.text = "Battle Complete"

	if round_banner_label:
		round_banner_label.text = "VICTORY! +500 Gold!" if player_won else "DEFEAT!"

	if player_won:
		_append_log("\nVICTORY! Your squad conquered the arena (+500 Gold)!")
		GameManager.add_gold(500)
	else:
		_append_log("\nDEFEAT... Your squad was overwhelmed. Returning to Sanctuary.")

	await get_tree().create_timer(3.0).timeout
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_base"):
		main_node.go_to_base()

func _on_retreat_pressed() -> void:
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_base"):
		main_node.go_to_base()

func _append_log(line: String) -> void:
	if log_label:
		log_label.text += line + "\n"
		var scroll: ScrollContainer = log_label.get_parent() as ScrollContainer
		if scroll:
			await get_tree().process_frame
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
