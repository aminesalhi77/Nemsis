#ifndef NEMSIS_AQUA_TIDAL_SURGE_NODE_H
#define NEMSIS_AQUA_TIDAL_SURGE_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

// Godot binding for the Aqua Tidal Surge samplers. Every method takes the authored
// clock (frame, fps, release, impact, end) plus the torrent distance in the caller's
// unit, and returns a flat PackedFloat32Array in the layout documented in
// aqua_tidal_surge.h. An empty array means the inputs were rejected.
class NemsisAquaTidalSurge : public RefCounted {
    GDCLASS(NemsisAquaTidalSurge, RefCounted)

protected:
    static void _bind_methods();

public:
    PackedFloat32Array sample_charge(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_orbit(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_body(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_crests(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_foam(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_droplets(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_bubbles(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_ripples(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_splash(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_rings(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_lights(double frame, double fps, double release, double impact, double end, double distance) const;
};

} // namespace godot

#endif
