extends CanvasLayer
class_name RosterUI

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const LevelUpVFXScript = preload("res://Scripts/Managers/LevelUpVFX.gd")
const MUTANT_DETAIL_SCENE_PATH: String = "res://Scenes/UI/MutantDetailUI.tscn"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"
const MUTANT_SHEETS_DIR: String = "res://Assets/Mutants/Sheets"

var backdrop: ColorRect
## Full-screen beast-pen art. Must be a member, not a local in _build_ui(), so
## hide_all() can actually hide it -- otherwise it stays over the World Map.
var bg_tex: TextureRect
var panel: PanelContainer
var avatar_grid: GridContainer
var inspector_avatar: TextureRect
var detail_title: Label
var detail_rarity_lbl: Label
var detail_stats_lbl: Label
var inspector_hp_bar: TextureProgressBar
var inspector_mana_bar: TextureProgressBar
var level_up_btn: Button
var feed_option: OptionButton
var feed_btn: Button
var merge_option: OptionButton
var merge_btn: Button
var feedback_label: Label
var codex_detail_btn: Button
var mutant_detail_modal: MutantDetailUI
var _black_key_mat: ShaderMaterial

var selected_inv_index: int = 0
var _fodder_indices: Array[int] = []
var _triplet_keys: Array[String] = []
var _avatar_cache: Dictionary = {} # key -> AtlasTexture

const RARITY_COLORS: Dictionary = {
	"Common": Color("b8c4d8"),
	"Rare": Color("47b2ff"),
	"Epic": Color("c56bff"),
	"Legendary": Color("ffae33")
}

func _ready() -> void:
	if ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
		var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
		if shd:
			_black_key_mat = ShaderMaterial.new()
			_black_key_mat.shader = shd
	_build_ui()
	if ResourceLoader.exists(MUTANT_DETAIL_SCENE_PATH):
		var md_scn: PackedScene = load(MUTANT_DETAIL_SCENE_PATH) as PackedScene
		if md_scn:
			mutant_detail_modal = md_scn.instantiate() as MutantDetailUI
			add_child(mutant_detail_modal)
	GameManager.mutants_inventory_changed.connect(_on_inventory_changed)
	GameManager.mutant_leveled_up.connect(_on_mutant_leveled_up_vfx)
	GameManager.gold_changed.connect(func(_g: int): _refresh_inspector())
	hide_all()

func _build_ui() -> void:
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()

	# Beast-pen background art under the roster grid.
	bg_tex = TextureRect.new()
	bg_tex.name = "RosterBackdrop"
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(UIManagerScript.ROSTER_BG_PATH):
		bg_tex.texture = load(UIManagerScript.ROSTER_BG_PATH) as Texture2D
	add_child(bg_tex)

	backdrop = ColorRect.new()
	backdrop.color = Color(0.02, 0.04, 0.10, 0.55)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_roster()
			backdrop.accept_event()
	)
	add_child(backdrop)

	panel = PanelContainer.new()
	panel.theme = ui_theme
	panel.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(18.0, 14.0))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var init_vp: Vector2 = UIResponsiveScript.viewport_size()
	var init_desired: Vector2 = Vector2(560, 760) if init_vp.x < 620.0 else Vector2(930, 610)
	UIResponsiveScript.fit_panel(panel, init_desired, 14.0)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	# Header
	var header := HBoxContainer.new()
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "Mutant Roster — Select Portrait to Level Up, Feed & Merge"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.add_theme_font_size_override("font_size", 16 if init_vp.x < 620.0 else 20)
	title.add_theme_color_override("font_color", Color("ffd86b"))
	header.add_child(title)

	var close_btn := Button.new()
	UIManagerScript.style_close_button(close_btn, Vector2(40, 40))
	close_btn.tooltip_text = "Close Roster"
	close_btn.pressed.connect(close_roster)
	header.add_child(close_btn)

	# Split: Left/Top = Scrollable Avatar Portrait Grid, Right/Bottom = Selected Mutant Inspector
	var split := BoxContainer.new()
	split.vertical = init_vp.x < 620.0
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	root_vbox.add_child(split)

	var scroll := ScrollContainer.new()
	scroll.name = "AvatarScroll"
	scroll.custom_minimum_size = Vector2(0, 210.0) if split.vertical else Vector2(minf(395.0, panel.size.x * 0.44), 0)
	scroll.size_flags_vertical = Control.SIZE_FILL if split.vertical else Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL if split.vertical else Control.SIZE_FILL
	split.add_child(scroll)

	avatar_grid = GridContainer.new()
	avatar_grid.columns = 3 if (panel.size.x < 760.0 and not split.vertical) or panel.size.x < 420.0 else 4
	avatar_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	avatar_grid.add_theme_constant_override("h_separation", 10)
	avatar_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(avatar_grid)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(right_scroll)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 8)
	right_scroll.add_child(right_col)

	get_viewport().size_changed.connect(func():
		if panel:
			var vp_now: Vector2 = UIResponsiveScript.viewport_size()
			var vert: bool = vp_now.x < 620.0
			var des: Vector2 = Vector2(560, 760) if vert else Vector2(930, 610)
			var fitted: Vector2 = UIResponsiveScript.fit_panel(panel, des, 14.0)
			split.vertical = vert
			title.add_theme_font_size_override("font_size", 15 if vert else 20)
			if vert:
				scroll.custom_minimum_size = Vector2(0, clampf(fitted.y * 0.32, 160.0, 230.0))
				scroll.size_flags_vertical = Control.SIZE_FILL
				scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				avatar_grid.columns = 3 if fitted.x < 420.0 else 4
			else:
				scroll.custom_minimum_size = Vector2(minf(395.0, fitted.x * 0.44), 0)
				scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
				scroll.size_flags_horizontal = Control.SIZE_FILL
				avatar_grid.columns = 3 if fitted.x < 760.0 else 4
	)

	# Inspector Header with Large Cropped Avatar TextureRect + Name/Rarity
	var inspector_top := HBoxContainer.new()
	inspector_top.add_theme_constant_override("separation", 14)
	right_col.add_child(inspector_top)

	var portrait_frame := PanelContainer.new()
	portrait_frame.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(6.0, 6.0))
	inspector_top.add_child(portrait_frame)

	inspector_avatar = TextureRect.new()
	inspector_avatar.custom_minimum_size = Vector2(96, 96)
	inspector_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inspector_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if _black_key_mat:
		inspector_avatar.material = _black_key_mat
	portrait_frame.add_child(inspector_avatar)

	var header_info_col := VBoxContainer.new()
	header_info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_info_col.alignment = BoxContainer.ALIGNMENT_CENTER
	header_info_col.add_theme_constant_override("separation", 4)
	inspector_top.add_child(header_info_col)

	detail_title = Label.new()
	detail_title.add_theme_font_size_override("font_size", 19)
	detail_title.add_theme_color_override("font_color", Color("ffffff"))
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_info_col.add_child(detail_title)

	detail_rarity_lbl = Label.new()
	detail_rarity_lbl.add_theme_font_size_override("font_size", 14)
	detail_rarity_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_info_col.add_child(detail_rarity_lbl)

	detail_stats_lbl = Label.new()
	detail_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_stats_lbl.add_theme_font_size_override("font_size", 14)
	right_col.add_child(detail_stats_lbl)

	var bars_row := HBoxContainer.new()
	bars_row.add_theme_constant_override("separation", 10)
	right_col.add_child(bars_row)

	var hp_col := VBoxContainer.new()
	hp_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_col.add_theme_constant_override("separation", 2)
	bars_row.add_child(hp_col)

	var hp_cap := Label.new()
	hp_cap.text = "MAX VITALITY (HP)"
	hp_cap.add_theme_font_size_override("font_size", 11)
	hp_cap.add_theme_color_override("font_color", Color("7dff9b"))
	hp_col.add_child(hp_cap)

	inspector_hp_bar = UIManagerScript.create_texture_progress_bar(
		UIManagerScript.UI_HP_BAR_BG_PATH,
		UIManagerScript.UI_HP_BAR_FILL_PATH,
		Vector2(0, 14),
		600.0,
		240.0
	)
	hp_col.add_child(inspector_hp_bar)

	var xp_col := VBoxContainer.new()
	xp_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_col.add_theme_constant_override("separation", 2)
	bars_row.add_child(xp_col)

	var xp_cap := Label.new()
	xp_cap.text = "XP / MANA PROGRESS"
	xp_cap.add_theme_font_size_override("font_size", 11)
	xp_cap.add_theme_color_override("font_color", Color("9ef7ff"))
	xp_col.add_child(xp_cap)

	inspector_mana_bar = UIManagerScript.create_texture_progress_bar(
		UIManagerScript.UI_MANA_BAR_BG_PATH,
		UIManagerScript.UI_MANA_BAR_FILL_PATH,
		Vector2(0, 14),
		100.0,
		0.0
	)
	xp_col.add_child(inspector_mana_bar)

	level_up_btn = Button.new()
	level_up_btn.custom_minimum_size = Vector2(0, 40)
	level_up_btn.pressed.connect(_on_level_up_pressed)
	right_col.add_child(level_up_btn)

	codex_detail_btn = Button.new()
	codex_detail_btn.text = "📖 Open Mutant Detail & Lore Codex"
	codex_detail_btn.custom_minimum_size = Vector2(0, 38)
	codex_detail_btn.pressed.connect(_open_selected_mutant_detail)
	right_col.add_child(codex_detail_btn)

	# Feeding Section
	var feed_hdr := Label.new()
	feed_hdr.text = "FEEDING: Consume Excess Mutant for Massive XP"
	feed_hdr.add_theme_color_override("font_color", Color("8ef5a2"))
	feed_hdr.add_theme_font_size_override("font_size", 13)
	right_col.add_child(feed_hdr)

	var feed_row := HBoxContainer.new()
	feed_row.add_theme_constant_override("separation", 8)
	right_col.add_child(feed_row)

	feed_option = OptionButton.new()
	feed_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed_row.add_child(feed_option)

	feed_btn = Button.new()
	feed_btn.text = "Feed (+XP)"
	feed_btn.pressed.connect(_on_feed_pressed)
	feed_row.add_child(feed_btn)

	# Sacrifice / Merge Section (3 Identical Tier 1 -> 1 Random Tier 2)
	var merge_hdr := Label.new()
	merge_hdr.text = "SACRIFICE MERGE: 3 Identical Tier 1 -> 1 Random Tier 2"
	merge_hdr.add_theme_color_override("font_color", Color("d59cff"))
	merge_hdr.add_theme_font_size_override("font_size", 13)
	right_col.add_child(merge_hdr)

	var merge_row := HBoxContainer.new()
	merge_row.add_theme_constant_override("separation", 8)
	right_col.add_child(merge_row)

	merge_option = OptionButton.new()
	merge_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	merge_row.add_child(merge_option)

	merge_btn = Button.new()
	merge_btn.text = "Merge 3 -> T2"
	merge_btn.pressed.connect(_on_merge_pressed)
	merge_row.add_child(merge_btn)

	feedback_label = Label.new()
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_label.add_theme_color_override("font_color", Color("ffd86b"))
	feedback_label.add_theme_font_size_override("font_size", 13)
	right_col.add_child(feedback_label)

func _get_cropped_mutant_avatar(mutant_data: Dictionary) -> AtlasTexture:
	var m_name: String = str(mutant_data.get("name", "Magma Golem"))
	var m_id: String = str(mutant_data.get("id", ""))
	var m_prefix: String = CharacterStats.resolve_sheet_prefix(
		m_name,
		m_id,
		str(mutant_data.get("sheet_prefix", ""))
	)
	if _avatar_cache.has(m_prefix):
		return _avatar_cache[m_prefix] as AtlasTexture

	var path: String = "%s/%s_Idle.png" % [MUTANT_SHEETS_DIR, m_prefix]
	var sheet_tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if not sheet_tex and ResourceLoader.exists("%s/MagmaGolem_Idle.png" % MUTANT_SHEETS_DIR):
		sheet_tex = load("%s/MagmaGolem_Idle.png" % MUTANT_SHEETS_DIR) as Texture2D
	if not sheet_tex:
		return null

	# Crop the top-left frame (Column 0, Row 0) of the 4x2 HD sprite sheet (512x512 cell)
	var frame_w: float = float(sheet_tex.get_width()) / 4.0
	var frame_h: float = float(sheet_tex.get_height()) / 2.0
	var crop_region := Rect2(
		frame_w * 0.14,
		frame_h * 0.06,
		frame_w * 0.72,
		frame_h * 0.62
	)

	var atlas := AtlasTexture.new()
	atlas.atlas = sheet_tex
	atlas.region = crop_region
	_avatar_cache[m_prefix] = atlas
	return atlas

func open_roster() -> void:
	if AudioManager:
		AudioManager.play_button_click()
	feedback_label.text = ""
	selected_inv_index = clampi(selected_inv_index, 0, maxi(0, GameManager.owned_mutants.size() - 1))
	_rebuild_roster_list()
	bg_tex.show()
	backdrop.show()
	panel.show()

func close_roster() -> void:
	if AudioManager and panel.visible:
		AudioManager.play_button_click()
	hide_all()

func hide_all() -> void:
	panel.hide()
	backdrop.hide()
	if bg_tex != null and is_instance_valid(bg_tex):
		bg_tex.hide()

func _on_inventory_changed() -> void:
	if panel.visible:
		selected_inv_index = clampi(selected_inv_index, 0, maxi(0, GameManager.owned_mutants.size() - 1))
		_rebuild_roster_list()

func _rebuild_roster_list() -> void:
	for child in avatar_grid.get_children():
		child.queue_free()

	var all_mutants: Array[Dictionary] = GameManager.get_all_owned_mutant_dicts()
	for i in range(all_mutants.size()):
		var m: Dictionary = all_mutants[i]
		var rarity: String = str(m.get("rarity", "Common"))
		var r_col: Color = RARITY_COLORS.get(rarity, Color.WHITE)
		var is_selected: bool = (i == selected_inv_index)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(84, 98)
		card.tooltip_text = "%s (Lv.%d %s %s)" % [
			str(m.get("name", "Mutant")),
			int(m.get("level", 1)),
			rarity,
			str(m.get("element", "Pyro"))
		]
		var card_tint: Color = Color(1.16, 1.10, 0.96, 1.0) if is_selected else Color(0.80, 0.84, 0.94, 0.94)
		var card_sb: StyleBox = UIManagerScript.create_card_stylebox(card_tint)
		card.add_theme_stylebox_override("panel", card_sb if card_sb else UIManagerScript.create_panel_stylebox(6.0, 6.0, card_tint))

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 2)
		card.add_child(vbox)

		# TextureRect Avatar cropped via AtlasTexture.region (top-left frame head/chest)
		var avatar_rect := TextureRect.new()
		avatar_rect.custom_minimum_size = Vector2(72, 70)
		avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		avatar_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _black_key_mat:
			avatar_rect.material = _black_key_mat
		avatar_rect.texture = _get_cropped_mutant_avatar(m)
		vbox.add_child(avatar_rect)

		if is_selected:
			card.self_modulate = r_col.lerp(Color.WHITE, 0.55)

		var badge_lbl := Label.new()
		badge_lbl.text = "Lv.%d %s" % [int(m.get("level", 1)), ("T2" if int(m.get("tier", 1)) > 1 else "")]
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 11)
		badge_lbl.add_theme_color_override("font_color", Color("ffd86b") if is_selected else r_col.lightened(0.2))
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(badge_lbl)

		var idx_capture: int = i
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if AudioManager:
					AudioManager.play_button_click()
				var already_selected: bool = (selected_inv_index == idx_capture)
				selected_inv_index = idx_capture
				_rebuild_roster_list()
				# First click selects mutant for Level Up / Feed / Merge; double-click or clicking already-selected opens Lore Codex!
				if (already_selected or ev.double_click) and mutant_detail_modal:
					_open_selected_mutant_detail()
				card.accept_event()
		)
		avatar_grid.add_child(card)

	_refresh_inspector()

func _refresh_inspector() -> void:
	if GameManager.owned_mutants.is_empty():
		detail_title.text = "No Mutants Owned"
		if inspector_avatar:
			inspector_avatar.texture = null
		return

	selected_inv_index = clampi(selected_inv_index, 0, GameManager.owned_mutants.size() - 1)
	var m: Dictionary = GameManager.owned_mutants[selected_inv_index]
	var rarity: String = str(m.get("rarity", "Common"))
	var lvl: int = int(m.get("level", 1))
	var xp: int = int(m.get("xp", 0))
	var xp_next: int = 100 * lvl

	if inspector_avatar:
		inspector_avatar.texture = _get_cropped_mutant_avatar(m)

	detail_title.text = "%s  (Lv.%d / 50)" % [str(m.get("name", "Mutant")), lvl]
	detail_rarity_lbl.text = "%s  |  Tier %d  |  %s  |  Trait: %s" % [
		rarity,
		int(m.get("tier", 1)),
		str(m.get("element", "Pyro")),
		str(m.get("trait", "Stoic"))
	]
	detail_rarity_lbl.add_theme_color_override("font_color", RARITY_COLORS.get(rarity, Color.WHITE))

	var r_mult: float = CharacterStats.get_rarity_stat_multiplier(rarity)
	var cur_hp: int = int(m.get("hp", 200))
	detail_stats_lbl.text = "Base HP: %d  |  ATK: %d  |  DEF: %d  |  SPD: %d\nRarity Combat Multiplier: %.2fx  |  XP: %d / %d" % [
		cur_hp,
		int(m.get("attack", 30)),
		int(m.get("defense", 10)),
		int(m.get("speed", 50)),
		r_mult,
		xp,
		xp_next
	]
	if inspector_hp_bar:
		inspector_hp_bar.max_value = maxf(float(cur_hp), 900.0)
		inspector_hp_bar.value = float(cur_hp)
	if inspector_mana_bar:
		inspector_mana_bar.max_value = maxf(1.0, float(xp_next))
		inspector_mana_bar.value = float(xp)

	if lvl >= GameManager.MAX_MUTANT_LEVEL:
		level_up_btn.text = "MAX LEVEL (50)"
		level_up_btn.disabled = true
	else:
		var cost: int = GameManager.get_level_up_gold_cost(lvl)
		level_up_btn.text = "Level Up to Lv.%d (%d Gold -> +16 HP, +4 ATK, +2 SPD)" % [lvl + 1, cost]
		level_up_btn.disabled = GameManager.current_gold < cost

	# Populate Feed dropdown
	feed_option.clear()
	_fodder_indices.clear()
	for i in range(GameManager.owned_mutants.size()):
		if i == selected_inv_index:
			continue
		var fm: Dictionary = GameManager.owned_mutants[i]
		feed_option.add_item("%s [Lv.%d %s]" % [
			str(fm.get("name", "Mutant")),
			int(fm.get("level", 1)),
			str(fm.get("rarity", "Common"))
		])
		_fodder_indices.append(i)

	var can_feed: bool = not _fodder_indices.is_empty() and GameManager.owned_mutants.size() > 3 and lvl < GameManager.MAX_MUTANT_LEVEL
	feed_option.disabled = not can_feed
	feed_btn.disabled = not can_feed
	if GameManager.owned_mutants.size() <= 3:
		feed_option.clear()
		feed_option.add_item("Keep min 3 mutants for Arena Squad")

	# Populate Sacrifice Merge dropdown
	merge_option.clear()
	_triplet_keys.clear()
	var triplets: Dictionary = GameManager.find_mergeable_triplets()
	for k in triplets.keys():
		var cnt: int = (triplets[k] as Array).size()
		merge_option.add_item("3x %s (Owned: %d)" % [str(k), cnt])
		_triplet_keys.append(str(k))

	if _triplet_keys.is_empty():
		merge_option.add_item("No 3x identical Tier 1 mutants ready")
		merge_option.disabled = true
		merge_btn.disabled = true
	else:
		merge_option.disabled = false
		merge_btn.disabled = false

func _on_level_up_pressed() -> void:
	if GameManager.level_up_mutant_with_gold(selected_inv_index):
		var m: Dictionary = GameManager.owned_mutants[selected_inv_index]
		feedback_label.text = "Leveled up %s to Level %d!" % [str(m.get("name", "")), int(m.get("level", 1))]

func _on_mutant_leveled_up_vfx(_mutant_or_uid: Variant, _new_level: int) -> void:
	if panel and panel.visible and inspector_avatar:
		var vfx_pos: Vector2 = inspector_avatar.global_position + inspector_avatar.size * 0.5
		LevelUpVFXScript.spawn_ui_burst(panel, vfx_pos)

func _open_selected_mutant_detail() -> void:
	if GameManager.owned_mutants.is_empty() or not mutant_detail_modal:
		return
	var idx: int = clampi(selected_inv_index, 0, GameManager.owned_mutants.size() - 1)
	mutant_detail_modal.show_mutant_detail(GameManager.owned_mutants[idx])

func _on_feed_pressed() -> void:
	var sel: int = feed_option.selected
	if sel < 0 or sel >= _fodder_indices.size():
		return
	var fodder_idx: int = _fodder_indices[sel]
	var fodder_name: String = str(GameManager.owned_mutants[fodder_idx].get("name", "Mutant"))
	var target_uid: String = str(GameManager.owned_mutants[selected_inv_index].get("uid", ""))
	var gained: int = GameManager.feed_mutant(selected_inv_index, fodder_idx)

	for i in range(GameManager.owned_mutants.size()):
		if str(GameManager.owned_mutants[i].get("uid", "")) == target_uid:
			selected_inv_index = i
			break

	feedback_label.text = "Fed %s! Gained +%d Level(s)!" % [fodder_name, gained]
	_rebuild_roster_list()

func _on_merge_pressed() -> void:
	var sel: int = merge_option.selected
	if sel < 0 or sel >= _triplet_keys.size():
		return
	var key: String = _triplet_keys[sel]
	var created: Dictionary = GameManager.sacrifice_merge_three_identical(key)
	if not created.is_empty():
		selected_inv_index = GameManager.owned_mutants.size() - 1
		feedback_label.text = "MERGED 3x %s -> Tier 2 [%s] %s!" % [
			key,
			str(created.get("rarity", "Rare")),
			str(created.get("name", "Hybrid"))
		]
		_rebuild_roster_list()

func _unhandled_input(event: InputEvent) -> void:
	if panel and panel.visible and event.is_action_pressed("ui_cancel"):
		close_roster()
		get_viewport().set_input_as_handled()
