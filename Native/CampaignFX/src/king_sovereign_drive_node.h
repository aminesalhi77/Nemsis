#ifndef NEMSIS_KING_SOVEREIGN_DRIVE_NODE_H
#define NEMSIS_KING_SOVEREIGN_DRIVE_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

class NemsisKingSovereignDrive : public RefCounted {
    GDCLASS(NemsisKingSovereignDrive, RefCounted)

protected:
    static void _bind_methods();

public:
    PackedFloat32Array sample(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end) const;
    double sample_reach(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end) const;
    PackedFloat32Array sample_lance(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_sparks(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_embers(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_dust(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_motes(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_ring(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_filaments(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_whip(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_afterglow(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_shards(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_arcs(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_beads(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_scorch(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_flares(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_shockwave(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_spark_streaks(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_ember_trails(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_kickup(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_residue(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_glints(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_wind(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_contact_dust(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_cracks(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_heat(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_pulses(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_shed(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_dust_streaks(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_debris(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_echoes(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_sigil(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_judder(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_aftershock(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
    PackedFloat32Array sample_rays(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const;
};

} // namespace godot

#endif
