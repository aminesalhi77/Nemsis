#ifndef NEMSIS_PRISM_SPECTRUM_FRACTURE_NODE_H
#define NEMSIS_PRISM_SPECTRUM_FRACTURE_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

// Godot binding for the Prism Spectrum Fracture samplers. Every method takes the
// authored clock (frame, fps, release, impact, end) plus the beam distance in the
// caller's unit, and returns a flat PackedFloat32Array in the layout documented in
// prism_spectrum_fracture.h. An empty array means the inputs were rejected.
class NemsisPrismSpectrumFracture : public RefCounted {
    GDCLASS(NemsisPrismSpectrumFracture, RefCounted)

protected:
    static void _bind_methods();

public:
    PackedFloat32Array sample_crystal(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_motes(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_bands(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_core(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_riders(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_glints(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_shafts(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_burst(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_rings(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_flares(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_caustic(double frame, double fps, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_lights(double frame, double fps, double release, double impact, double end, double distance) const;
};

} // namespace godot

#endif
