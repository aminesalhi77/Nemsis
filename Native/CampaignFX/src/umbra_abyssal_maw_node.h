#ifndef NEMSIS_UMBRA_ABYSSAL_MAW_NODE_H
#define NEMSIS_UMBRA_ABYSSAL_MAW_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

// Godot binding for the Umbra Abyssal Maw samplers. Every method takes the authored clock
// (frame, fps, release, impact, sustain_end, end) plus the surge distance in the caller's
// unit, and returns a flat PackedFloat32Array in the layout documented in umbra_abyssal_maw.h.
// An empty array means the inputs were rejected.
class NemsisUmbraAbyssalMaw : public RefCounted {
    GDCLASS(NemsisUmbraAbyssalMaw, RefCounted)

protected:
    static void _bind_methods();

public:
    PackedFloat32Array sample_charge(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const;
    PackedFloat32Array sample_motes(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const;
    PackedFloat32Array sample_floor(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const;
    PackedFloat32Array sample_surge(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const;
    PackedFloat32Array sample_jaws(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const;
    PackedFloat32Array sample_maw_motes(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const;
    PackedFloat32Array sample_impact_arcs(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const;
    PackedFloat32Array sample_rays(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const;
    PackedFloat32Array sample_lights(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const;
};

} // namespace godot

#endif
