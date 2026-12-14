#ifndef NEMSIS_CAMPAIGN_FX_H
#define NEMSIS_CAMPAIGN_FX_H

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {
class NemsisCampaignFX : public RefCounted {
    GDCLASS(NemsisCampaignFX, RefCounted)
protected:
    static void _bind_methods();
public:
    PackedFloat32Array sample_embers(double width, double height, double phase,
                                      double power, int count) const;
    PackedFloat32Array sample_ring(double width, double height, double phase,
                                    double power, int count, bool boss) const;
    PackedFloat32Array sample_boss_burst(double radius, double progress,
                                          double power, int count) const;
    PackedFloat32Array sample_fire_plumes(double width, double height, double phase,
                                           double strength, int count) const;
    PackedFloat32Array sample_impact_fragments(double radius, double progress,
                                               double power, int count) const;
    PackedFloat32Array sample_projectile_trail(double progress, int style, int count) const;
    PackedFloat32Array sample_status_motes(double progress, int style, int count) const;
    PackedFloat32Array sample_status_details(double progress, int style, int count) const;
    PackedFloat32Array sample_melee_path(double progress, int style, int stroke, int count) const;
    PackedFloat32Array sample_reward_motes(double progress, int style, int count) const;
    PackedFloat32Array sample_reward_details(double progress, int style, int count) const;
    PackedFloat32Array sample_building_motes(double progress, int style, int count) const;
    PackedFloat32Array sample_breeding_motes(double progress, int style, int count) const;
    PackedFloat32Array sample_breeding_details(double progress, int style, int count) const;
    PackedFloat32Array sample_ui_motes(double progress, int style, int count) const;
    PackedFloat32Array sample_ui_details(double progress, int style, int count) const;
    PackedFloat32Array sample_elemental_impact(double progress, int style, int count) const;
    PackedFloat32Array sample_elemental_area(double progress, int style, int count) const;
    PackedFloat32Array sample_ambient_details(double progress, int style, int count) const;
    PackedFloat32Array sample_ambient_motes(double progress, int style, int count) const;
};
}
#endif
