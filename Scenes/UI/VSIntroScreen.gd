extends CanvasLayer
class_name VSIntroScreen

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"
const MUTANT_SHEETS_DIR: String = "res://Assets/Mutants/Sheets"

var root_control: Control
var player_row: HBoxContainer
var enemy_row: HBoxContainer
var vs_label: Label
var subtitle_label: Label
var _black_key_mat: ShaderMaterial

func _ready() -> void:
	layer = 40
	if ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
		var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
		if shd:
			_black_key_mat = ShaderMaterial.new()
			_black_key_mat.shader = shd
	_build_layout()

func _build_layout() -> void:
	if root_control:
		return

	root_control = Control.new()
	root_control.name = "RootControl"
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	root_control.theme = UIManagerScript.create_mobile_theme()
	add_child(root_control)

	var dimmer := ColorRect.new()
	dimmer.name = "DarkOverlay"
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.02, 0.02, 0.08, 0.88)
	root_control.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 340)
	center.add_child(panel)
	# VS banner must fit a phone in landscape (as little as 640 logical px wide).
	UIResponsiveScript.fit_panel(panel, Vector2(920, 340), 16.0)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	outer_vbox.add_theme_constant_override("separation", 14)
	panel.add_child(outer_vbox)

	subtitle_label = Label.new()
	subtitle_label.text = "NEMSIS COLOSSEUM — 3v3 CLASH"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_font_size_override("font_size", 22)
	subtitle_label.add_theme_color_override("font_color", Color("63f2ff"))
	outer_vbox.add_child(subtitle_label)

	var clash_hbox := HBoxContainer.new()
	clash_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	clash_hbox.add_theme_constant_override("separation", 34)
	outer_vbox.add_child(clash_hbox)

	player_row = HBoxContainer.new()
	player_row.alignment = BoxContainer.ALIGNMENT_CENTER
	player_row.add_theme_constant_override("separation", 12)
	clash_hbox.add_child(player_row)

	vs_label = Label.new()
	vs_label.text = "VS"
	vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs_label.add_theme_font_size_override("font_size", 68)
	vs_label.add_theme_color_override("font_color", Color("ffd86b"))
	vs_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	vs_label.add_theme_constant_override("shadow_offset_x", 3)
	vs_label.add_theme_constant_override("shadow_offset_y", 5)
	clash_hbox.add_child(vs_label)

	enemy_row = HBoxContainer.new()
	enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_row.add_theme_constant_override("separation", 12)
	clash_hbox.add_child(enemy_row)

func play_vs_intro(p_team: Array[CharacterStats], e_team: Array[CharacterStats], duration_sec: float = 2.0) -> void:
	_build_layout()
	_populate_team_portraits(player_row, p_team, false)
	_populate_team_portraits(enemy_row, e_team, true)

	var has_boss: bool = false
	for enemy in e_team:
		if enemy and enemy.is_boss:
			has_boss = true
			break
	if has_boss and subtitle_label:
		subtitle_label.text = "⚠ WARNING: OVERLORD BOSS CHALLENGER APPROACHING! ⚠"
		subtitle_label.add_theme_color_override("font_color", Color("ff5c74"))

	root_control.modulate.a = 0.0
	vs_label.pivot_offset = vs_label.size * 0.5
	vs_label.scale = Vector2(0.55, 0.55)

	var in_tw: Tween = create_tween().set_parallel(true)
	in_tw.tween_property(root_control, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	in_tw.tween_property(vs_label, "scale", Vector2(1.12, 1.12), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await in_tw.finished

	var hold_time: float = maxf(0.2, duration_sec - 0.55)
	await get_tree().create_timer(hold_time).timeout

	var out_tw: Tween = create_tween()
	out_tw.tween_property(root_control, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await out_tw.finished
	queue_free()

func _populate_team_portraits(container: HBoxContainer, team: Array[CharacterStats], flip_x: bool) -> void:
	for child in container.get_children():
		child.queue_free()

	for fighter in team:
		if not fighter:
			continue
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 4)

		var tex_rect := TextureRect.new()
		var portrait_px: float = 96.0 if UIResponsiveScript.is_wide() else 74.0
		tex_rect.custom_minimum_size = Vector2(portrait_px, portrait_px)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.flip_h = flip_x

		var sheet: Texture2D = _resolve_sheet(fighter)
		if sheet:
			# 4x2 HD Grid (4 cols x 2 rows = 512x512 cell)
			var fw: float = float(sheet.get_width()) / 4.0
			var fh: float = float(sheet.get_height()) / 2.0
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(0.0, 0.0, fw, fh)
			tex_rect.texture = atlas
		col.add_child(tex_rect)

		var lbl := Label.new()
		lbl.text = "%s\nLv.%d" % [fighter.character_name, fighter.mutant_level]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("ff6b6b") if fighter.is_boss else Color("f7f2e4"))
		col.add_child(lbl)

		container.add_child(col)

func _resolve_sheet(fighter: CharacterStats) -> Texture2D:
	var prefix: String = CharacterStats.resolve_sheet_prefix(
		fighter.character_name,
		fighter.mutant_id,
		fighter.sheet_prefix,
		fighter.element
	)
	var p: String = "%s/%s_Idle.png" % [MUTANT_SHEETS_DIR, prefix]
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	var fallback_p: String = "%s/MagmaGolem_Idle.png" % MUTANT_SHEETS_DIR
	if ResourceLoader.exists(fallback_p):
		return load(fallback_p) as Texture2D
	return null
