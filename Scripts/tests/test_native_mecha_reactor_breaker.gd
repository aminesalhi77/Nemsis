extends SceneTree
## Manual Godot smoke test for Mecha Reactor Breaker (PL8). Not run in the build
## sandbox. Run on PC after rebuilding the native library. No rewards, saves or damage.
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(ClassDB.class_exists("NemsisMechaReactorBreaker"), "Rebuild the native library: NemsisMechaReactorBreaker is missing")
	if not ClassDB.class_exists("NemsisMechaReactorBreaker"):
		quit(1)
		return
	var sampler := ClassDB.instantiate("NemsisMechaReactorBreaker") as RefCounted
	# Timing for attack_mecha: 48 frames at 24 fps, travel_start 11, trail 15 to 26, impact 22, end 48.
	# Arguments: frame, fps, launch, trail_start, trail_end, impact, end, distance.
	var charge := sampler.call("sample_charge", 8.0, 24.0, 11.0, 15.0, 26.0, 22.0, 48.0, 180.0) as PackedFloat32Array
	check(charge.size() == 3 * 24 * 4, "sample_charge returns the full packet for a valid frame")
	check(sampler.call("sample_charge", 8.0, 0.0, 11.0, 15.0, 26.0, 22.0, 48.0, 180.0).is_empty(), "Invalid fps must be rejected")
	check(sampler.call("sample_charge", 8.0, 24.0, 22.0, 15.0, 26.0, 11.0, 48.0, 180.0).is_empty(), "Out-of-order timing must be rejected")
	check(sampler.call("sample_charge", 8.0, 24.0, 11.0, 15.0, 26.0, 22.0, 48.0, 0.0).is_empty(), "Zero distance must be rejected")
	check(sampler.call("sample_charge", 8.0, 24.0, 11.0, 26.0, 15.0, 22.0, 48.0, 180.0).is_empty(), "A reversed trail window must be rejected")
	var sizes := {
		"sample_charge": 3 * 24 * 4, "sample_bolts": 8 * 6 * 4, "sample_rings": 3 * 33 * 4,
		"sample_trail": 12 * 5, "sample_drive": 3 * 24 * 4, "sample_contact_rings": 3 * 7 * 4,
		"sample_diamonds": 16 * 5, "sample_impact_arcs": 3 * 24 * 4, "sample_sparks": 20 * 5,
		"sample_lights": 3 * 5,
	}
	for method: String in sizes:
		check(ClassDB.class_has_method("NemsisMechaReactorBreaker", method), "Missing %s" % method)
		var values := sampler.call(method, 22.0, 24.0, 11.0, 15.0, 26.0, 22.0, 48.0, 180.0) as PackedFloat32Array
		check(values.size() == sizes[method], "%s returns the full packet for a valid frame" % method)
	# Contact flash is off before contact and bright at contact.
	var before := sampler.call("sample_lights", 20.0, 24.0, 11.0, 15.0, 26.0, 22.0, 48.0, 180.0) as PackedFloat32Array
	var at := sampler.call("sample_lights", 22.0, 24.0, 11.0, 15.0, 26.0, 22.0, 48.0, 180.0) as PackedFloat32Array
	check(before.size() == 15 and at.size() == 15, "lights return three records")
	check(before[2 * 5 + 2] == 0.0, "contact flash is off before contact")
	check(at[2 * 5 + 2] > 0.3, "contact flash is bright at contact")
	var first := sampler.call("sample_bolts", 14.5, 24.0, 11.0, 15.0, 26.0, 22.0, 48.0, 180.0) as PackedFloat32Array
	var second := sampler.call("sample_bolts", 14.5, 24.0, 11.0, 15.0, 26.0, 22.0, 48.0, 180.0) as PackedFloat32Array
	check(first == second, "Samplers must be deterministic for the same frame")
	if failures == 0:
		print("mecha reactor breaker smoke test: all checks passed")
	quit(failures)
