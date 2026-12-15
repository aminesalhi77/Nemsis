extends SceneTree
## Manual Godot smoke test for Umbra Abyssal Maw (PL9). Not run in the build
## sandbox. Run on PC after rebuilding the native library. No rewards, saves or damage.
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(ClassDB.class_exists("NemsisUmbraAbyssalMaw"), "Rebuild the native library: NemsisUmbraAbyssalMaw is missing")
	if not ClassDB.class_exists("NemsisUmbraAbyssalMaw"):
		quit(1)
		return
	var sampler := ClassDB.instantiate("NemsisUmbraAbyssalMaw") as RefCounted
	# Timing for attack_umbra: 56 frames at 24 fps, release 17, impact 28, sustain_end 33, end 56.
	# Arguments: frame, fps, release, impact, sustain_end, end, distance.
	var charge := sampler.call("sample_charge", 8.0, 24.0, 17.0, 28.0, 33.0, 56.0, 300.0) as PackedFloat32Array
	check(charge.size() == 3 * 24 * 4, "sample_charge returns the full packet for a valid frame")
	check(sampler.call("sample_charge", 8.0, 0.0, 17.0, 28.0, 33.0, 56.0, 300.0).is_empty(), "Invalid fps must be rejected")
	check(sampler.call("sample_charge", 8.0, 24.0, 28.0, 17.0, 33.0, 56.0, 300.0).is_empty(), "Out-of-order timing must be rejected")
	check(sampler.call("sample_charge", 8.0, 24.0, 17.0, 28.0, 20.0, 56.0, 300.0).is_empty(), "sustain_end before impact must be rejected")
	check(sampler.call("sample_charge", 8.0, 24.0, 17.0, 28.0, 33.0, 56.0, 0.0).is_empty(), "Zero distance must be rejected")
	var sizes := {
		"sample_charge": 3 * 24 * 4, "sample_motes": 12 * 5, "sample_floor": 3 * 33 * 4,
		"sample_surge": 2 * 25 * 4, "sample_jaws": 2 * 13 * 4, "sample_maw_motes": 14 * 5,
		"sample_impact_arcs": 3 * 24 * 4, "sample_rays": 18 * 5, "sample_lights": 3 * 5,
	}
	for method: String in sizes:
		check(ClassDB.class_has_method("NemsisUmbraAbyssalMaw", method), "Missing %s" % method)
		var values := sampler.call(method, 22.0, 24.0, 17.0, 28.0, 33.0, 56.0, 300.0) as PackedFloat32Array
		check(values.size() == sizes[method], "%s returns the full packet for a valid frame" % method)
	# The contact flash is off before contact and bright at contact.
	var before := sampler.call("sample_lights", 25.0, 24.0, 17.0, 28.0, 33.0, 56.0, 300.0) as PackedFloat32Array
	var at := sampler.call("sample_lights", 28.0, 24.0, 17.0, 28.0, 33.0, 56.0, 300.0) as PackedFloat32Array
	check(before.size() == 15 and at.size() == 15, "lights return three records")
	check(before[2 * 5 + 2] == 0.0, "contact flash is off before contact")
	check(at[2 * 5 + 2] > 0.3, "contact flash is bright at contact")
	# The surge head reaches the target at contact.
	check(absf(at[1 * 5] - 300.0) < 0.01, "surge head reaches the target at contact")
	var first := sampler.call("sample_surge", 24.5, 24.0, 17.0, 28.0, 33.0, 56.0, 300.0) as PackedFloat32Array
	var second := sampler.call("sample_surge", 24.5, 24.0, 17.0, 28.0, 33.0, 56.0, 300.0) as PackedFloat32Array
	check(first == second, "Samplers must be deterministic for the same frame")
	if failures == 0:
		print("umbra abyssal maw smoke test: all checks passed")
	quit(failures)
