extends RefCounted
## Explicit presentation-only adapters for mechanics that do not yet exist.
## Call ONLY after a real corresponding event; these never change game state.
const OneShot = preload("res://Scripts/UI/VFXOneShot.gd")
const MeleeStudy = preload("res://Scripts/UI/VFXMeleeStudy.gd")
const MeleeMapping = preload("res://Scripts/Mutants/CombatMeleeMapping.gd")

# These exact names describe distinct real combat events, not inferred genes,
# incoming damage, generic attacks or freeze. Unknown events are ignored.
static func combat_status_event(layer: Node2D, fighter: CombatSpriteAnimator, event: String, speed: float = 1.0) -> void:
	var styles: Dictionary = {"shield_formed": 1, "shield_broken": 2, "defense_buff_applied": 4, "stun_triggered": 8}
	if not styles.has(event):
		return
	OneShot.combat_status(layer, fighter, int(styles[event]), speed)

# A real block/armor-deflection contact supplies a world-space point. No damage
# is calculated and no block is inferred. The effect is bounded and replaceable.
static func armor_deflected(layer: Node2D, contact_world: Vector2, side: float, facing_left: bool = false) -> void:
	if not is_instance_valid(layer) or not layer.is_inside_tree() or not is_finite(side) or not is_finite(contact_world.x) or not is_finite(contact_world.y):
		return
	var old: Node = layer.get_node_or_null("LibraryArmorDeflection")
	if old:
		old.free()
	var fx: Control = MeleeStudy.new()
	fx.name = "LibraryArmorDeflection"
	fx.set("style", 6)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.modulate.a = 0.55
	fx.size = Vector2.ONE * clampf(side, 60.0, 500.0)
	var anchor: Vector2 = MeleeMapping.contact_point(6, fx.size.x)
	fx.pivot_offset = anchor
	fx.position = layer.to_local(contact_world) - anchor
	fx.scale = Vector2(-1.0 if facing_left else 1.0, 1.0)
	var start: float = MeleeStudy.WINDUP + MeleeMapping.phase_at_contact(6) * (MeleeStudy.DURATION - MeleeStudy.WINDUP)
	fx.set("elapsed", start)
	layer.add_child(fx)
	var tween: Tween = fx.create_tween()
	tween.tween_interval(MeleeStudy.DURATION - start)
	tween.tween_callback(fx.queue_free)

# Call only after a future repair actually succeeds; no repair occurs here.
static func building_repaired(building: Node2D) -> void:
	OneShot.world_building(building, 2)

# Call on the actual daily-offer reveal, on a non-Container overlay belonging
# to the real offer. Preview card artwork is suppressed; no offer is created.
static func daily_offer_revealed(overlay: Control) -> Control:
	return OneShot.screen_accent(overlay, "daily_offer", 6)
