extends Node
class_name CombatVisualController

## Presentation layer for a TurnManager. Owns choreography only: it never reads
## or writes combat rules, it replays what already happened.
##
## Timing comes from the art, not from constants: the animator tells us when the
## drawn contact pose is reached (`impact_reached`), and that is the moment the
## damage number, screen shake and hurt/death pose are shown.

const CombatAuraNodeScript = preload("res://Scripts/Managers/CombatAuraNode.gd")
const SHEETS_DIR: String = "res://Assets/Mutants/Sheets"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"
## Only needed for art that has not gone through the offline alpha bake yet.
const LEGACY_KEYED_PREFIXES: Array[String] = []

const SIDE_PLAYER: String = "player"
const SIDE_ENEMY: String = "enemy"

@export var turn_manager: TurnManager
@export var player_animators: Array[CombatSpriteAnimator] = []
@export var enemy_animators: Array[CombatSpriteAnimator] = []

@export var player_animator: CombatSpriteAnimator
@export var enemy_animator: CombatSpriteAnimator

var speed_scale: float = 1.0
var _sprite_map: Dictionary = {}   # CharacterStats -> CombatSpriteAnimator
var _root_map: Dictionary = {}     # CharacterStats -> Node2D (FighterSlotRoot)
var _home_map: Dictionary = {}     # CharacterStats -> Vector2 (home local position)
var _aura_map: Dictionary = {}     # CharacterStats -> CombatAuraNode
var _side_map: Dictionary = {}     # CharacterStats -> "player"/"enemy"
var _portrait_map: Dictionary = {} # CharacterStats -> AtlasTexture (idle frame 0)
var _fx_layer: Node2D = null
var _chroma_key_mat: ShaderMaterial = null
static var _sheet_set_cache: Dictionary = {}  # prefix -> Dictionary {idle, attack, hurt, die, flex}

static func load_mutant_sheet_set(fighter: CharacterStats) -> Dictionary:
	var prefix: String = "MagmaGolem"
	if fighter:
		prefix = CharacterStats.resolve_sheet_prefix(
			fighter.character_name,
			fighter.mutant_id,
			fighter.sheet_prefix,
			fighter.element
		)
	if _sheet_set_cache.has(prefix):
		return _sheet_set_cache[prefix] as Dictionary

	var idle_p: String = "%s/%s_Idle.png" % [SHEETS_DIR, prefix]
	var idle_tex: Texture2D = load(idle_p) as Texture2D if ResourceLoader.exists(idle_p) else null
	if idle_tex == null:
		var fallback_path: String = "%s/MagmaGolem_Idle.png" % SHEETS_DIR
		if ResourceLoader.exists(fallback_path):
			idle_tex = load(fallback_path) as Texture2D
			prefix = "MagmaGolem"

	var set_dict: Dictionary = {
		"prefix": prefix,
		"idle": idle_tex,
		"attack": _load_state_sheet(prefix, "Attack", idle_tex),
		"hurt": _load_state_sheet(prefix, "Hurt", idle_tex),
		"die": _load_state_sheet(prefix, "Die", idle_tex),
		"flex": _load_state_sheet(prefix, "Flex", null)
	}
	_sheet_set_cache[prefix] = set_dict
	return set_dict

static func _load_state_sheet(prefix: String, state_name: String, fallback: Texture2D) -> Texture2D:
	var path: String = "%s/%s_%s.png" % [SHEETS_DIR, prefix, state_name]
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return fallback

# When true, CombatScene drives attack choreography explicitly via play_attack_sequence().
var manual_attack_choreography: bool = false

func _ready() -> void:
	if player_animators.is_empty() and player_animator:
		player_animators = [player_animator]
	if enemy_animators.is_empty() and enemy_animator:
		enemy_animators = [enemy_animator]

	_ensure_fx_layer()
	if turn_manager:
		bind_turn_manager(turn_manager)

func _ensure_fx_layer() -> void:
	if _fx_layer and is_instance_valid(_fx_layer):
		return
	_fx_layer = Node2D.new()
	_fx_layer.name = "FloatingDamageLayer"
	_fx_layer.z_index = 25
	if get_parent():
		get_parent().add_child.call_deferred(_fx_layer)
	else:
		add_child(_fx_layer)

func set_combat_speed_scale(mult: float) -> void:
	speed_scale = clampf(mult, 0.5, 4.0)
	for anim in player_animators:
		if anim:
			anim.set_animation_speed(10.0 * speed_scale)
	for anim in enemy_animators:
		if anim:
			anim.set_animation_speed(10.0 * speed_scale)

func bind_teams(
	tm: TurnManager,
	p_animators: Array[CombatSpriteAnimator],
	e_animators: Array[CombatSpriteAnimator]
) -> void:
	player_animators = p_animators
	enemy_animators = e_animators
	_ensure_fx_layer()
	_rebuild_sprite_map(tm)
	bind_turn_manager(tm)

func bind_turn_manager(tm: TurnManager) -> void:
	turn_manager = tm
	if not turn_manager:
		return

	_rebuild_sprite_map(turn_manager)

	if not turn_manager.turn_ready.is_connected(_on_turn_ready):
		turn_manager.turn_ready.connect(_on_turn_ready)
	if not turn_manager.mana_changed.is_connected(_on_mana_changed):
		turn_manager.mana_changed.connect(_on_mana_changed)
	if not turn_manager.attack_performed.is_connected(_on_attack_performed):
		turn_manager.attack_performed.connect(_on_attack_performed)
	if not turn_manager.combatant_defeated.is_connected(_on_combatant_defeated):
		turn_manager.combatant_defeated.connect(_on_combatant_defeated)
	if not turn_manager.combat_ended.is_connected(_on_combat_ended):
		turn_manager.combat_ended.connect(_on_combat_ended)

func _rebuild_sprite_map(tm: TurnManager) -> void:
	_sprite_map.clear()
	_root_map.clear()
	_home_map.clear()
	_aura_map.clear()
	_side_map.clear()
	_portrait_map.clear()
	if not tm:
		return

	for i in range(mini(tm.player_team.size(), player_animators.size())):
		if tm.player_team[i] and player_animators[i]:
			_attach_fighter_visuals(tm.player_team[i], player_animators[i], SIDE_PLAYER)

	for i in range(mini(tm.enemy_team.size(), enemy_animators.size())):
		if tm.enemy_team[i] and enemy_animators[i]:
			_attach_fighter_visuals(tm.enemy_team[i], enemy_animators[i], SIDE_ENEMY)

func _attach_fighter_visuals(fighter: CharacterStats, anim: CombatSpriteAnimator, side: String) -> void:
	_sprite_map[fighter] = anim
	_side_map[fighter] = side

	var sheets: Dictionary = load_mutant_sheet_set(fighter)
	if sheets.get("idle") != null:
		anim.configure_mutant_sheets(
			sheets.get("idle") as Texture2D,
			sheets.get("attack") as Texture2D,
			sheets.get("hurt") as Texture2D,
			sheets.get("die") as Texture2D,
			sheets.get("flex") as Texture2D,
			str(sheets.get("prefix", ""))
		)
	anim.set_animation_speed(10.0 * speed_scale)
	anim.modulate = Color.WHITE
	anim.self_modulate = Color.WHITE

	if not anim.material and _needs_runtime_key(anim):
		if not _chroma_key_mat and ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
			var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
			if shd:
				_chroma_key_mat = ShaderMaterial.new()
				_chroma_key_mat.shader = shd
		if _chroma_key_mat:
			anim.material = _chroma_key_mat

	# Resolve the FighterSlotRoot wrapper so the animator itself stays at (0,0).
	var parent_2d: Node2D = anim.get_parent() as Node2D
	var slot_root: Node2D = anim
	if parent_2d and parent_2d.name.begins_with("FighterSlotRoot"):
		slot_root = parent_2d
		anim.position = Vector2.ZERO
	_root_map[fighter] = slot_root
	_home_map[fighter] = slot_root.position

	var aura: CombatAuraNode = anim.get_node_or_null("AuraNode") as CombatAuraNode
	if not aura:
		aura = CombatAuraNodeScript.new()
		aura.name = "AuraNode"
		aura.show_behind_parent = true
		anim.add_child(aura)
	aura.rarity_color = CharacterStats.get_rarity_aura_color(fighter.rarity)
	aura.is_mana_full = fighter.can_use_special()
	aura.is_defeated = not fighter.is_alive()
	aura.is_active_turn = false
	_aura_map[fighter] = aura

	var idle_tex: Texture2D = sheets.get("idle") as Texture2D
	if idle_tex:
		_portrait_map[fighter] = _make_portrait(idle_tex, str(sheets.get("prefix", "")))

## Sheets that still carry a magenta background need the runtime key. Baked art
## has real alpha, so the shader is skipped entirely.
static func _needs_runtime_key(anim: CombatSpriteAnimator) -> bool:
	if anim == null or anim.idle_sheet == null:
		return false
	var img: Image = anim.idle_sheet.get_image()
	if img == null or img.is_empty():
		return false
	var probe: Color = img.get_pixel(2, 2)
	return probe.a > 0.5 and probe.r > 0.8 and probe.b > 0.8 and probe.g < 0.25

## Head-and-shoulders crop of frame 0, taken from the measured silhouette so
## short/wide mutants are not cropped to empty space (mutant sheets are 4x2 grids
## of 512px cells and every mutant is drawn at a different size inside its cell).
static func _make_portrait(sheet: Texture2D, prefix: String = "") -> AtlasTexture:
	var fw: float = float(sheet.get_width()) / 4.0
	var fh: float = float(sheet.get_height()) / 2.0
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	var top: float = fh * 0.04
	var height: float = fh * 0.72
	var center_x: float = fw * 0.5
	var half_w: float = fw * 0.40
	if not prefix.is_empty():
		var st: Dictionary = CombatSpriteAnimator.get_state_metrics(prefix, "idle")
		if not st.is_empty():
			var s_top: float = float(st.get("top", top))
			var s_bottom: float = float(st.get("bottom", top + height))
			var cx: Array = st.get("cx", [])
			if not cx.is_empty():
				center_x = float(cx[0])
			var silhouette: float = maxf(1.0, s_bottom - s_top)
			# Head occupies roughly the top third of the silhouette.
			height = clampf(silhouette * 0.42, fh * 0.22, fh * 0.62)
			top = clampf(s_top - silhouette * 0.02, 0.0, fh - height)
			half_w = clampf(float(st.get("width", fw)) * 0.46, fw * 0.18, fw * 0.5)
	var x0: float = clampf(center_x - half_w, 0.0, maxf(0.0, fw - half_w * 2.0))
	atlas.region = Rect2(x0, top, half_w * 2.0, height)
	return atlas

func get_portrait_for(combatant: CharacterStats) -> AtlasTexture:
	return _portrait_map.get(combatant, null) as AtlasTexture

func get_animator_for(combatant: CharacterStats) -> CombatSpriteAnimator:
	return _sprite_map.get(combatant, null) as CombatSpriteAnimator

func get_slot_root_for(combatant: CharacterStats) -> Node2D:
	return _root_map.get(combatant, null) as Node2D

func is_enemy_combatant(combatant: CharacterStats) -> bool:
	return str(_side_map.get(combatant, SIDE_PLAYER)) == SIDE_ENEMY

func reset_living_to_idle() -> void:
	for combatant in _sprite_map.keys():
		var anim: CombatSpriteAnimator = _sprite_map[combatant] as CombatSpriteAnimator
		var slot_root: Node2D = _root_map.get(combatant, null) as Node2D
		if slot_root and _home_map.has(combatant):
			slot_root.position = _home_map[combatant]
		if anim:
			if slot_root and slot_root != anim:
				anim.position = Vector2.ZERO
			if combatant is CharacterStats and (combatant as CharacterStats).is_alive():
				anim.play_animation(CombatSpriteAnimator.STATE_IDLE)
			elif anim.current_state != CombatSpriteAnimator.STATE_DIE:
				anim.play_animation(CombatSpriteAnimator.STATE_DIE)

func _on_turn_ready(active_combatant: CharacterStats, _is_player: bool) -> void:
	for fighter in _aura_map.keys():
		var aura: CombatAuraNode = _aura_map[fighter] as CombatAuraNode
		if aura:
			aura.is_active_turn = (fighter == active_combatant)
			aura.is_mana_full = (fighter as CharacterStats).can_use_special()

func _on_mana_changed(combatant: CharacterStats, _new_mana: int) -> void:
	var aura: CombatAuraNode = _aura_map.get(combatant, null) as CombatAuraNode
	if aura:
		aura.is_mana_full = combatant.can_use_special()

func _on_attack_performed(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float = 1.0,
	was_special: bool = false
) -> void:
	if manual_attack_choreography:
		return
	play_attack_sequence(attacker, defender, damage, elemental_mult, was_special)

# --- attack choreography ------------------------------------------------------

## Awaitable. Impact visuals fire on the drawn contact frame of the attack sheet,
## not on a hardcoded delay.
func play_attack_sequence(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float = 1.0,
	was_special: bool = false,
	impact_callback: Callable = Callable()
) -> void:
	var atk_anim: CombatSpriteAnimator = get_animator_for(attacker)
	var def_anim: CombatSpriteAnimator = get_animator_for(defender)
	var atk_root: Node2D = get_slot_root_for(attacker)

	if atk_anim == null:
		_apply_impact_visuals(defender, def_anim, damage, elemental_mult, was_special, attacker.element if attacker else CharacterStats.Element.NEUTRAL, true)
		if impact_callback.is_valid():
			await impact_callback.call()
		return

	var atk_type: String = attacker.attack_type if attacker and not attacker.attack_type.is_empty() else CharacterStats.resolve_attack_type_for_family(attacker.family if attacker else "")
	var is_ranged: bool = atk_type.to_lower() == "ranged"
	var home_pos: Vector2 = _home_map.get(attacker, atk_root.position if atk_root else Vector2.ZERO)

	if atk_root:
		atk_root.position = home_pos
	if atk_root and atk_root != atk_anim:
		atk_anim.position = Vector2.ZERO

	var impact_time: float = atk_anim.get_impact_time()
	atk_anim.play_animation(CombatSpriteAnimator.STATE_ATTACK)
	AudioManager.play_combat_attack(was_special)

	if is_ranged:
		await _play_ranged_choreography(attacker, defender, damage, elemental_mult, was_special, atk_anim, def_anim, impact_time, impact_callback)
	else:
		await _play_melee_choreography(attacker, defender, damage, elemental_mult, was_special, atk_anim, atk_root, def_anim, impact_time, home_pos, impact_callback)

func _play_melee_choreography(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float,
	was_special: bool,
	atk_anim: CombatSpriteAnimator,
	atk_root: Node2D,
	def_anim: CombatSpriteAnimator,
	impact_time: float,
	home_pos: Vector2,
	impact_callback: Callable
) -> void:
	# The lunge takes exactly as long as the wind-up, so the body arrives on the
	# same frame the drawn pose connects.
	var lunge_vec: Vector2 = Vector2(120.0, 0.0)
	if atk_root and is_instance_valid(atk_root):
		if def_anim and is_instance_valid(def_anim):
			var delta_world: Vector2 = def_anim.global_position - atk_root.global_position
			if delta_world.length() > 1.0:
				var lunge_dist: float = minf(120.0, maxf(48.0, delta_world.length() - 56.0))
				lunge_vec = delta_world.normalized() * lunge_dist
		elif atk_anim.flip_h:
			lunge_vec = Vector2(-120.0, 0.0)

		var in_tw: Tween = atk_root.create_tween()
		in_tw.tween_property(atk_root, "position", home_pos + lunge_vec, impact_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await in_tw.finished

	await atk_anim.wait_for_impact(float(impact_time) + 1.0)
	_apply_impact_visuals(defender, def_anim, damage, elemental_mult, was_special, attacker.element, false)
	if impact_callback.is_valid():
		await impact_callback.call()

	# Let the attack sheet finish before retreating.
	await atk_anim.wait_for_state_end(CombatSpriteAnimator.STATE_ATTACK, 2.0)

	if atk_root and is_instance_valid(atk_root):
		var out_dur: float = 0.22 / speed_scale
		var out_tw: Tween = atk_root.create_tween()
		out_tw.tween_property(atk_root, "position", home_pos, out_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		await out_tw.finished

	if is_instance_valid(atk_anim) and attacker.is_alive():
		atk_anim.play_animation(CombatSpriteAnimator.STATE_IDLE)

func _play_ranged_choreography(
	attacker: CharacterStats,
	defender: CharacterStats,
	damage: int,
	elemental_mult: float,
	was_special: bool,
	atk_anim: CombatSpriteAnimator,
	def_anim: CombatSpriteAnimator,
	impact_time: float,
	impact_callback: Callable
) -> void:
	# Projectile leaves on the contact frame of the casting pose.
	await atk_anim.wait_for_impact(float(impact_time) + 1.0)

	var start_world: Vector2 = atk_anim.global_position if (atk_anim and is_instance_valid(atk_anim)) else Vector2(400.0, 360.0)
	var end_world: Vector2 = def_anim.global_position if (def_anim and is_instance_valid(def_anim)) else Vector2(760.0, 360.0)
	var muzzle_offset: Vector2 = Vector2(36.0 if (not atk_anim or not atk_anim.flip_h) else -36.0, -58.0)
	await _fire_ranged_projectile(start_world + muzzle_offset, end_world + Vector2(0.0, -54.0), attacker.element, was_special)

	_apply_impact_visuals(defender, def_anim, damage, elemental_mult, was_special, attacker.element, true)
	if impact_callback.is_valid():
		await impact_callback.call()

	await atk_anim.wait_for_state_end(CombatSpriteAnimator.STATE_ATTACK, 2.0)
	if is_instance_valid(atk_anim) and attacker.is_alive():
		atk_anim.play_animation(CombatSpriteAnimator.STATE_IDLE)

## Signature non-combat flourish. Returns when the animation ends.
func play_flex(combatant: CharacterStats) -> void:
	var anim: CombatSpriteAnimator = get_animator_for(combatant)
	if anim == null or not anim.has_state(CombatSpriteAnimator.STATE_FLEX):
		return
	if not combatant.is_alive():
		return
	anim.play_animation(CombatSpriteAnimator.STATE_FLEX)
	AudioManager.play_sfx("roar")
	# Stomp the ground while the pose plays (visual only, harmless if it ends early).
	var root: Node2D = get_slot_root_for(combatant)
	if root and is_instance_valid(root):
		var home: Vector2 = _home_map.get(combatant, root.position)
		var stomp := create_tween()
		stomp.tween_property(root, "position", home + Vector2(0.0, 12.0), 0.10).set_ease(Tween.EASE_OUT)
		stomp.tween_property(root, "position", home, 0.14).set_ease(Tween.EASE_IN)
		stomp.tween_interval(0.18)
		stomp.tween_property(root, "position", home + Vector2(0.0, 7.0), 0.08)
		stomp.tween_property(root, "position", home, 0.12)
	await anim.wait_for_state_end(CombatSpriteAnimator.STATE_FLEX, 3.0)

func has_flex(combatant: CharacterStats) -> bool:
	var anim: CombatSpriteAnimator = get_animator_for(combatant)
	return anim != null and anim.has_state(CombatSpriteAnimator.STATE_FLEX)

func _apply_impact_visuals(
	defender: CharacterStats,
	def_anim: CombatSpriteAnimator,
	damage: int,
	elemental_mult: float,
	was_special: bool,
	elem: CharacterStats.Element,
	spawn_burst: bool
) -> void:
	if not def_anim or not is_instance_valid(def_anim):
		return
	if defender and defender.is_alive():
		def_anim.play_animation(CombatSpriteAnimator.STATE_HURT)
		AudioManager.play_sfx("hurt")
	else:
		def_anim.play_animation(CombatSpriteAnimator.STATE_DIE)
		AudioManager.play_sfx("roar")
	if spawn_burst or was_special:
		_spawn_impact_burst(def_anim.global_position + Vector2(0.0, -54.0), _get_projectile_color(elem), was_special)
	_spawn_floating_damage(def_anim.global_position + Vector2(0.0, -40.0), damage, elemental_mult, was_special)

func _get_projectile_color(elem: CharacterStats.Element) -> Color:
	match elem:
		CharacterStats.Element.FIRE: return Color("ff5522")
		CharacterStats.Element.WATER: return Color("29b6ff")
		CharacterStats.Element.EARTH: return Color("55d65a")
		CharacterStats.Element.AETHER: return Color("ffe066")
		CharacterStats.Element.UMBRA: return Color("b266ff")
		CharacterStats.Element.MECHA: return Color("5ce1e6")
		CharacterStats.Element.PRISM: return Color("ff66cc")
		_: return Color("93c5fd")

func _create_orb_texture(col: Color, size_px: int = 36) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color.WHITE,
		col.lightened(0.25),
		Color(col.r, col.g, col.b, 0.45),
		Color(col.r, col.g, col.b, 0.0)
	])
	grad.offsets = PackedFloat32Array([0.0, 0.30, 0.68, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.width = size_px
	gtex.height = size_px
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.gradient = grad
	return gtex

func _fire_ranged_projectile(start_pos: Vector2, end_pos: Vector2, elem: CharacterStats.Element, is_special: bool) -> void:
	_ensure_fx_layer()
	if not _fx_layer or not is_instance_valid(_fx_layer):
		return

	var col: Color = _get_projectile_color(elem)
	var proj := Node2D.new()
	proj.name = "ElementalProjectile"
	proj.global_position = start_pos
	proj.rotation = (end_pos - start_pos).angle()
	_fx_layer.add_child(proj)

	var glow := Sprite2D.new()
	glow.texture = _create_orb_texture(col, 48 if is_special else 34)
	glow.scale = Vector2(1.55, 0.92) if is_special else Vector2(1.25, 0.80)
	proj.add_child(glow)

	var core := Polygon2D.new()
	var s: float = 1.35 if is_special else 1.0
	core.polygon = PackedVector2Array([
		Vector2(-14.0 * s, 0.0),
		Vector2(-2.0 * s, -6.5 * s),
		Vector2(15.0 * s, 0.0),
		Vector2(-2.0 * s, 6.5 * s)
	])
	core.color = Color.WHITE.lerp(col, 0.25)
	proj.add_child(core)

	var dist: float = start_pos.distance_to(end_pos)
	var flight_dur: float = clampf(dist / 1650.0, 0.14, 0.28) / speed_scale
	var tw: Tween = proj.create_tween()
	tw.tween_property(proj, "global_position", end_pos, flight_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished

	if is_instance_valid(proj):
		proj.queue_free()

func _spawn_impact_burst(world_pos: Vector2, col: Color, is_special: bool) -> void:
	_ensure_fx_layer()
	if not _fx_layer or not is_instance_valid(_fx_layer):
		return

	var burst := Sprite2D.new()
	burst.texture = _create_orb_texture(col, 64)
	burst.global_position = world_pos
	burst.scale = Vector2(0.35, 0.35)
	_fx_layer.add_child(burst)

	var max_s: float = 2.1 if is_special else 1.45
	var dur: float = 0.22 / speed_scale
	var tw: Tween = burst.create_tween().set_parallel(true)
	tw.tween_property(burst, "scale", Vector2(max_s, max_s), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(burst, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(burst.queue_free)

func _spawn_floating_damage(world_pos: Vector2, damage: int, elemental_mult: float, was_special: bool) -> void:
	if SettingsManager and not SettingsManager.show_damage_numbers:
		return
	_ensure_fx_layer()
	if not _fx_layer or not is_instance_valid(_fx_layer):
		return

	var lbl := Label.new()
	var suffix: String = ""
	var col := Color("ff6b6b")

	if was_special:
		col = Color("63f2ff")
	if elemental_mult > 1.05:
		suffix = " (1.5x!)"
		col = Color("ffd86b")
	elif elemental_mult < 0.95:
		suffix = " (0.5x)"
		col = Color("a8b6cc")

	lbl.text = "-%d%s" % [damage, suffix]
	lbl.position = world_pos + Vector2(-55.0, -78.0)
	lbl.add_theme_font_size_override("font_size", 24 if was_special else 20)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	_fx_layer.add_child(lbl)

	var dur: float = 0.85 / speed_scale
	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 62.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, dur).set_delay(dur * 0.25)
	tw.chain().tween_callback(lbl.queue_free)

## Called by CombatScene only when the presentation queue is allowed to show a
## defeat (i.e. after the killing blow has visibly landed).
func present_defeat(combatant: CharacterStats) -> void:
	var anim: CombatSpriteAnimator = get_animator_for(combatant)
	if anim:
		if anim.current_state != CombatSpriteAnimator.STATE_DIE:
			anim.play_animation(CombatSpriteAnimator.STATE_DIE)
		anim.self_modulate = Color(0.55, 0.55, 0.60, 0.85)
	var aura: CombatAuraNode = _aura_map.get(combatant, null) as CombatAuraNode
	if aura:
		aura.is_defeated = true
		aura.is_active_turn = false

func _on_combatant_defeated(combatant: CharacterStats, _was_player_team: bool) -> void:
	present_defeat(combatant)

## Defeat pose is idempotent, so this is safe to call from both the signal and the
## deferred presentation queue.
func _on_combat_end_presentation(_player_won: bool) -> void:
	pass

func _on_combat_ended(_player_won: bool) -> void:
	for fighter in _aura_map.keys():
		var aura: CombatAuraNode = _aura_map[fighter] as CombatAuraNode
		if aura:
			aura.is_active_turn = false
	reset_living_to_idle()
