extends CanvasLayer
class_name RosterUI

const UIManagerScript = preload("res://UIManager.gd")
const CollectionArt = preload("res://Scripts/UI/CollectionSkin.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const LevelUpVFXScript = preload("res://Scripts/Managers/LevelUpVFX.gd")
const MUTANT_DETAIL_SCENE_PATH: String = "res://Scenes/UI/MutantDetailUI.tscn"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"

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
var dna_btn: Button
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
	bg_tex = CollectionArt.image(UIManagerScript.ROSTER_BG_PATH)
	bg_tex.name = "RosterBackdrop"
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg_tex)
	backdrop = ColorRect.new()
	backdrop.color = Color(0.02, 0.04, 0.10, 0.68)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_roster()
			backdrop.accept_event()
	)
	add_child(backdrop)
	panel = PanelContainer.new()
	panel.theme = UIManagerScript.create_mobile_theme()
	panel.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(24, 22))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	panel.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title: Label = CollectionArt.label("MUTANT COLLECTION", 28, Color("ffda84"), true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	header.add_child(title)
	var close := Button.new()
	UIManagerScript.style_close_button(close, Vector2(44, 44))
	close.pressed.connect(close_roster)
	header.add_child(close)
	var split := BoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 24)
	root.add_child(split)
	var scroll := ScrollContainer.new()
	scroll.name = "AvatarScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)
	avatar_grid = GridContainer.new()
	avatar_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	avatar_grid.add_theme_constant_override("h_separation", 10)
	avatar_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(avatar_grid)
	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(right_scroll)
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 12)
	right_scroll.add_child(right_col)
	var portrait_center := CenterContainer.new()
	right_col.add_child(portrait_center)
	var portrait_frame := PanelContainer.new()
	portrait_frame.add_theme_stylebox_override("panel", CollectionArt.slate(12))
	portrait_center.add_child(portrait_frame)
	inspector_avatar = TextureRect.new()
	inspector_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inspector_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	inspector_avatar.material = _black_key_mat
	portrait_frame.add_child(inspector_avatar)
	detail_title = CollectionArt.label("", 26, Color("ffda84"), true)
	detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_col.add_child(detail_title)
	detail_rarity_lbl = CollectionArt.label("", 16)
	detail_rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_rarity_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_col.add_child(detail_rarity_lbl)
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", CollectionArt.slate(14))
	right_col.add_child(stats_panel)
	var stats_body := VBoxContainer.new()
	stats_body.add_theme_constant_override("separation", 10)
	stats_panel.add_child(stats_body)
	detail_stats_lbl = CollectionArt.label("", 16)
	detail_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_body.add_child(detail_stats_lbl)
	var gauges := HBoxContainer.new()
	gauges.add_theme_constant_override("separation", 12)
	stats_body.add_child(gauges)
	for caption in ["BASE HEALTH", "EXPERIENCE"]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gauges.add_child(col)
		col.add_child(CollectionArt.label(caption, 12, Color("adc8da"), true))
		var hp: bool = caption == "BASE HEALTH"
		var bar: TextureProgressBar = UIManagerScript.create_texture_progress_bar(
			UIManagerScript.UI_HP_BAR_BG_PATH if hp else UIManagerScript.UI_MANA_BAR_BG_PATH,
			UIManagerScript.UI_HP_BAR_FILL_PATH if hp else UIManagerScript.UI_MANA_BAR_FILL_PATH,
			Vector2(0, 20), 100, 0)
		col.add_child(bar)
		if hp:
			inspector_hp_bar = bar
		else:
			inspector_mana_bar = bar
	dna_btn = CollectionArt.button("ADD DNA")
	dna_btn.pressed.connect(_open_selected_dna)
	right_col.add_child(dna_btn)
	level_up_btn = CollectionArt.button("LEVEL UP", true)
	level_up_btn.pressed.connect(_on_level_up_pressed)
	right_col.add_child(level_up_btn)
	codex_detail_btn = CollectionArt.button("OPEN CODEX")
	codex_detail_btn.pressed.connect(_open_selected_mutant_detail)
	right_col.add_child(codex_detail_btn)
	var feed_panel: VBoxContainer = _action_section("FEED · CONSUME ONE MUTANT FOR XP", right_col)
	feed_option = OptionButton.new()
	feed_option.fit_to_longest_item = false
	feed_option.clip_text = true
	feed_option.custom_minimum_size.y = 44
	feed_panel.add_child(feed_option)
	feed_btn = CollectionArt.button("FEED SELECTED FODDER")
	feed_btn.pressed.connect(_on_feed_pressed)
	feed_panel.add_child(feed_btn)
	var merge_panel: VBoxContainer = _action_section("MERGE · THREE IDENTICAL TIER 1", right_col)
	merge_option = OptionButton.new()
	merge_option.fit_to_longest_item = false
	merge_option.clip_text = true
	merge_option.custom_minimum_size.y = 44
	merge_panel.add_child(merge_option)
	merge_btn = CollectionArt.button("MERGE THREE → TIER 2")
	merge_btn.pressed.connect(_on_merge_pressed)
	merge_panel.add_child(merge_btn)
	feedback_label = CollectionArt.label("", 15, Color("ffda84"))
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_col.add_child(feedback_label)
	var relayout: Callable = func() -> void:
		var vp: Vector2 = UIResponsiveScript.viewport_size()
		var stacked: bool = vp.x < 900
		var fitted: Vector2 = UIResponsiveScript.fit_panel(panel, Vector2(minf(1320, vp.x * 0.92), minf(880, vp.y * 0.92)), 12)
		split.vertical = stacked
		split.add_theme_constant_override("separation", 14 if stacked else 24)
		title.add_theme_font_size_override("font_size", 20 if stacked else 28)
		var grid_width: float = fitted.x - 66 if stacked else fitted.x * 0.47
		scroll.custom_minimum_size = Vector2(0, clampf(fitted.y * 0.30, 100, 250)) if stacked else Vector2(grid_width, 0)
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL if stacked else Control.SIZE_FILL
		scroll.size_flags_vertical = Control.SIZE_FILL if stacked else Control.SIZE_EXPAND_FILL
		avatar_grid.columns = maxi(1, mini(5, int((grid_width + 10) / 106)))
		inspector_avatar.custom_minimum_size = Vector2(180, 190) if stacked else Vector2(240, 270)
	relayout.call()
	get_viewport().size_changed.connect(relayout)

func _action_section(title: String, parent: VBoxContainer) -> VBoxContainer:
	var section := PanelContainer.new()
	section.add_theme_stylebox_override("panel", CollectionArt.slate(14))
	parent.add_child(section)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	section.add_child(body)
	var heading: Label = CollectionArt.label(title, 14, Color("b9d7e5"), true)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(heading)
	return body

func _get_cropped_mutant_avatar(mutant_data: Dictionary) -> AtlasTexture:
	var key: String = str(MutantVisuals.for_data(mutant_data)["prefix"])
	if not _avatar_cache.has(key):
		_avatar_cache[key] = MutantVisuals.portrait(key)
	return _avatar_cache[key] as AtlasTexture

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
	var dna_menu := get_node_or_null("MutantDnaMenu")
	if dna_menu:
		dna_menu.queue_free()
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
		card.custom_minimum_size = Vector2(96, 136)
		card.tooltip_text = "%s (Lv.%d %s %s)" % [str(m.get("name", "Mutant")), int(m.get("level", 1)), rarity, str(m.get("element", "Pyro"))]
		var selection := StyleBoxFlat.new()
		selection.bg_color = Color("19243d")
		selection.border_color = Color("8cffff") if is_selected else Color("111827")
		selection.set_border_width_all(3 if is_selected else 1)
		selection.set_content_margin_all(4)
		card.add_theme_stylebox_override("panel", selection)
		var canvas := Control.new()
		canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(canvas)
		var avatar_rect := TextureRect.new()
		avatar_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		avatar_rect.offset_left = 12
		avatar_rect.offset_right = -12
		avatar_rect.offset_top = 14
		avatar_rect.offset_bottom = -28
		avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		avatar_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar_rect.material = _black_key_mat
		avatar_rect.texture = _get_cropped_mutant_avatar(m)
		canvas.add_child(avatar_rect)
		var rim := TextureRect.new()
		rim.texture = CollectionArt.frame(rarity)
		rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rim.stretch_mode = TextureRect.STRETCH_SCALE
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(rim)
		var badge_lbl: Label = CollectionArt.label("Lv.%d%s" % [int(m.get("level", 1)), " · T2" if int(m.get("tier", 1)) > 1 else ""], 12, r_col.lightened(0.4), true)
		badge_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		badge_lbl.offset_top = -28
		badge_lbl.offset_bottom = -5
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_color_override("font_outline_color", Color("09101e"))
		badge_lbl.add_theme_constant_override("outline_size", 4)
		canvas.add_child(badge_lbl)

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
		dna_btn.hide()
		detail_title.text = "No Mutants Owned"
		if inspector_avatar:
			inspector_avatar.texture = null
		return

	selected_inv_index = clampi(selected_inv_index, 0, GameManager.owned_mutants.size() - 1)
	var m: Dictionary = GameManager.owned_mutants[selected_inv_index]
	var rarity: String = str(m.get("rarity", "Common"))
	var dna: int = preload("res://Scripts/UI/BreederRosterRules.gd").dna(m)
	var busy: Dictionary = GameManager.get_breeder_busy_uids()
	var uid: String = str(m.get("uid", ""))
	dna_btn.visible = dna >= 0 and dna < 100
	dna_btn.disabled = uid.is_empty() or not busy.get("ok", false) or uid in busy.get("uids", [])
	dna_btn.text = "ADD DNA · %d%%" % dna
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
		level_up_btn.text = "LEVEL UP · Lv.%d · %d Gold\n+16 HP · +4 ATK · +2 SPD" % [lvl + 1, cost]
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
		var uid: String = str(_mutant_or_uid.get("uid", "")) if _mutant_or_uid is Dictionary else str(_mutant_or_uid)
		if not uid.is_empty() and selected_inv_index >= 0 and selected_inv_index < GameManager.owned_mutants.size():
			var selected: Variant = GameManager.owned_mutants[selected_inv_index]
			if selected is Dictionary and str(selected.get("uid", "")) == uid:
				preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(inspector_avatar, "progression", 0)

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
		if has_node("MutantDnaMenu"):
			return
		close_roster()
		get_viewport().set_input_as_handled()

func _open_selected_dna() -> void:
	if GameManager.owned_mutants.is_empty() or has_node("MutantDnaMenu"):
		return
	var index: int = clampi(selected_inv_index, 0, GameManager.owned_mutants.size() - 1)
	var uid: String = str(GameManager.owned_mutants[index].get("uid", ""))
	if uid.is_empty():
		return
	var menu := Control.new()
	menu.name = "MutantDnaMenu"
	menu.set_script(load("res://Scripts/UI/MutantDnaMenu.gd"))
	add_child(menu)
	menu.call("select_mutant", uid)
