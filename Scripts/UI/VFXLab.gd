extends Control
## Visual lab; project autoloads (including SaveManager) still run.
const AmbientFX = preload("res://Scripts/UI/CampaignArenaFX.gd")
const BossFX = preload("res://Scripts/UI/CampaignBossBurst.gd")
const BreederFX = preload("res://Scripts/World/BreederAbsorptionFX.gd")
const TransitionFX = preload("res://Scripts/UI/BattleFireTransition.gd")
const FirePrototype = preload("res://Scripts/UI/NativeFirePlumes.gd")
const ImpactStudy = preload("res://Scripts/UI/VFXImpactStudy.gd")
const ProjectileStudy = preload("res://Scripts/UI/VFXProjectileStudy.gd")
const StatusStudy = preload("res://Scripts/UI/VFXStatusStudy.gd")
const MeleeStudy = preload("res://Scripts/UI/VFXMeleeStudy.gd")
const RewardStudy = preload("res://Scripts/UI/VFXRewardStudy.gd")
const BuildingStudy = preload("res://Scripts/UI/VFXBuildingStudy.gd")
const BreedingStudy = preload("res://Scripts/UI/VFXBreedingStudy.gd")
const InteractionStudy = preload("res://Scripts/UI/VFXInteractionStudy.gd")
const PanelStudy = preload("res://Scripts/UI/VFXPanelStudy.gd")
const ElementalImpactStudy = preload("res://Scripts/UI/VFXElementalImpactStudy.gd")
const ElementalAreaStudy = preload("res://Scripts/UI/VFXElementalAreaStudy.gd")
const InventoryUIStudy = preload("res://Scripts/UI/VFXInventoryUIStudy.gd")
const ProgressionStudy = preload("res://Scripts/UI/VFXProgressionStudy.gd")
const AmbientStudy = preload("res://Scripts/UI/VFXAmbientStudy.gd")
const MAP = preload("res://Assets/UI/Campaign/ArenaI/Map.png")
const NAMES := ["Ambient embers", "Level ring", "Boss ring", "Boss passive burst", "Breeder absorption bubbles", "Current Fight transition", "Fire plume prototype", "Fight button glint", "Attack impact timing study", "Fire projectile study", "Water projectile study", "Lightning projectile study", "Healing study", "Shield formation study", "Shield break study", "Claw rake study", "Blade crescent study", "Cross-cut study", "Piercing thrust study", "Damage buff study", "Defense buff study", "Poison study", "Gold reward study", "DNA reward study", "XP reward study", "Burning status study", "Freeze status study", "Stun status study", "Construction study", "Building upgrade study", "Building repair study", "Parent energy transfer study", "Gene mixing study", "Incubation pulse study", "Frost projectile study", "Earth boulder study", "Aether comet study", "Umbra tendril study", "Mecha plasma study", "Prism splinter study", "Button hover study", "Button press study", "Confirmation study", "Breeder activation study", "Breeding progress study", "Breeding cancellation study", "Tab selection study", "Panel arrival study", "Panel dismissal study", "Heavy blow study", "Ground stomp study", "Armor deflection study", "Fire impact study", "Water impact study", "Ice impact study", "Lightning impact study", "Earth impact study", "Aether impact study", "Umbra impact study", "Mecha impact study", "Prism impact study", "Gravebound impact study", "Rolling flame wave study", "Tidal sweep study", "Ice field study", "Lightning storm study", "Terra fault study", "Aetherfall study", "Umbra vortex study", "Mecha salvo study", "Prism beam study", "Grave eruption study", "Town Hall signal study", "Mine extraction study", "Vault deposit study", "Vault full study", "Habitat activity study", "Resource ready study", "Builder dispatch study", "Larva arrival light study", "Larva hatch light study", "Rarity reveal light study", "Unavailable action study", "Tooltip reveal study", "Item pickup study", "Item placement study", "Level-up study", "Unlock reveal study", "Common reward study", "Rare reward study", "Epic reward study", "Boss victory study", "Ambient arena ember study", "Ambient stardust study", "Mutant selection study", "Campaign node activation study", "Boss warning study", "Fight transition concept", "Victory transition concept", "Defeat transition concept", "Loading accent study", "Mutant arrival study", "Armored punch study", "Spinning sweep study", "Falling strike study", "Gravebound spectral skull study", "Breeding complete indicator study", "Daily offer reveal study"]
var _stage: Control
var _effect: Node
var _selector: OptionButton
var _search: LineEdit
var _last_effect_id := 0
var _fallback: CheckButton
var _ability_selector: OptionButton
var _native_status: Label
var _effect_status: Label
var _info: Label
var _probe: RefCounted
var _reveal_tween: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ClassDB.class_exists("NemsisCampaignFX"):
		_probe = ClassDB.instantiate("NemsisCampaignFX") as RefCounted
	_build_ui()
	_show_effect()

func _label(text: String, size: int = 16) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("e5edf7"))
	return l

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("0c1320")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	column.add_child(_label("NEMSIS  /  VFX LAB", 25))
	_native_status = _label("", 15)
	_native_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_native_status)
	var controls := HFlowContainer.new()
	controls.add_theme_constant_override("h_separation", 10)
	controls.add_theme_constant_override("v_separation", 8)
	column.add_child(controls)
	_search = LineEdit.new()
	_search.placeholder_text = "Search effects"
	_search.custom_minimum_size = Vector2(175, 44)
	controls.add_child(_search)
	_selector = OptionButton.new()
	_selector.custom_minimum_size = Vector2(260, 44)
	for i: int in range(NAMES.size()):
		_selector.add_item(NAMES[i], i)
	_selector.item_selected.connect(func(_index: int) -> void: _show_effect())
	controls.add_child(_selector)
	_search.text_changed.connect(_filter_effects)
	_ability_selector = OptionButton.new()
	_ability_selector.custom_minimum_size = Vector2(155, 44)
	for ability: String in ["Fury", "Second Wind", "Rekindle"]:
		_ability_selector.add_item(ability)
	_ability_selector.item_selected.connect(func(_index: int) -> void: _show_effect())
	controls.add_child(_ability_selector)
	var replay := Button.new()
	replay.text = "REPLAY"
	replay.custom_minimum_size = Vector2(110, 44)
	replay.pressed.connect(_show_effect)
	controls.add_child(replay)
	_fallback = CheckButton.new()
	_fallback.text = "Force GDScript fallback"
	_fallback.toggled.connect(func(_pressed: bool) -> void: _show_effect())
	controls.add_child(_fallback)
	var quit := Button.new()
	quit.text = "EXIT LAB"
	quit.custom_minimum_size = Vector2(110, 44)
	quit.pressed.connect(func() -> void: get_tree().quit())
	controls.add_child(quit)
	_effect_status = _label("", 15)
	column.add_child(_effect_status)
	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101721")
	style.border_color = Color("94693e")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", style)
	column.add_child(frame)
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(300, 260)
	_stage.clip_contents = true
	frame.add_child(_stage)
	_stage.resized.connect(_on_stage_resized)
	_info = _label("", 14)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_info)

func _filter_effects(query: String) -> void:
	# IDs remain the original effect IDs, even when the dropdown is filtered.
	var filter := query.strip_edges().to_lower()
	_selector.clear()
	var selected_index := -1
	for i: int in range(NAMES.size()):
		if filter.is_empty() or filter in String(NAMES[i]).to_lower():
			_selector.add_item(NAMES[i], i)
			if i == _last_effect_id:
				selected_index = _selector.item_count - 1
	_selector.disabled = _selector.item_count == 0
	if _selector.disabled:
		_info.text = "No matching effects. Clear or change the search; the previous preview remains visible."
		return
	_selector.select(selected_index if selected_index >= 0 else 0)
	_show_effect()

func _probe_method(method: String, args: Array, expected: int) -> bool:
	if not _probe or not _probe.has_method(method):
		return false
	var value: Variant = _probe.callv(method, args)
	return value is PackedFloat32Array and value.size() == expected

func _show_effect() -> void:
	if not is_instance_valid(_stage) or _selector.get_selected_id() < 0:
		return
	if _reveal_tween and _reveal_tween.is_valid():
		_reveal_tween.kill()
	for child in _stage.get_children():
		_stage.remove_child(child)
		child.queue_free()
	_effect = null
	var embers_ok := _probe_method("sample_embers", [100.0, 100.0, 1.0, 0.8, 3], 12)
	var ring_ok := _probe_method("sample_ring", [100.0, 100.0, 1.0, 0.8, 3, true], 12)
	var boss_ok := _probe_method("sample_boss_burst", [100.0, 0.5, 0.8, 3], 12)
	var fire_ok := _probe_method("sample_fire_plumes", [100.0, 100.0, 1.0, 0.8, 3], 15)
	var impact_ok := _probe_method("sample_impact_fragments", [100.0, 0.5, 0.8, 3], 12)
	var projectile_ok := _probe_method("sample_projectile_trail", [0.5, 0, 3], 12)
	var status_ok := _probe_method("sample_status_motes", [0.5, 0, 3], 12)
	var status_details_ok := _probe_method("sample_status_details", [0.5, 0, 3], 12)
	var melee_ok := _probe_method("sample_melee_path", [0.5, 0, 0, 3], 12)
	var reward_ok := _probe_method("sample_reward_motes", [0.5, 0, 3], 12)
	var reward_details_ok := _probe_method("sample_reward_details", [0.5, 0, 3], 12)
	var building_ok := _probe_method("sample_building_motes", [0.5, 0, 3], 12)
	var breeding_ok := _probe_method("sample_breeding_motes", [0.5, 0, 3], 12)
	var breeding_details_ok := _probe_method("sample_breeding_details", [0.5, 0, 3], 12)
	var ui_ok := _probe_method("sample_ui_motes", [0.5, 0, 3], 12)
	var ui_details_ok := _probe_method("sample_ui_details", [0.5, 0, 3], 12)
	var elemental_ok := _probe_method("sample_elemental_impact", [0.5, 0, 3], 12)
	var area_ok := _probe_method("sample_elemental_area", [0.5, 0, 3], 12)
	var ambient_ok := _probe_method("sample_ambient_motes", [0.5, 0, 3], 12)
	var ambient_details_ok := _probe_method("sample_ambient_details", [0.5, 0, 3], 12)
	_native_status.text = "NATIVE LIBRARY: " + ("LOADED" if _probe else "NOT LOADED — FALLBACK ACTIVE")
	var method_status := "ember %s | ring %s | burst %s | fire %s | impact %s | projectile %s | status %s" % ["OK" if embers_ok else "missing", "OK" if ring_ok else "missing", "OK" if boss_ok else "missing", "OK" if fire_ok else "missing", "OK" if impact_ok else "missing", "OK" if projectile_ok else "missing", "OK" if status_ok else "missing"]
	method_status += " | melee %s | reward %s | building %s | breeding %s | UI %s" % ["OK" if melee_ok else "missing", "OK" if reward_ok else "missing", "OK" if building_ok else "missing", "OK" if breeding_ok else "missing", "OK" if ui_ok else "missing"]
	method_status += " | status detail %s | breeding detail %s | reward detail %s | UI detail %s" % ["OK" if status_details_ok else "missing", "OK" if breeding_details_ok else "missing", "OK" if reward_details_ok else "missing", "OK" if ui_details_ok else "missing"]
	method_status += " | elemental %s | area %s | ambient %s | ambient detail %s" % ["OK" if elemental_ok else "missing", "OK" if area_ok else "missing", "OK" if ambient_ok else "missing", "OK" if ambient_details_ok else "missing"]
	_native_status.text += "   ·   " + method_status
	var index := _selector.get_selected_id()
	if index < 0:
		return
	_last_effect_id = index
	_ability_selector.visible = index == 3
	var fallback := _fallback.button_pressed
	var native_ok := false
	var detail := ""
	match index:
		0, 1, 2, 7:
			var fx := AmbientFX.new()
			fx.effect = {0: 0, 1: 1, 2: 2, 7: 3}[index]
			fx.force_fallback = fallback
			fx.intensity = 0.9
			if index == 2:
				fx.ember_color = Color("ff4934")
			if index in [1, 2, 7]:
				fx.custom_minimum_size = Vector2(240, 120) if index == 7 else Vector2(240, 240)
				var center := CenterContainer.new()
				_stage.add_child(center)
				center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				center.add_child(fx)
			else:
				_stage.add_child(fx)
				fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = embers_ok if index == 0 else ring_ok
			if index == 7:
				detail = "This button glint is GDScript drawing, not a native sampler."
				native_ok = false
		3:
			var fx := BossFX.new()
			fx.ability = ["fury", "second_wind", "rekindle"][_ability_selector.selected]
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.position = _stage.size * 0.5
			_effect = fx
			native_ok = boss_ok
			detail = "One-shot burst. Press REPLAY to see it again."
		4:
			var fx := BreederFX.new()
			fx.preview_mode = true
			fx.preview_size = _stage.size
			fx.force_fallback = fallback
			_stage.add_child(fx)
			_effect = fx
			native_ok = embers_ok
			detail = "Actual breeder bubble drawing in isolated preview mode; no breeding state is changed."
		5:
			var backdrop := TextureRect.new()
			backdrop.texture = MAP
			backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_stage.add_child(backdrop)
			backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var fx := TransitionFX.new()
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_effect = fx
			_reveal_tween = create_tween()
			_reveal_tween.tween_property(fx, "progress", 0.5, 0.48)
			_reveal_tween.tween_callback(func(): backdrop.modulate = Color(0.45, 0.58, 0.85))
			_reveal_tween.tween_property(fx, "progress", 1.0, 0.55)
			native_ok = embers_ok
			detail = "Current game curtain is a GPU shader; only the spark positions use native code. REPLAY repeats it."
		6:
			var fx := FirePrototype.new()
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = fire_ok
			detail = "Procedural animated fire: no flame pictures. GPU shader creates turbulent flames; C samples plume motion. Not in gameplay yet."
		8:
			var fx := ImpactStudy.new()
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = impact_ok
			detail = "Attack timing study: C samples fragments; Godot draws them and the impact rings. Not connected to combat. REPLAY to repeat."
		9, 10, 11:
			var fx := ProjectileStudy.new()
			fx.style = index - 9
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = projectile_ok
			detail = "Elemental projectile study: C samples the trail; Godot draws the shapes. REPLAY to repeat. Not connected to combat."
		12, 13, 14:
			var fx := StatusStudy.new()
			fx.style = index - 12
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = status_ok
			detail = "Status-effect study: C samples motion; Godot draws animated shapes. REPLAY to repeat. Not connected to combat."
		15, 16, 17, 18:
			var fx := MeleeStudy.new()
			fx.style = index - 15
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = melee_ok
			detail = "Melee study: C samples animated stroke paths; Godot draws them. REPLAY to repeat. Not connected to combat."
		19, 20, 21:
			var fx := StatusStudy.new()
			fx.style = index - 16
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_status_motes", [0.5, index - 16, 3], 12)
			detail = "Status-effect study: C samples motion; Godot draws animated shapes. REPLAY to repeat. Not connected to combat."
		22, 23, 24:
			var fx := RewardStudy.new()
			fx.style = index - 22
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = reward_ok
			detail = "Reward study: C samples motion; Godot draws animated shapes. REPLAY to repeat. Does not grant rewards."
		25, 26, 27:
			var fx := StatusStudy.new()
			fx.style = index - 19
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_status_motes", [0.5, index - 19, 3], 12)
			detail = "Status-effect study: C samples motion; Godot draws animated shapes. REPLAY to repeat. Not connected to combat."
		28, 29, 30:
			var fx := BuildingStudy.new()
			fx.style = index - 28
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = building_ok
			detail = "Building study: C samples motion; Godot draws procedural shapes around a neutral silhouette. No gameplay changes."
		31, 32, 33:
			var fx := BreedingStudy.new()
			fx.style = index - 31
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = breeding_ok
			detail = "Breeding study: C samples motion; Godot draws procedural shapes. Does not start breeding or create larvae."
		34, 35, 36, 37, 38, 39:
			var fx := ProjectileStudy.new()
			fx.style = index - 31
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_projectile_trail", [0.5, index - 31, 3], 12)
			detail = "Projectile study: C samples motion; Godot draws animated shapes. Not connected to combat."
		40, 41, 42:
			var fx := InteractionStudy.new()
			fx.style = index - 40
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = ui_ok
			detail = "UI study: native motion with procedural drawing. Sample button is visual only; REPLAY repeats it."
		43, 44, 45:
			var fx := BreedingStudy.new()
			fx.style = index - 40
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_breeding_motes", [0.5, index - 40, 3], 12)
			detail = "Breeding study: C samples motion; Godot draws procedural shapes. Does not start or cancel breeding."
		46, 47, 48:
			var fx := PanelStudy.new()
			fx.style = index - 46
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_ui_motes", [0.5, index - 43, 3], 12)
			detail = "UI study: C samples motion; Godot draws mock panels. Does not navigate or change game UI."
		49, 50, 51:
			var fx := MeleeStudy.new()
			fx.style = index - 45
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_melee_path", [0.5, index - 45, 0, 3], 12)
			detail = "Combat contact study: C samples motion; Godot draws the effect. Not connected to combat."
		52, 53, 54, 55, 56, 57, 58, 59, 60, 61:
			var fx := ElementalImpactStudy.new()
			fx.style = index - 52
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_elemental_impact", [0.5, index - 52, 3], 12)
			detail = "Elemental impact study: native motion and procedural drawing. Visual only; not connected to combat."
		62, 63, 64, 65, 66, 67, 68, 69, 70, 71:
			var fx := ElementalAreaStudy.new()
			fx.style = index - 62
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_elemental_area", [0.5, index - 62, 3], 12)
			detail = "Elemental area study: C samples motion; Godot draws procedural shapes. Not connected to combat."
		72, 73, 74, 75, 76, 77, 78:
			var fx := BuildingStudy.new()
			fx.style = index - 69
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_building_motes", [0.5, index - 69, 3], 12)
			detail = "Building study: C samples motion; visual only, not connected to world or resources."
		79, 80, 81:
			var fx := BreedingStudy.new()
			fx.style = index - 73
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_breeding_motes", [0.5, index - 73, 3], 12)
			detail = "Breeding reveal light study: no larvae or rewards are created. Rarity colors are not specified in this neutral preview."
		82, 83, 84, 85:
			var fx := InventoryUIStudy.new()
			fx.style = index - 82
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_ui_motes", [0.5, index - 76, 3], 12)
			detail = "UI study: native motion and mock drawing only. No inventory or purchase changes."
		86, 87, 88, 89, 90, 91:
			var fx := ProgressionStudy.new()
			fx.style = index - 86
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_reward_motes", [0.5, index - 83, 3], 12)
			detail = "Progression study: native motion and mock drawing only. No rewards, unlocks or outcomes are granted."
		92, 93, 94, 95, 96, 97, 98, 99, 100, 101:
			var fx := AmbientStudy.new()
			fx.style = index - 92
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_ambient_motes", [0.5, index - 92, 3], 12)
			detail = "Ambient/transition concept: C samples motion; Godot draws. Lab-only; no scene changes, portals or shared defeat changes."
		102, 103, 104:
			var fx := MeleeStudy.new()
			fx.style = index - 95
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_melee_path", [0.5, index - 95, 0, 3], 12)
			detail = "Melee concept: native path sampling and Godot drawing; lab only, not connected to combat."
		105:
			var fx := ProjectileStudy.new()
			fx.style = 9
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_projectile_trail", [0.5, 9, 3], 12)
			detail = "Gravebound projectile concept: C samples the trail; Godot draws. Lab only, no combat changes."
		106:
			var fx := BreedingStudy.new()
			fx.style = 9
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_breeding_motes", [0.5, 9, 3], 12)
			detail = "Completion indicator concept only: no breeding state, larva or save changes."
		107:
			var fx := ProgressionStudy.new()
			fx.style = 6
			fx.force_fallback = fallback
			_stage.add_child(fx)
			fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_effect = fx
			native_ok = _probe_method("sample_reward_motes", [0.5, 9, 3], 12)
			detail = "Daily offer reveal concept: mock artwork only; no shop action or reward."
	if _effect is BreedingStudy:
		var detail_style: int = _effect.get("style")
		var detail_ok := _probe_method("sample_breeding_details", [0.5, detail_style, 3], 12)
		detail += " Secondary layer: " + ("forced GDScript fallback." if fallback else ("native C sampler available." if detail_ok and native_ok else "GDScript fallback (native sampler unavailable)."))
	if _effect is RewardStudy or _effect is ProgressionStudy:
		var detail_style: int = _effect.get("style")
		if _effect is ProgressionStudy:
			detail_style += 3
		var detail_ok := _probe_method("sample_reward_details", [0.5, detail_style, 3], 12)
		detail += " Secondary layer: " + ("forced GDScript fallback." if fallback else ("native C sampler available." if detail_ok and native_ok else "GDScript fallback (native sampler unavailable)."))
	if _effect is InteractionStudy or _effect is PanelStudy or _effect is InventoryUIStudy:
		var detail_style: int = _effect.get("style")
		if _effect is PanelStudy:
			detail_style += 3
		elif _effect is InventoryUIStudy:
			detail_style += 6
		var detail_ok := _probe_method("sample_ui_details", [0.5, detail_style, 3], 12)
		detail += " Secondary layer: " + ("forced GDScript fallback." if fallback else ("native C sampler available." if detail_ok and native_ok else "GDScript fallback (native sampler unavailable)."))
	if _effect is AmbientStudy:
		var detail_style: int = _effect.get("style")
		var detail_ok := _probe_method("sample_ambient_details", [0.5, detail_style, 3], 12)
		detail += " Secondary layer: " + ("forced GDScript fallback." if fallback else ("native C sampler available." if detail_ok and native_ok else "GDScript fallback (native sampler unavailable)."))
	if _effect is StatusStudy:
		var detail_style: int = _effect.get("style")
		var detail_ok := _probe_method("sample_status_details", [0.5, detail_style, 3], 12)
		detail += " Secondary layer: " + ("forced GDScript fallback." if fallback else ("native C sampler available." if detail_ok and native_ok else "GDScript fallback (native sampler unavailable)."))
	_effect_status.text = "SAMPLER: " + ("GDSCRIPT DRAWING (no native sampler)" if index == 7 else ("GDSCRIPT FALLBACK (forced)" if fallback else ("C/C++ AVAILABLE" if native_ok else "GDSCRIPT / SHADER ONLY")))
	_info.text = detail if not detail.is_empty() else "Choose an effect and toggle the fallback to compare. Project autoloads can still autosave; back up your save first."

func _on_stage_resized() -> void:
	if not is_instance_valid(_effect):
		return
	if _last_effect_id == 3 and _effect is Node2D:
		(_effect as Node2D).position = _stage.size * 0.5
	elif _last_effect_id == 4:
		_effect.set("preview_size", _stage.size)
		(_effect as CanvasItem).queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().quit()
