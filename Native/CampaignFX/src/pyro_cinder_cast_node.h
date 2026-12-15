#ifndef NEMSIS_PYRO_CINDER_CAST_NODE_H
#define NEMSIS_PYRO_CINDER_CAST_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

// Godot binding for the Pyro Cinder Cast samplers. Every method takes the authored clock
// (frame, fps, release, impact, end) plus the bolt distance in the caller's unit, and
// returns a flat PackedFloat32Array in the layout documented in pyro_cinder_cast.h.
// An empty array means the inputs were rejected.
class NemsisPyroCinderCast : public RefCounted {
    GDCLASS(NemsisPyroCinderCast, RefCounted)

protected:
    static void _bind_methods();

public:
    PackedFloat32Array sample_charge(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_motes(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_bolt(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_wisps(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_embers(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_smoke(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_launch(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_floor(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_rings(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_scorch(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_sparks(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_lights(double frame, double fps, double release, double impact, double end, double distance) const;
};

} // namespace godot

#endif
