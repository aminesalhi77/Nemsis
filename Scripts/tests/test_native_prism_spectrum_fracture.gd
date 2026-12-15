extends SceneTree
## Manual Godot smoke test for Prism Spectrum Fracture (PL3). Not run in the build
## sandbox. Run on PC after rebuilding the native library. No rewards, saves or damage.
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(ClassDB.class_exists("NemsisPrismSpectrumFracture"), "Rebuild the native library: NemsisPrismSpectrumFracture is missing")
	if not ClassDB.class_exists("NemsisPrismSpectrumFracture"):
		quit(1)
		return
	var sampler := ClassDB.instantiate("NemsisPrismSpectrumFracture") as RefCounted
	var sampled := sampler.call("sample_core", 30.0, 24.0, 17.0, 28.0, 56.0, 300.0) as PackedFloat32Array
	check(sampled.size() > 0, "sample_core returned no points for a valid frame")
	check(sampler.call("sample_core", 30.0, 0.0, 17.0, 28.0, 56.0, 300.0).is_empty(), "Invalid fps must be rejected")
	check(sampler.call("sample_core", 30.0, 24.0, 28.0, 17.0, 56.0, 300.0).is_empty(), "Out-of-order timing must be rejected")
	var layers := ["sample_crystal", "sample_motes", "sample_bands", "sample_core", "sample_riders", "sample_glints", "sample_shafts", "sample_burst", "sample_rings", "sample_flares", "sample_caustic", "sample_lights"]
	for method: String in layers:
		check(ClassDB.class_has_method("NemsisPrismSpectrumFracture", method), "Missing %s" % method)
	var before := sampler.call("sample_lights", 10.0, 24.0, 17.0, 28.0, 56.0, 300.0) as PackedFloat32Array
	var again := sampler.call("sample_lights", 10.0, 24.0, 17.0, 28.0, 56.0, 300.0) as PackedFloat32Array
	check(before == again, "Samplers must be deterministic for the same frame")
	if failures == 0:
		print("prism spectrum fracture smoke test: all checks passed")
	quit(failures)
