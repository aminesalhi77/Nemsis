extends SceneTree
## Manual Godot smoke test for Terra Faultline Slam (PL4). Not run in the build
## sandbox. Run on PC after rebuilding the native library. No rewards, saves or damage.
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(ClassDB.class_exists("NemsisTerraFaultlineSlam"), "Rebuild the native library: NemsisTerraFaultlineSlam is missing")
	if not ClassDB.class_exists("NemsisTerraFaultlineSlam"):
		quit(1)
		return
	var sampler := ClassDB.instantiate("NemsisTerraFaultlineSlam") as RefCounted
	var ridge := sampler.call("sample_ridge", 20.0, 24.0, 15.0, 24.0, 52.0, 300.0) as PackedFloat32Array
	check(ridge.size() == 16 * 4, "sample_ridge returns the full ridge for a valid frame")
	check(sampler.call("sample_ridge", 20.0, 0.0, 15.0, 24.0, 52.0, 300.0).is_empty(), "Invalid fps must be rejected")
	check(sampler.call("sample_ridge", 20.0, 24.0, 24.0, 15.0, 52.0, 300.0).is_empty(), "Out-of-order timing must be rejected")
	var layers := ["sample_fissures", "sample_ridge", "sample_chunks", "sample_teeth", "sample_dust", "sample_shock", "sample_lights"]
	for method: String in layers:
		check(ClassDB.class_has_method("NemsisTerraFaultlineSlam", method), "Missing %s" % method)
	var before := sampler.call("sample_teeth", 18.0, 24.0, 15.0, 24.0, 52.0, 300.0) as PackedFloat32Array
	var again := sampler.call("sample_teeth", 18.0, 24.0, 15.0, 24.0, 52.0, 300.0) as PackedFloat32Array
	check(before == again, "Samplers must be deterministic for the same frame")
	if failures == 0:
		print("terra faultline slam smoke test: all checks passed")
	quit(failures)
