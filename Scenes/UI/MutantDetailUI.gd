extends CanvasLayer
class_name MutantDetailUI

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"
const MUTANT_SHEETS_DIR: String = "res://Assets/Mutants/Sheets"
const LevelUpVFXScript = preload("res://Scripts/Managers/LevelUpVFX.gd")

var root_control: Control
var anim_sprite: AnimatedSprite2D
var name_label: Label
var stats_label: Label
var detail_hp_bar: TextureProgressBar
var detail_mana_bar: TextureProgressBar
var traits_label: Label
var lore_label: Label
var level_up_btn: Button
var _current_mutant_uid: String = ""
var _black_key_mat: ShaderMaterial

func _ready() -> void:
	layer = 48
	if ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
		var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
		if shd:
			_black_key_mat = ShaderMaterial.new()
			_black_key_mat.shader = shd
	_build_ui()
	hide_detail()

func _build_ui() -> void:
	if root_control:
		return

	root_control = Control.new()
	root_control.name = "RootControl"
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	root_control.theme = UIManagerScript.create_mobile_theme()
	add_child(root_control)

	# Cosmic crystal cathedral behind the card, so the codex does not read as a
	# plain rectangle floating on a flat colour.
	var backdrop_tex: TextureRect = TextureRect.new()
	backdrop_tex.name = "CodexBackdrop"
	backdrop_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(UIManagerScript.CODEX_BG_PATH):
		backdrop_tex.texture = load(UIManagerScript.CODEX_BG_PATH) as Texture2D
	root_control.add_child(backdrop_tex)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.02, 0.03, 0.09, 0.55)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	dimmer.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			hide_detail()
			dimmer.accept_event()
	)
	root_control.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 440)
	panel.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(20.0, 16.0))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)

	# Fits inside any viewport (a 4:3 tablet is only 1024x768 logical pixels).
	UIResponsiveScript.fit_panel(panel, Vector2(760, 440), 20.0)

	# Narrow screens stack the portrait above the stats instead of squeezing
	# both columns until the lore text wraps to one word per line.
	var stacked: bool = not UIResponsiveScript.is_wide()
	# Built with an if/else, not a ternary: both branches instantiate unrelated
	# classes, which the compiler reports as INCOMPATIBLE_TERNARY.
	var hbox: BoxContainer
	if stacked:
		hbox = VBoxContainer.new()
	else:
		hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12 if stacked else 24)
	panel.add_child(hbox)

	# Left Column: AnimatedSprite2D Portrait Box
	var portrait_box := PanelContainer.new()
	portrait_box.custom_minimum_size = Vector2(240, 320) if not stacked else Vector2(0, 190)
	var card_sb: StyleBox = UIManagerScript.create_card_stylebox()
	if card_sb:
		portrait_box.add_theme_stylebox_override("panel", card_sb)
	else:
		portrait_box.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(10.0, 10.0))
	hbox.add_child(portrait_box)

	var stage_ctrl := Control.new()
	stage_ctrl.custom_minimum_size = Vector2(220, 300) if not stacked else Vector2(220, 180)
	portrait_box.add_child(stage_ctrl)

	anim_sprite = AnimatedSprite2D.new()
	anim_sprite.name = "AnimatedPortrait"
	anim_sprite.position = Vector2(115, 160) if not stacked else Vector2(115, 105)
	stage_ctrl.add_child(anim_sprite)

	# Right Column: VBox with Header + UI_CloseX, Stats, HP/Mana Bars, Traits, Lore & Action Buttons
	var right_vbox := VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 8)
	hbox.add_child(right_vbox)

	var top_hdr := HBoxContainer.new()
	top_hdr.add_theme_constant_override("separation", 10)
	right_vbox.add_child(top_hdr)

	name_label = Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", Color("ffd86b"))
	top_hdr.add_child(name_label)

	var top_close_x := Button.new()
	UIManagerScript.style_close_button(top_close_x, Vector2(40, 40))
	top_close_x.tooltip_text = "Close Codex"
	top_close_x.pressed.connect(hide_detail)
	top_hdr.add_child(top_close_x)

	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 15)
	stats_label.add_theme_color_override("font_color", Color("9ef7ff"))
	right_vbox.add_child(stats_label)

	var gauges_row := HBoxContainer.new()
	gauges_row.add_theme_constant_override("separation", 12)
	right_vbox.add_child(gauges_row)

	var hp_col := VBoxContainer.new()
	hp_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_col.add_theme_constant_override("separation", 2)
	gauges_row.add_child(hp_col)

	var hp_lbl := Label.new()
	hp_lbl.text = "HEALTH CAPACITY"
	hp_lbl.add_theme_font_size_override("font_size", 11)
	hp_lbl.add_theme_color_override("font_color", Color("7dff9b"))
	hp_col.add_child(hp_lbl)

	detail_hp_bar = UIManagerScript.create_texture_progress_bar(
		UIManagerScript.UI_HP_BAR_BG_PATH,
		UIManagerScript.UI_HP_BAR_FILL_PATH,
		Vector2(0, 14),
		800.0,
		240.0
	)
	hp_col.add_child(detail_hp_bar)

	var mana_col := VBoxContainer.new()
	mana_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mana_col.add_theme_constant_override("separation", 2)
	gauges_row.add_child(mana_col)

	var mana_lbl := Label.new()
	mana_lbl.text = "SPECIAL MANA POOL (100)"
	mana_lbl.add_theme_font_size_override("font_size", 11)
	mana_lbl.add_theme_color_override("font_color", Color("9ef7ff"))
	mana_col.add_child(mana_lbl)

	detail_mana_bar = UIManagerScript.create_texture_progress_bar(
		UIManagerScript.UI_MANA_BAR_BG_PATH,
		UIManagerScript.UI_MANA_BAR_FILL_PATH,
		Vector2(0, 14),
		100.0,
		100.0
	)
	mana_col.add_child(detail_mana_bar)

	traits_label = Label.new()
	traits_label.add_theme_font_size_override("font_size", 15)
	traits_label.add_theme_color_override("font_color", Color("7dff9b"))
	traits_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(traits_label)

	var lore_hdr := Label.new()
	lore_hdr.text = "ARCHIVAL CODEX LORE"
	lore_hdr.add_theme_font_size_override("font_size", 13)
	lore_hdr.add_theme_color_override("font_color", Color("ffd257"))
	right_vbox.add_child(lore_hdr)

	lore_label = Label.new()
	lore_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lore_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore_label.add_theme_font_size_override("font_size", 14)
	right_vbox.add_child(lore_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 12)
	right_vbox.add_child(btn_row)

	level_up_btn = Button.new()
	level_up_btn.text = "⬆ Level Up Mutant"
	level_up_btn.custom_minimum_size = Vector2(210, 46)
	level_up_btn.pressed.connect(_on_detail_level_up_pressed)
	btn_row.add_child(level_up_btn)

	var close_btn := Button.new()
	UIManagerScript.style_close_button(close_btn, Vector2(180, 46), "Close Codex")
	close_btn.pressed.connect(hide_detail)
	btn_row.add_child(close_btn)

func show_mutant_detail(mutant_dict: Dictionary) -> void:
	_build_ui()
	_current_mutant_uid = str(mutant_dict.get("uid", ""))
	var m_name: String = str(mutant_dict.get("name", "Unknown Mutant"))
	var m_rarity: String = str(mutant_dict.get("rarity", "Common"))
	var m_lvl: int = int(mutant_dict.get("level", 1))
	var m_tier: int = int(mutant_dict.get("tier", 1))
	var m_elem: String = str(mutant_dict.get("element", "Pyro"))
	var m_fam: String = str(mutant_dict.get("family", "Pyroclast"))
	var m_trait: String = str(mutant_dict.get("trait", "Stoic"))

	var cur_hp: int = int(mutant_dict.get("hp", 200))
	name_label.text = "%s  [Lv.%d • %s]" % [m_name, m_lvl, m_rarity]
	stats_label.text = "Tier %d %s (%s Element)\nHP: %d   |   ATK: %d   |   DEF: %d   |   SPD: %d" % [
		m_tier, m_fam, m_elem,
		cur_hp,
		int(mutant_dict.get("attack", 30)),
		int(mutant_dict.get("defense", 10)),
		int(mutant_dict.get("speed", 50))
	]
	if detail_hp_bar:
		detail_hp_bar.max_value = maxf(float(cur_hp), 900.0)
		detail_hp_bar.value = float(cur_hp)
	if detail_mana_bar:
		detail_mana_bar.max_value = 100.0
		detail_mana_bar.value = 100.0

	var traits_db: Dictionary = GameManager.game_data.get("traits", {}) if GameManager else {}
	var t_desc: String = str((traits_db.get(m_trait, {}) as Dictionary).get("desc", "Combat Specialist"))
	traits_label.text = "Combat Trait: %s (%s)" % [m_trait, t_desc]
	lore_label.text = GameManager.get_mutant_lore(mutant_dict) if GameManager else ""

	if level_up_btn and GameManager:
		if m_lvl >= GameManager.MAX_MUTANT_LEVEL:
			level_up_btn.text = "MAX LEVEL (50)"
			level_up_btn.disabled = true
		else:
			var cost: int = GameManager.get_mutant_level_up_gold_cost(m_lvl)
			level_up_btn.text = "⬆ Level Up (%d Gold)" % cost
			level_up_btn.disabled = GameManager.current_gold < cost or _current_mutant_uid.is_empty()

	_bind_animated_portrait(mutant_dict)
	root_control.visible = true

func _on_detail_level_up_pressed() -> void:
	if _current_mutant_uid.is_empty() or not GameManager:
		return
	for i in range(GameManager.owned_mutants.size()):
		if str(GameManager.owned_mutants[i].get("uid", "")) == _current_mutant_uid:
			if GameManager.level_up_mutant_with_gold(i):
				if anim_sprite:
					LevelUpVFXScript.spawn_ui_burst(root_control, anim_sprite.global_position)
				show_mutant_detail(GameManager.owned_mutants[i])
			break

func _bind_animated_portrait(mutant_dict: Dictionary) -> void:
	if not anim_sprite:
		return
	var prefix: String = CharacterStats.resolve_sheet_prefix(
		str(mutant_dict.get("name", "")),
		str(mutant_dict.get("id", "")),
		str(mutant_dict.get("sheet_prefix", ""))
	)
	var path: String = "%s/%s_Idle.png" % [MUTANT_SHEETS_DIR, prefix]
	var sheet: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if not sheet and ResourceLoader.exists("%s/MagmaGolem_Idle.png" % MUTANT_SHEETS_DIR):
		sheet = load("%s/MagmaGolem_Idle.png" % MUTANT_SHEETS_DIR) as Texture2D
	if not sheet:
		return


	var sf := SpriteFrames.new()
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", 10.0)

	# 4x2 HD Grid (4 columns x 2 rows = 8 frames of 512x512)
	var fw: float = float(sheet.get_width()) / 4.0
	var fh: float = float(sheet.get_height()) / 2.0
	for row in range(2):
		for col in range(4):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(float(col) * fw, float(row) * fh, fw, fh)
			sf.add_frame("idle", atlas)

	anim_sprite.sprite_frames = sf
	# 210px in the tall two-column layout, ~120px when stacked on a phone.
	var target_px: float = 210.0
	if root_control:
		target_px = 120.0 if root_control.size.x < 900.0 else 210.0
	var s: float = target_px / maxf(1.0, fh)
	anim_sprite.scale = Vector2(s, s)
	anim_sprite.play("idle")

func hide_detail() -> void:
	if root_control:
		root_control.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if root_control and root_control.visible and event.is_action_pressed("ui_cancel"):
		hide_detail()
		get_viewport().set_input_as_handled()
