#ifndef NEMSIS_MECHA_REACTOR_BREAKER_NODE_H
#define NEMSIS_MECHA_REACTOR_BREAKER_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

// Godot binding for the Mecha Reactor Breaker samplers. Every method takes the authored clock
// (frame, fps, launch, trail_start, trail_end, impact, end) plus the punch distance in the
// caller's unit, and returns a flat PackedFloat32Array in the layout documented in
// mecha_reactor_breaker.h. An empty array means the inputs were rejected.
class NemsisMechaReactorBreaker : public RefCounted {
    GDCLASS(NemsisMechaReactorBreaker, RefCounted)

protected:
    static void _bind_methods();

public:
    PackedFloat32Array sample_charge(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
    PackedFloat32Array sample_bolts(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
    PackedFloat32Array sample_rings(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
    PackedFloat32Array sample_trail(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
    PackedFloat32Array sample_drive(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
    PackedFloat32Array sample_contact_rings(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
    PackedFloat32Array sample_diamonds(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
    PackedFloat32Array sample_impact_arcs(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
    PackedFloat32Array sample_sparks(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
    PackedFloat32Array sample_lights(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const;
};

} // namespace godot

#endif
