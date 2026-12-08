extends CanvasLayer
class_name MutantDetailUI

const UIManagerScript = preload("res://UIManager.gd")
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"
const MUTANT_SHEETS_DIR: String = "res://Assets/Mutants/Sheets"
const LevelUpVFXScript = preload("res://Scripts/Managers/LevelUpVFX.gd")

var root_control: Control
var anim_sprite: AnimatedSprite2D
var name_label: Label
var stats_label: Label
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

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.02, 0.03, 0.09, 0.78)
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
	panel.custom_minimum_size = Vector2(760, 420)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	panel.add_child(hbox)

	# Left Column: AnimatedSprite2D Portrait Box
	var portrait_box := PanelContainer.new()
	portrait_box.custom_minimum_size = Vector2(240, 320)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.04, 0.08, 0.16, 0.94)
	p_sb.border_color = Color("ffd86b")
	p_sb.set_border_width_all(2)
	p_sb.set_corner_radius_all(12)
	portrait_box.add_theme_stylebox_override("panel", p_sb)
	hbox.add_child(portrait_box)

	var stage_ctrl := Control.new()
	stage_ctrl.custom_minimum_size = Vector2(220, 300)
	portrait_box.add_child(stage_ctrl)

	anim_sprite = AnimatedSprite2D.new()
	anim_sprite.name = "AnimatedPortrait"
	anim_sprite.position = Vector2(115, 160)
	if _black_key_mat:
		anim_sprite.material = _black_key_mat
	stage_ctrl.add_child(anim_sprite)

	# Right Column: VBox with Name, Stats, Traits, Lore & Close Button
	var right_vbox := VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 10)
	hbox.add_child(right_vbox)

	name_label = Label.new()
	name_label.add_theme_font_size_override("font_size", 26)
	name_label.add_theme_color_override("font_color", Color("ffd86b"))
	right_vbox.add_child(name_label)

	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 15)
	stats_label.add_theme_color_override("font_color", Color("9ef7ff"))
	right_vbox.add_child(stats_label)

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
	close_btn.text = "Close Codex"
	close_btn.custom_minimum_size = Vector2(180, 46)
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

	name_label.text = "%s  [Lv.%d • %s]" % [m_name, m_lvl, m_rarity]
	stats_label.text = "Tier %d %s (%s Element)\nHP: %d   |   ATK: %d   |   DEF: %d   |   SPD: %d" % [
		m_tier, m_fam, m_elem,
		int(mutant_dict.get("hp", 200)),
		int(mutant_dict.get("attack", 30)),
		int(mutant_dict.get("defense", 10)),
		int(mutant_dict.get("speed", 50))
	]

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

	if _black_key_mat:
		anim_sprite.material = _black_key_mat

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
	var s: float = 210.0 / maxf(1.0, fh)
	anim_sprite.scale = Vector2(s, s)
	anim_sprite.play("idle")

func hide_detail() -> void:
	if root_control:
		root_control.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if root_control and root_control.visible and event.is_action_pressed("ui_cancel"):
		hide_detail()
		get_viewport().set_input_as_handled()
