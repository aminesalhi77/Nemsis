#ifndef NEMSIS_TERRA_FAULTLINE_SLAM_NODE_H
#define NEMSIS_TERRA_FAULTLINE_SLAM_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

// Godot binding for the Terra Faultline Slam samplers. Every method takes the
// authored clock (frame, fps, release, impact, end) plus the wave distance in the
// caller's unit, and returns a flat PackedFloat32Array in the layout documented in
// terra_faultline_slam.h. An empty array means the inputs were rejected.
class NemsisTerraFaultlineSlam : public RefCounted {
    GDCLASS(NemsisTerraFaultlineSlam, RefCounted)

protected:
    static void _bind_methods();

public:
    PackedFloat32Array sample_fissures(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_ridge(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_chunks(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_teeth(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_dust(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_shock(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_lights(double frame, double fps, double release, double impact, double end, double distance) const;
};

} // namespace godot

#endif
