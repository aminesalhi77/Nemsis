#ifndef NEMSIS_AETHER_CELESTIAL_GALE_NODE_H
#define NEMSIS_AETHER_CELESTIAL_GALE_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

// Godot binding for the Aether Celestial Gale samplers. Every method takes the authored clock
// (frame, fps, release, impact, end) plus the gale distance in the caller's unit, and returns
// a flat PackedFloat32Array in the layout documented in aether_celestial_gale.h.
// An empty array means the inputs were rejected.
class NemsisAetherCelestialGale : public RefCounted {
    GDCLASS(NemsisAetherCelestialGale, RefCounted)

protected:
    static void _bind_methods();

public:
    PackedFloat32Array sample_charge(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_motes(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_ribbons(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_stars(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_flares(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_launch(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_floor(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_arcs(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_burst(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_lights(double frame, double fps, double release, double impact, double end, double distance) const;
};

} // namespace godot

#endif
